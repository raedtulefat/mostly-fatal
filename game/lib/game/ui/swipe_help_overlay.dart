import "dart:math" as math;
import "package:flutter/foundation.dart" show ValueListenable;
import "package:material_ui/material_ui.dart";

class SwipeHelpInfo {
  const SwipeHelpInfo({
    required this.text,
    required this.cardRect,
  });

  final String text;
  final Rect cardRect;
}

/// Shows a contextual helper while the player is holding a card
/// inside a swipe region (before release).
class SwipeHelpOverlay extends StatelessWidget {
  const SwipeHelpOverlay({
    required this.infoListenable,
    super.key,
  });

  final ValueListenable<SwipeHelpInfo?> infoListenable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;

        return ValueListenableBuilder<SwipeHelpInfo?>(
          valueListenable: infoListenable,
          builder: (context, info, _) {
            final value = info?.text.trim() ?? "";
            if (value.isEmpty || info == null) {
              return const SizedBox.shrink();
            }

            final rect = info.cardRect;

            // Prefer above the card; if not enough space, place below.
            final preferredTop = rect.top - 56;
            final belowTop = rect.bottom + 10;
            final top = preferredTop >= 8.0
                ? preferredTop
                : (belowTop <= maxH - 8.0 ? belowTop : 8.0);

            final parts = value.split(":");
            final hasPrefix = parts.length >= 2;
            final prefix = hasPrefix ? parts.first.trim() : "";
            final body = hasPrefix
                ? value.substring(value.indexOf(":") + 1).trim()
                : value;

            final left =
                rect.left.clamp(8.0, math.max(8.0, maxW - 8.0)).toDouble();
            final width = math.max(
              120.0,
              math.min(rect.width, maxW - left - 8.0),
            );

            return IgnorePointer(
              child: Stack(
                children: [
                  Positioned(
                    left: left,
                    top: top,
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: hasPrefix
                          ? RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.25,
                                ),
                                children: [
                                  TextSpan(
                                    text: "$prefix: ",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  TextSpan(text: body),
                                ],
                              ),
                            )
                          : Text(
                              value,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                height: 1.25,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
