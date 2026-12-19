import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_painter.dart';

class ChoiceRowCard extends StatelessWidget {
  const ChoiceRowCard({
    required this.contentLabel,
    required this.infoLabel,
    required this.copyValue,
    required this.yesLabel,
    required this.destroyLabel,
    required this.onYes,
    required this.onDestroy,
    this.onNo,
    this.noLabel = 'No',
    this.isLoading = false,
  });

  final String contentLabel;
  final String infoLabel;
  final String copyValue;
  final String yesLabel;
  final String destroyLabel;
  final String noLabel;
  final bool isLoading;
  final Future<void> Function() onYes;
  final Future<void> Function() onDestroy;
  final Future<void> Function()? onNo;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const PixelBorderPainter(
        borderColor: pixelBorderColor,
        cornerColor: pixelCornerColor,
        fillColor: Color(0xFF111111),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(text: copyValue),
                      );
                    },
                    child: Text(
                      contentLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  infoLabel,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: PixelBorderButton(
                    label: isLoading ? 'Loading...' : yesLabel,
                    fillColor: menuFillMid,
                    textColor: menuTextLight,
                    minHeight: 36,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    onPressed: isLoading ? null : onYes,
                  ),
                ),
                if (onNo != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: PixelBorderButton(
                      label: noLabel,
                      fillColor: menuFillMid,
                      textColor: menuTextLight,
                      minHeight: 36,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      onPressed: isLoading ? null : onNo,
                    ),
                  ),
                ],
                const SizedBox(width: 10),
                Expanded(
                  child: PixelBorderButton(
                    label: destroyLabel,
                    fillColor: menuFillDelete,
                    textColor: menuTextDanger,
                    minHeight: 36,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    onPressed: isLoading ? null : onDestroy,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
