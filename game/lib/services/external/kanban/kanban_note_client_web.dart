import "dart:convert";

// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import "dart:html" as html;

Future<void> submitKanbanNote(String note) async {
  await html.HttpRequest.request(
    "/api/kanban-note",
    method: "POST",
    sendData: jsonEncode({"text": note}),
    requestHeaders: const {
      "Content-Type": "application/json",
    },
  );
}
