import "dart:convert";
import "dart:io";

/// Minimal HTTP client for the harness pi-bridge service.
///
/// Backend reference (harness repo): services/pi-bridge
/// - POST /v1/sessions
/// - GET  /v1/sessions
/// - POST /v1/sessions/:id/messages
/// - GET  /v1/sessions/:id/messages
class PiBridgeClient {
  PiBridgeClient({
    required this.baseUrl,
    this.apiKey,
    this.userId,
    HttpClient? httpClient,
  }) : _http = httpClient ?? HttpClient();

  final Uri baseUrl;
  final String? apiKey;
  final String? userId;
  final HttpClient _http;

  Map<String, String> _headers({bool json = true}) {
    return <String, String>{
      if (json) "content-type": "application/json",
      if (apiKey != null && apiKey!.isNotEmpty) "x-api-key": apiKey!,
      if (userId != null && userId!.isNotEmpty) "x-user-id": userId!,
    };
  }

  Uri _u(String path) {
    // Allow callers to pass a query string in [path] (e.g. "/models?provider=x").
    final parts = path.split('?');
    final pathOnly = parts.first;
    final query = parts.length > 1 ? parts.sublist(1).join('?') : null;

    final joinedPath = baseUrl.path.endsWith("/")
        ? "${baseUrl.path.substring(0, baseUrl.path.length - 1)}$pathOnly"
        : "${baseUrl.path}$pathOnly";

    return query == null
        ? baseUrl.replace(path: joinedPath)
        : baseUrl.replace(path: joinedPath, query: query);
  }

  Future<Map<String, dynamic>> _getJson(String path) async {
    final req = await _http.getUrl(_u(path));
    _headers(json: false).forEach(req.headers.set);

    final res = await req.close();
    final body = await utf8.decodeStream(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException(
        "GET $path failed: ${res.statusCode} $body",
        uri: _u(path),
      );
    }

    return (jsonDecode(body) as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final req = await _http.postUrl(_u(path));
    _headers().forEach(req.headers.set);
    req.write(jsonEncode(payload));

    final res = await req.close();
    final body = await utf8.decodeStream(res);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException(
        "POST $path failed: ${res.statusCode} $body",
        uri: _u(path),
      );
    }

    return (jsonDecode(body) as Map).cast<String, dynamic>();
  }

  Future<String> createSession(
      {String? cwd, String? modelProvider, String? modelId}) async {
    if ((modelProvider == null) != (modelId == null)) {
      throw ArgumentError(
          "modelProvider and modelId must be both set or both null");
    }
    final json = await _postJson("/v1/sessions", {
      if (cwd != null) "cwd": cwd,
      if (modelProvider != null && modelId != null)
        "model": {"provider": modelProvider, "modelId": modelId},
    });

    final sessionId = json["sessionId"];
    if (sessionId is! String || sessionId.isEmpty) {
      throw StateError("Unexpected createSession response: $json");
    }

    return sessionId;
  }

  Future<List<Map<String, dynamic>>> listSessions() async {
    final json = await _getJson("/v1/sessions");
    final sessions = json["sessions"];

    if (sessions is! List) {
      throw StateError("Unexpected listSessions response: $json");
    }

    return sessions.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  /// Returns sessionId of an existing active session if present, otherwise creates one.
  Future<String> getOrCreateActiveSession({String? cwd}) async {
    final sessions = await listSessions();
    if (sessions.isNotEmpty) {
      final id = sessions.first["sessionId"];
      if (id is String && id.isNotEmpty) return id;
    }
    return createSession(cwd: cwd);
  }

  Future<Map<String, dynamic>> getSessionState(
      {required String sessionId}) async {
    return _getJson("/v1/sessions/$sessionId/state");
  }

  Future<void> prompt({
    required String sessionId,
    required String message,
    bool waitForCompletion = true,
    String? streamingBehavior, // steer | followUp
  }) async {
    await _postJson("/v1/sessions/$sessionId/messages", {
      "message": message,
      "waitForCompletion": waitForCompletion,
      if (streamingBehavior != null) "streamingBehavior": streamingBehavior,
    });
  }

  Future<List<dynamic>> getMessages({required String sessionId}) async {
    final json = await _getJson("/v1/sessions/$sessionId/messages");
    final messages = json["messages"];
    if (messages is! List) {
      throw StateError("Unexpected getMessages response: $json");
    }
    return messages;
  }

  Future<List<String>> listModels({required String provider}) async {
    final q = Uri(queryParameters: {"provider": provider}).query;
    final json = await _getJson("/models?$q");
    final models = json["models"];
    if (models is! List) {
      throw StateError("Unexpected listModels response: $json");
    }
    return models.map((e) => e.toString()).toList();
  }

  Future<Map<String, dynamic>> getAppSessionsMeta() async {
    return _getJson("/app/sessions-meta");
  }

  Future<String> createAppSession({
    required String name,
    required String agent,
    required String modelProvider,
    required String modelId,
  }) async {
    final json = await _postJson("/app/sessions", {
      "name": name,
      "agent": agent,
      "modelProvider": modelProvider,
      "modelId": modelId,
    });

    final sessionId = json["sessionId"];
    if (sessionId is! String || sessionId.isEmpty) {
      throw StateError("Unexpected createAppSession response: $json");
    }

    return sessionId;
  }

  Future<List<Map<String, dynamic>>> listAgents() async {
    final json = await _getJson("/agents");
    final agents = json["agents"];
    if (agents is! List) {
      throw StateError("Unexpected listAgents response: $json");
    }
    return agents.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> listAuthProviders() async {
    return _getJson("/auth/providers");
  }

  Future<Map<String, dynamic>> startOpenAiCodexLogin({String? email}) async {
    return _postJson("/auth/openai-codex/start", {
      if (email != null && email.trim().isNotEmpty) "email": email.trim(),
    });
  }

  Future<Map<String, dynamic>> submitOpenAiCodexLogin({
    required String loginId,
    required String redirectUrl,
  }) async {
    return _postJson("/auth/openai-codex/submit", {
      "loginId": loginId,
      "redirectUrl": redirectUrl,
    });
  }
}
