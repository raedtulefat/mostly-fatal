#!/usr/bin/env node

// Minimal HTTP JSON endpoints for Mostly Fatal on tux.
//
// - POST /api/kanban-note               {"text":"..."}
// - Proxy /api/pi/*                     -> local pi-bridge (http://127.0.0.1:8790/*)
// - OAuth helper endpoints for Pi login:
//     - GET  /api/pi/auth/providers
//     - POST /api/pi/auth/openai-codex/start
//     - POST /api/pi/auth/openai-codex/submit   {"loginId":"...","redirectUrl":"..."}
//
// Nginx for https://mostlyfatal.noodable.com proxies /api/ -> http://127.0.0.1:8787
// and DOES NOT strip the /api prefix. So this server must keep /api/* routes.

const http = require("http");
const fs = require("fs");
const path = require("path");
const crypto = require("crypto");

// Pi OAuth utils expect WebCrypto + atob/btoa globals.
if (typeof globalThis.crypto === "undefined") {
  globalThis.crypto = crypto.webcrypto;
}
if (typeof globalThis.btoa === "undefined") {
  globalThis.btoa = (s) => Buffer.from(s, "binary").toString("base64");
}
if (typeof globalThis.atob === "undefined") {
  globalThis.atob = (s) => Buffer.from(s, "base64").toString("binary");
}

const HOST = "127.0.0.1";
const PORT = process.env.PORT ? Number(process.env.PORT) : 8787;

// Local pi-bridge (harness) is expected to bind localhost only.
const PI_BRIDGE_HOST = process.env.PI_BRIDGE_HOST || "127.0.0.1";
const PI_BRIDGE_PORT = process.env.PI_BRIDGE_PORT ? Number(process.env.PI_BRIDGE_PORT) : 8790;
const PI_PREFIX = "/api/pi";

const PI_AGENT_DIR = process.env.PI_AGENT_DIR || path.join(process.env.HOME || "/home/boris-agent", ".pi/agent");
const AUTH_JSON = path.join(PI_AGENT_DIR, "auth.json");
const SESSION_META_PATH = path.join(PI_AGENT_DIR, "mostlyfatal_session_meta.json");

const OUT_DIR = "/home/boris-agent/apps/mostlyfatal/kanban/1-TODO";

// Only allow pi auth actions with this user id header.
const AUTH_ALLOWED_USER_ID = process.env.PI_AUTH_ALLOWED_USER_ID || "mostlyfatal";

// ESM-only libs (pi-ai / pi-coding-agent) live under the harness pi-bridge node_modules.
const PI_BRIDGE_NODE_MODULES =
  "/home/boris-agent/apps/mostlyfatal/pi/harness/services/pi-bridge/node_modules";
const AUTH_STORAGE_JS =
  "file:///home/boris-agent/apps/mostlyfatal/pi/harness/services/pi-bridge/node_modules/@mariozechner/pi-coding-agent/dist/core/auth-storage.js";
const PI_AI_OAUTH_JS =
  "file:///home/boris-agent/apps/mostlyfatal/pi/harness/services/pi-bridge/node_modules/@mariozechner/pi-ai/dist/oauth.js";
const OPENAI_CODEX_JS =
  "file:///home/boris-agent/apps/mostlyfatal/pi/harness/services/pi-bridge/node_modules/@mariozechner/pi-ai/dist/utils/oauth/openai-codex.js";

let _authStorage = null;
async function getAuthStorage() {
  if (_authStorage) return _authStorage;

  // Ensure auth.json exists
  await fs.promises.mkdir(PI_AGENT_DIR, { recursive: true });
  try {
    await fs.promises.access(AUTH_JSON, fs.constants.F_OK);
  } catch {
    await fs.promises.writeFile(AUTH_JSON, "{}\n", { encoding: "utf8" });
  }

  // Load AuthStorage class (ESM)
  const mod = await import(AUTH_STORAGE_JS);
  _authStorage = mod.AuthStorage.create(AUTH_JSON);
  return _authStorage;
}

// In-memory login state for manual-paste OAuth.
const loginStates = new Map();

