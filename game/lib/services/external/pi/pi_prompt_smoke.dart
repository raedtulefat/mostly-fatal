import "dart:io";

import "pi_bridge_client.dart";
import "pi_message_extractor.dart";

/// Smoke test (terminal-only): prompt the active pi session and print the last assistant text.
///
/// Usage:
///   PI_BRIDGE_URL=http://127.0.0.1:8787 PI_USER_ID=local-user dart run lib/services/external/pi/pi_prompt_smoke.dart
Future<void> main() async {
  final base = Uri.parse(
      Platform.environment["PI_BRIDGE_URL"] ?? "http://127.0.0.1:8787");
  final apiKey = Platform.environment["PI_BRIDGE_API_KEY"];
  final userId = Platform.environment["PI_USER_ID"];

  final client = PiBridgeClient(baseUrl: base, apiKey: apiKey, userId: userId);

  // "whatever agent currently running" = reuse first active in-memory session if present,
  // otherwise create one.
  final sessionId = await client.getOrCreateActiveSession(
    cwd: Platform.environment["PI_TARGET_CWD"],
  );

  const target = 'echo "Hello World!"';

  // Keep it extremely explicit.
  final prompt = [
    "You are a copier.",
    "Reply with EXACTLY this single line and nothing else:",
    target,
  ].join("\n");

  await client.prompt(
      sessionId: sessionId, message: prompt, waitForCompletion: true);

  final messages = await client.getMessages(sessionId: sessionId);
  final last = PiMessageExtractor.extractLastAssistantText(messages);

  stdout.writeln(last);

  if (last.trim() != target) {
    stderr.writeln("[FAIL] Expected: $target");
    exitCode = 1;
  }
}
