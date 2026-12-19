import "package:material_ui/material_ui.dart";
import "package:flutter/foundation.dart" show ValueListenable;

/// Shows a short, large action hint in the center of the screen.
///
/// MVP: driven by a `ValueListenable<String?>`.
class ActionHintOverlay extends StatelessWidget {
  const ActionHintOverlay({
    required this.textListenable,
    super.key,
  });

  final ValueListenable<String?> textListenable;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: textListenable,
      builder: (context, text, _) {
        final value = (text ?? "").trim();
        if (value.isEmpty) {
          return const SizedBox.shrink();
        }

        return IgnorePointer(
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 56,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