function tsName(d = new Date()) {
  const pad = (n) => String(n).padStart(2, "0");
  return (
    d.getFullYear() +
    pad(d.getMonth() + 1) +
    pad(d.getDate()) +
    pad(d.getHours()) +
    pad(d.getMinutes()) +
    pad(d.getSeconds())
  );
}

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

async function writeUniqueTimestampedFile(text) {
  for (let attempt = 0; attempt < 3; attempt++) {
    const name = `${tsName()}.md`;
    const outPath = path.join(OUT_DIR, name);
    try {
      await fs.promises.writeFile(outPath, text + "\n", {
        encoding: "utf8",
        flag: "wx",
      });
      return outPath;
    } catch (e) {
      if (e && e.code === "EEXIST") {
        await sleep(1000);
        continue;
      }
      throw e;
    }
  }
  throw new Error("timestamp_collision");
}

function sendJson(res, status, obj) {
  res.writeHead(status, { "Content-Type": "application/json" });
  res.end(JSON.stringify(obj));
}

async function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    let body = "";
    req.on("data", (chunk) => {
      body += chunk;
      if (body.length > 2 * 1024 * 1024) req.destroy();
    });
    req.on("end", () => {
      try {
        resolve(JSON.parse(body || "{}"));
      } catch (e) {
        reject(e);
      }
    });
    req.on("error", reject);
  });
}



function loadSessionMeta() {
  try {
    const raw = fs.readFileSync(SESSION_META_PATH, "utf8");
    const parsed = JSON.parse(raw);
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}

function saveSessionMeta(meta) {
  try {
    fs.mkdirSync(PI_AGENT_DIR, { recursive: true });
    fs.writeFileSync(SESSION_META_PATH, `${JSON.stringify(meta, null, 2)}
`, { encoding: "utf8", mode: 0o600 });
  } catch {
    // ignore
  }
}

function isPiAppPath(url) {
  return (
    url === `${PI_PREFIX}/app/sessions` ||
    url === `${PI_PREFIX}/app/sessions-meta`
  );
}

async function handlePiApp(req, res) {
  if (!req.url || !req.method) {
    sendJson(res, 400, { ok: false, error: "bad_request" });
    return;
  }

  if (!requireAllowedUser(req, res)) return;

  // Meta-only endpoint
  if (req.method === "GET" && req.url === `${PI_PREFIX}/app/sessions-meta`) {
    const meta = loadSessionMeta();
    sendJson(res, 200, { ok: true, sessions: meta });
    return;
  }

  // Create a new PI session and store app metadata (name + agent).
  if (req.method === "POST" && req.url === `${PI_PREFIX}/app/sessions`) {
    let body;
    try {
      body = await readJsonBody(req);
    } catch {
      sendJson(res, 400, { ok: false, error: "invalid_json" });
      return;
    }

    const name = String(body.name || "").trim();
    const agent = String(body.agent || "").trim();
    const modelProvider = String(body.modelProvider || "").trim();
    const modelId = String(body.modelId || "").trim();

    if (!modelProvider || !modelId) {
      sendJson(res, 400, { ok: false, error: "missing_model" });
      return;
    }

    try {
      const upstream = await fetch(`http://${PI_BRIDGE_HOST}:${PI_BRIDGE_PORT}/v1/sessions`, {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-user-id": AUTH_ALLOWED_USER_ID,
          "accept-encoding": "identity",
        },
        body: JSON.stringify({
          model: { provider: modelProvider, modelId },
        }),
      });

      const payloadText = await upstream.text();
      if (!upstream.ok) {
        sendJson(res, upstream.status, { ok: false, error: "pi_create_failed", detail: payloadText });
        return;
      }

      const payload = JSON.parse(payloadText);
      const sessionId = String(payload.sessionId || "");
      if (!sessionId) {
        sendJson(res, 500, { ok: false, error: "pi_create_no_session" });
        return;
      }

      // Persist meta
      const meta = loadSessionMeta();
      meta[sessionId] = {
        name: name || sessionId,
        agent: agent || "main",
        modelProvider,
        modelId,
        createdAt: new Date().toISOString(),
      };
      saveSessionMeta(meta);

      sendJson(res, 200, { ok: true, sessionId });
    } catch (e) {
      sendJson(res, 500, { ok: false, error: "pi_create_exception" });
    }

    return;
  }

  sendJson(res, 404, { ok: false, error: "not_found" });
}

