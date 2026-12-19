/// Extract text from pi message objects.
///
/// pi-bridge returns the raw `session.messages` array from pi-coding-agent.
/// We keep parsing tolerant because upstream message shapes can evolve.
class PiMessageExtractor {
  static String extractLastAssistantText(List<dynamic> messages) {
    for (var i = messages.length - 1; i >= 0; i--) {
      final m = messages[i];
      if (m is! Map) continue;

      final role = (m["role"] ?? m["type"])?.toString();
      if (role == null) continue;

      if (role.toLowerCase() != "assistant") continue;

      final content = m["content"];
      final text = _contentToText(content);
      if (text.trim().isNotEmpty) return text.trim();

      final err = m["errorMessage"]?.toString();
      if (err != null && err.trim().isNotEmpty) return err.trim();
    }

    return "";
  }

  static String _contentToText(dynamic content) {
    if (content == null) return "";

    if (content is String) {
      return content;
    }

    if (content is List) {
      final out = <String>[];
      for (final part in content) {
        if (part is Map) {
          final type = part["type"]?.toString();
          if (type == "text") {
            final t = part["text"]?.toString();
            if (t != null) out.add(t);
          }
        } else if (part is String) {
          out.add(part);
        }
      }
      return out.join("\n");
    }

    if (content is Map) {
      final t = content["text"]?.toString();
      if (t != null) return t;
    }

    return content.toString();
  }
}
