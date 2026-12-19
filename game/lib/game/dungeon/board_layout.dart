import 'dart:math' as math;
import 'dart:ui';

import 'board_actions.dart';

/// Paint, highlights and pointer hit tests all use the same local rectangles.
class BoardLayout {
  BoardLayout(this.size, {required bool finalRoom}) {
    final w = size.width;
    final h = size.height;
    final wide = w > h * 1.12;
    final short = h < 475;
    final gap = short ? 6.0 : 10.0;
    final pad = short ? 8.0 : 12.0;
    final width = math.min(w - 2 * pad, 1140.0);
    final dockWidth = math.min(width, wide ? 690.0 : 560.0);
    final dockHeight = short
        ? (h * .235).clamp(64.0, 94.0)
        : (h * .16).clamp(92.0, 152.0);
    final statusHeight = short ? 34.0 : 46.0;
    final topHeight = short ? 50.0 : 62.0;
    header = Rect.fromLTWH((w - width) / 2, 0, width, topHeight);
    final bottom = h - pad - dockHeight;
    final sideWidth = (dockWidth - 2 * gap) * .29;
    final margin = (w - dockWidth) / 2;
    boxes[Spot.hands] = Rect.fromLTWH(margin, bottom, sideWidth, dockHeight);
    boxes[Spot.weapon] = Rect.fromLTWH(
      margin + sideWidth + gap,
      bottom,
      dockWidth - 2 * (sideWidth + gap),
      dockHeight,
    );
    boxes[Spot.health] = Rect.fromLTWH(
      w - margin - sideWidth,
      bottom,
      sideWidth,
      dockHeight,
    );
    status = Rect.fromLTWH(
      (w - width) / 2,
      bottom - statusHeight,
      width,
      statusHeight,
    );
    final height = math.max(1.0, status.top - topHeight - gap);
    // Use a single row where it yields a bigger card. A portrait phone gets
    // a two-by-two room. The last two cards can take the whole room.
    final oneRow = math.min((width - 3 * gap) / 4, height / 1.5);
    final grid = math.min((width - gap) / 2, (height - gap) / 3);
    final columns = finalRoom || grid > oneRow ? 2 : 4;
    final rows = finalRoom ? 1 : 4 ~/ columns;
    final cardWidth = math.min(
      math.min(
        (height - (rows - 1) * gap) / (1.5 * rows),
        (width - (columns - 1) * gap) / columns,
      ),
      268.0,
    );
    final cardHeight = cardWidth * 1.5;
    final left = (w - columns * cardWidth - (columns - 1) * gap) / 2;
    final top =
        header.bottom +
        gap +
        (height - rows * cardHeight - (rows - 1) * gap) / 2;
    for (int i = 0; i < rows * columns; i++) {
      boxes[Spot.values[i]] = Rect.fromLTWH(
        left + (i % columns) * (cardWidth + gap),
        top + (i ~/ columns) * (cardHeight + gap),
        cardWidth,
        cardHeight,
      );
    }
  }

  final Size size;
  final boxes = <Spot, Rect>{};
  late final Rect header;
  late final Rect status;

  Spot? at(Offset point) {
    for (final entry in boxes.entries) {
      if (entry.value.contains(point)) return entry.key;
    }
    return null;
  }
}