function isPiProxyPath(url) {
  return url === PI_PREFIX || url.startsWith(PI_PREFIX + "/");
}

function isPiAgentsPath(url) {
  return url === `${PI_PREFIX}/agents`;
}

function isPiModelsPath(url) {
  return url == `${PI_PREFIX}/models` || url.startsWith(`${PI_PREFIX}/models?`);
}

function isPiAuthPath(url) {
  return url === `${PI_PREFIX}/auth/providers` || url.startsWith(`${PI_PREFIX}/auth/openai-codex/`);
}

function requireAllowedUser(req, res) {
  const userId = (req.headers["x-user-id"] || "").toString();
  if (!userId || userId !== AUTH_ALLOWED_USER_ID) {
    sendJson(res, 403, { ok: false, error: "forbidden" });
    return false;
  }
  return true;
}

async function handlePiAuth(req, res) {
  if (!req.url || !req.method) {
    sendJson(res, 400, { ok: false, error: "bad_request" });
    return;
  }

  if (!requireAllowedUser(req, res)) return;

  // List configured auth providers.
  if (req.method === "GET" && req.url === `${PI_PREFIX}/auth/providers`) {
    try {
      const auth = await getAuthStorage();
      auth.reload();
      const providers = auth.list();
      sendJson(res, 200, { ok: true, providers });
    } catch (e) {
      sendJson(res, 500, { ok: false, error: "auth_list_failed" });
    }
    return;
  }

  // Start OpenAI Codex OAuth flow, returning a URL to open.
  if (req.method === "POST" && req.url === `${PI_PREFIX}/auth/openai-codex/start`) {
    const body = await readJsonBody(req).catch(() => ({}));
    const email = String(body.email || "").trim();
    try {
      const auth = await getAuthStorage();
      auth.reload();
      if (auth.has("openai-codex")) {
        sendJson(res, 200, { ok: true, alreadyAuthed: true, provider: "openai-codex" });
        return;
      }

      const loginId = crypto.randomUUID();
      const state = {
        loginId,
        email,
        status: "starting",
        url: null,
        instructions: null,
        manualResolve: null,
        error: null,
      };
      loginStates.set(loginId, state);

      let authInfoResolve;
      const authInfoPromise = new Promise((resolve) => {
        authInfoResolve = resolve;
      });

      let manualResolve;
      const manualPromise = new Promise((resolve) => {
        manualResolve = resolve;
      });
      state.manualResolve = manualResolve;

      // Kick off login async.
      (async () => {
        try {
          // Workaround: openai-codex module uses lazy node imports; give it a tick to initialize.
          await import(OPENAI_CODEX_JS);
          await sleep(50);
        } catch (_) {
          // ignore
        }
        try {
          state.status = "waiting_for_redirect";
          await auth.login("openai-codex", {
            onAuth: (info) => {
              state.url = info.url;
              state.instructions = info.instructions || "";
              authInfoResolve(info);
            },
            onPrompt: async () => {
              // Fallback prompt path. We route it to the same manual paste field.
              const v = await manualPromise;
              return String(v || "");
            },
            onProgress: (msg) => {
              state.status = "authenticating";
            },
            onManualCodeInput: async () => {
              const v = await manualPromise;
              return String(v || "");
            },
          });
          state.status = "done";
        } catch (e) {
          state.status = "error";
          state.error = e instanceof Error ? e.message : String(e);
        }
      })();

      // Wait until onAuth is called so we can return the URL.
      const info = await Promise.race([
        authInfoPromise,
        (async () => {
          // Wait up to ~5s for either an auth URL or a failure.
          for (let i = 0; i < 50; i++) {
            if (state.status === "error") {
              throw new Error(state.error || "auth_failed");
            }
            await sleep(100);
          }
          throw new Error("auth_url_timeout");
        })(),
      ]);
      sendJson(res, 200, {
        ok: true,
        loginId,
        url: (() => {
          let urlOut = info.url;
          if (email) {
            const sep = urlOut.includes("?") ? "&" : "?";
            if (!urlOut.includes("login_hint=")) {
              urlOut = `${urlOut}${sep}login_hint=${encodeURIComponent(email)}`;
            }
          }
          return urlOut;
        })(),
        instructions: (info.instructions || "") + "\n\nNOTE: If you open this URL on a different device, the final redirect will go to http://localhost:1455/... and will fail to load. That's OK — copy the full redirect URL from the address bar and paste it into the app.",
      });
    } catch (e) {
      const msg = e instanceof Error ? e.message : String(e);
      sendJson(res, 500, { ok: false, error: "auth_start_failed", message: msg });
    }
    return;
  }

  // Submit redirect URL to complete OAuth.
  if (req.method === "POST" && req.url === `${PI_PREFIX}/auth/openai-codex/submit`) {
    try {
      const body = await readJsonBody(req);
      const loginId = String(body.loginId || "").trim();
      const redirectUrl = String(body.redirectUrl || "").trim();

      if (!loginId || !redirectUrl) {
        sendJson(res, 400, { ok: false, error: "missing_fields" });
        return;
      }

      const state = loginStates.get(loginId);
      if (!state) {
        sendJson(res, 404, { ok: false, error: "unknown_login" });
        return;
      }

      if (typeof state.manualResolve === "function") {
        state.manualResolve(redirectUrl);
        state.manualResolve = null;
      }

      // Poll for completion (short wait) so we can return success/failure.
      const deadline = Date.now() + 20_000;
      while (Date.now() < deadline) {
        if (state.status === "done") {
          sendJson(res, 200, { ok: true });
          return;
        }
        if (state.status === "error") {
          sendJson(res, 500, { ok: false, error: state.error || "auth_failed" });
          return;
        }
        await sleep(250);
      }

      // Still pending.
      sendJson(res, 202, { ok: true, pending: true, status: state.status });
    } catch (e) {
      sendJson(res, 500, { ok: false, error: "auth_submit_failed" });
    }
    return;
  }

  sendJson(res, 404, { ok: false, error: "not_found" });
}




