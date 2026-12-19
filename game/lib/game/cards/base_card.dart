import 'package:flutter/painting.dart';
import 'package:mostly_fatal/game/game_object.dart';

class BaseCard extends GameObject {
  BaseCard({
    this.title = 'base card',
    double tileX = 0,
    double tileY = 0,
  })  : _titlePainter = TextPainter(
          text: TextSpan(
            text: title,
            style: _titleStyle,
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        ),
        super(
          tileX: tileX,
          tileY: tileY,
          tileWidth: 3,
          tileHeight: 5,
        );

  static const double aspectRatio = 1.4;
  static const double _titleMaxWidthFactor = 0.8;
  static const double _titleTopPaddingFactor = 0.12;
  static const double _borderWidth = 2.0;

  static final Paint _fillPaint = Paint()..color = const Color(0xFFF6F1E8);
  static final Paint _flickedFillPaint = Paint()
    ..color = const Color(0xFFE53935);
  static final Paint _borderPaint = Paint()
    ..color = const Color(0xFF202020)
    ..style = PaintingStyle.stroke
    ..strokeWidth = _borderWidth;

  static const TextStyle _titleStyle = TextStyle(
    color: Color(0xFF1A1A1A),
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.1,
  );

  String title;
  final TextPainter _titlePainter;
  double? _lastTitleMaxWidth;
  bool isFlicked = false;

  int? debugInstanceId;

  void setTitle(String nextTitle) {
    if (nextTitle == title) {
      return;
    }
    title = nextTitle;
    _titlePainter.text = TextSpan(
      text: title,
      style: _titleStyle,
    );
    _lastTitleMaxWidth = null;
  }

  void render(Canvas canvas, Rect rect) {
    final radius = Radius.circular(rect.shortestSide * 0.08);
    final cardRRect = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(cardRRect, isFlicked ? _flickedFillPaint : _fillPaint);
    canvas.drawRRect(cardRRect, _borderPaint);

    final titleMaxWidth = rect.width * _titleMaxWidthFactor;
    if (_lastTitleMaxWidth != titleMaxWidth) {
      _titlePainter.layout(maxWidth: titleMaxWidth);
      _lastTitleMaxWidth = titleMaxWidth;
    }

    final titleSize = _titlePainter.size;
    final titleOffset = Offset(
      rect.left + (rect.width - titleSize.width) / 2,
      rect.top + rect.height * _titleTopPaddingFactor,
    );
    _titlePainter.paint(canvas, titleOffset);

    // Card instance id for quick visual tracking during playtests.
    final instanceId = debugInstanceId;
    if (instanceId != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: instanceId.toString(),
          style: const TextStyle(
            color: Color(0xFF1A1A1A),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(rect.left + 10, rect.bottom - tp.height - 10));
    }
  }
}