async function handlePiAgents(_req, res) {
  try {
    const projectRoot = "/home/boris-agent/apps/mostlyfatal";

    const agentSources = [
      { source: "project", dir: path.join(projectRoot, ".pi", "agents") },
      { source: "harness", dir: path.join(projectRoot, "pi", "harness", ".pi", "agents") },
      { source: "user", dir: path.join(PI_AGENT_DIR, "agents") },
    ];

    const agents = [];

    const parseFrontmatter = (content) => {
      const trimmed = String(content || "");
      const parts = trimmed.split(/\r?\n/);
      if (parts.length === 0 || parts[0] !== "---") return null;
      const endIdx = parts.indexOf("---", 1);
      if (endIdx <= 1) return null;

      const fm = {};
      for (const line of parts.slice(1, endIdx)) {
        const m = /^\s*([A-Za-z0-9_-]+)\s*:\s*(.*)\s*$/.exec(line);
        if (!m) continue;
        const key = m[1];
        let val = m[2];
        val = val.replace(/^['\"]|['\"]$/g, "");
        fm[key] = val;
      }
      return { fm };
    };

    for (const src of agentSources) {
      if (!fs.existsSync(src.dir)) continue;
      let entries = [];
      try {
        entries = fs.readdirSync(src.dir, { withFileTypes: true });
      } catch {
        continue;
      }

      for (const entry of entries) {
        if (!entry.isFile() && !entry.isSymbolicLink()) continue;
        if (!entry.name.endsWith(".md")) continue;

        const filePath = path.join(src.dir, entry.name);
        let content = "";
        try {
          content = fs.readFileSync(filePath, "utf8");
        } catch {
          continue;
        }

        const parsed = parseFrontmatter(content);
        const name = parsed && parsed.fm && parsed.fm.name ? parsed.fm.name : path.basename(entry.name, ".md");
        const description = parsed && parsed.fm && parsed.fm.description ? parsed.fm.description : "";

        agents.push({ name, description, source: src.source, file: filePath });
      }
    }

    const seen = new Set();
    const out = [];
    for (const a of agents) {
      const k = a.source + ":" + a.name;
      if (seen.has(k)) continue;
      seen.add(k);
      out.push(a);
    }

    out.sort((a, b) => (a.source + a.name).localeCompare(b.source + b.name));

    sendJson(res, 200, { ok: true, agents: out });
  } catch (_) {
    sendJson(res, 500, { ok: false, error: "agents_failed" });
  }
}

async function handlePiModels(req, res) {
  if (!req.url) {
    sendJson(res, 400, { ok: false, error: "bad_request" });
    return;
  }

  const u = new URL(req.url, "http://localhost");
  const provider = (u.searchParams.get("provider") || "").trim();

  if (!provider) {
    sendJson(res, 400, { ok: false, error: "missing_provider" });
    return;
  }

  try {
    if (provider == "ollama") {
      // Return only models configured in Pi's models.json (so createSession won't fail).
      const modelsJsonPath = path.join(PI_AGENT_DIR, "models.json");
      const raw = await fs.promises.readFile(modelsJsonPath, "utf8");
      const data = JSON.parse(raw);
      const prov = data?.providers?.ollama;
      const models = Array.isArray(prov?.models) ? prov.models : [];
      const ids = models.map((m) => m.id).filter((x) => typeof x === "string");
      sendJson(res, 200, { ok: true, provider, models: ids });
      return;
    }

    if (provider == "openai-codex") {
      // Live call to OpenAI/ChatGPT backend to discover what models are enabled for this account.
      // Requires that the user completed openai-codex OAuth in auth.json.
      const auth = await getAuthStorage();
      auth.reload();
      const cred = auth.get("openai-codex");
      const token = cred?.access;
      const accountId = cred?.accountId;

      if (!token || !accountId) {
        sendJson(res, 401, { ok: false, error: "openai_codex_not_authed" });
        return;
      }

      // Known model IDs pi supports for openai-codex (fallback).
      const gen = await fs.promises.readFile(
        path.join(PI_BRIDGE_NODE_MODULES, "@mariozechner/pi-ai/dist/models.generated.js"),
        "utf8",
      );
      const blockStart = gen.indexOf('"openai-codex":');
      let knownIds = [];
      if (blockStart !== -1) {
        const slice = gen.slice(blockStart, blockStart + 6000);
        const reKey = new RegExp('\\n\\s*"([^"]+)"\\s*:\\s*\\{', 'g');
        let m;
        while ((m = reKey.exec(slice))) {
          const id = m[1];
          if (id && id !== "openai-codex") knownIds.push(id);
        }
        knownIds = [...new Set(knownIds)];
      }

      try {
        const r = await fetch("https://chatgpt.com/backend-api/models", {
          headers: {
            authorization: `Bearer ${token}`,
            "chatgpt-account-id": accountId,
            originator: "pi",
            "user-agent": "pi (mostlyfatal)",
            accept: "application/json",
          },
        });

        if (!r.ok) {
          sendJson(res, 200, { ok: true, provider, models: knownIds });
          return;
        }

        const data = await r.json().catch(() => null);
        const models = Array.isArray(data?.models) ? data.models : [];

        // Map ChatGPT model slugs (e.g., gpt-5-4) to pi model IDs (e.g., gpt-5.4, gpt-5.4-mini, gpt-5.4-codex)
        const out = [];
        const addIfKnown = (id) => {
          if (knownIds.includes(id) && !out.includes(id)) out.push(id);
        };

        for (const m of models) {
          const slug = String(m?.slug || "").trim();
          if (!slug.startsWith("gpt-")) continue;

          // slug like gpt-5-4 -> gpt-5.4
          const baseId = slug.replace(/^gpt-(\d+)-(\d+).*$/, (_, maj, min) => `gpt-${maj}.${min}`);

          addIfKnown(baseId);
          addIfKnown(`${baseId}-codex`);
          addIfKnown(`${baseId}-codex-mini`);
          addIfKnown(`${baseId}-codex-max`);
          addIfKnown(`${baseId}-mini`);
        }

        sendJson(res, 200, { ok: true, provider, models: out.length ? out : knownIds });
        return;
      } catch (_) {
        sendJson(res, 200, { ok: true, provider, models: knownIds });
        return;
      }
    }

    sendJson(res, 400, { ok: false, error: "unknown_provider" });
  } catch (e) {
    sendJson(res, 500, { ok: false, error: "models_failed" });
  }
}

function proxyToPiBridge(req, res) {
  // Strip /api/pi prefix when forwarding to pi-bridge.
  const upstreamPath = req.url.slice(PI_PREFIX.length) || "/";

  const headers = { ...req.headers };
  headers.host = `${PI_BRIDGE_HOST}:${PI_BRIDGE_PORT}`;
  // Prevent upstream gzip so the body stays valid JSON for clients.
  headers["accept-encoding"] = "identity";

  const method = (req.method || "GET").toUpperCase();

  // Buffer request body to avoid occasional stream/proxy JSON corruption.
  const chunks = [];
  req.on("data", (c) => chunks.push(c));
  req.on("error", () => {
    sendJson(res, 502, { ok: false, error: "pi_bridge_unreachable" });
  });
  req.on("end", () => {
    const body = Buffer.concat(chunks);

    // Fix headers for buffered body.
    if (body.length > 0) {
      headers["content-length"] = String(body.length);
      delete headers["transfer-encoding"];
    }

    const upstreamReq = http.request(
      {
        host: PI_BRIDGE_HOST,
        port: PI_BRIDGE_PORT,
        method,
        path: upstreamPath,
        headers,
      },
      (upstreamRes) => {
        const outHeaders = { ...upstreamRes.headers };
        res.writeHead(upstreamRes.statusCode || 502, outHeaders);
        upstreamRes.pipe(res);
      },
    );

    upstreamReq.on("error", () => {
      sendJson(res, 502, { ok: false, error: "pi_bridge_unreachable" });
    });

    if (body.length > 0) {
      upstreamReq.write(body);
    }
    upstreamReq.end();
  });
}

const server = http.createServer((req, res) => {
  try {
    if (!req.url || !req.method) {
      sendJson(res, 400, { ok: false, error: "bad_request" });
      return;
    }

    // Pi app endpoints (served by this process)
    if (isPiAppPath(req.url)) {
      handlePiApp(req, res);
      return;
    }

    // Pi agents endpoint (served by this process)
    if (isPiAgentsPath(req.url)) {
      handlePiAgents(req, res);
      return;
    }

    // Pi models endpoint (served by this process)
    if (isPiModelsPath(req.url)) {
      handlePiModels(req, res);
      return;
    }

    // Pi auth helper endpoints (served by this process)
    if (isPiAuthPath(req.url)) {
      handlePiAuth(req, res);
      return;
    }

    // Proxy pi bridge under /api/pi/*
    if (isPiProxyPath(req.url)) {
      proxyToPiBridge(req, res);
      return;
    }

    // Kanban note endpoint
    if (req.method === "POST" && req.url === "/api/kanban-note") {
      readJsonBody(req)
        .then(async (data) => {
          const text = String(data.text || "").trim();
          if (!text) {
            sendJson(res, 400, { ok: false, error: "empty_text" });
            return;
          }

          await fs.promises.mkdir(OUT_DIR, { recursive: true });
          const outPath = await writeUniqueTimestampedFile(text);

          sendJson(res, 200, { ok: true, path: outPath });
        })
        .catch(() => {
          sendJson(res, 400, { ok: false, error: "invalid_json" });
        });
      return;
    }

    sendJson(res, 404, { ok: false, error: "not_found" });
  } catch (_) {
    sendJson(res, 500, { ok: false, error: "server_error" });
  }
});

server.listen(PORT, HOST, () => {
  console.log(
    `mostlyfatal api listening on http://${HOST}:${PORT} (pi-bridge -> http://${PI_BRIDGE_HOST}:${PI_BRIDGE_PORT})`,
  );
  console.log(`pi agent dir: ${PI_AGENT_DIR}`);
});
