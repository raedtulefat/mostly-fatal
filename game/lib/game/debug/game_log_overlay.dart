import 'dart:math' as math;
import 'package:flutter/painting.dart';

enum GameLogType { normal, danger, success, selfTalk }

class GameLogOverlay {
  GameLogOverlay({int maxEntries = _defaultMaxEntries})
      : _maxEntries = maxEntries;

  static const int _defaultMaxEntries = 4;
  static const Duration _entryLifetime = Duration(seconds: 2);
  static const double _edgeInset = 16.0;
  static const double _entrySpacing = 8.0;
  static const double _entryPaddingX = 12.0;
  static const double _entryPaddingY = 8.0;
  static const double _maxWidthFactor = 0.65;
  static const double _maxWidthCap = 420.0;
  static const Radius _entryRadius = Radius.circular(10);

  static const TextStyle _baseTextStyle = TextStyle(
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  final int _maxEntries;
  final List<_GameLogEntry> _entries = <_GameLogEntry>[];
  double _lastMaxWidth = -1;
  Size _lastBoundsSize = Size.zero;
  bool _layoutDirty = false;

  void addEntry(String text, {GameLogType type = GameLogType.normal}) {
    if (text.isEmpty) {
      return;
    }
    final last = _entries.isNotEmpty ? _entries.last : null;
    if (last != null && last.text == text && last.type == type) {
      return;
    }
    // ignore: avoid_print
    print('[GameLog][${type.name}] $text');
    final entry = _GameLogEntry(
      text: text,
      type: type,
      textStyle: _textStyleFor(type),
      backgroundColor: _backgroundFor(type),
    );
    _entries.add(entry);
    _trimIfNeeded();
    _layoutDirty = true;
    _scheduleExpiry(entry);
  }

  void render(Canvas canvas, Rect bounds) {
    if (_entries.isEmpty || bounds.isEmpty) {
      return;
    }
    final maxWidth = _resolveMaxWidth(bounds);
    if (_layoutDirty ||
        _lastMaxWidth != maxWidth ||
        _lastBoundsSize != bounds.size) {
      _layoutEntries(bounds, maxWidth);
    }
    for (final entry in _entries) {
      entry.render(canvas);
    }
  }

  void _layoutEntries(Rect bounds, double maxWidth) {
    _layoutDirty = false;
    _lastMaxWidth = maxWidth;
    _lastBoundsSize = bounds.size;
    final maxTextWidth = math.max(0.0, maxWidth - _entryPaddingX * 2);
    var y = bounds.bottom - _edgeInset;
    for (var index = _entries.length - 1; index >= 0; index--) {
      final entry = _entries[index];
      entry.layout(
        maxTextWidth: maxTextWidth,
        paddingX: _entryPaddingX,
        paddingY: _entryPaddingY,
      );
      final entrySize = entry.size;
      y -= entrySize.height;
      entry.position(
        origin: Offset(bounds.left + _edgeInset, y),
        paddingX: _entryPaddingX,
        paddingY: _entryPaddingY,
        radius: _entryRadius,
      );
      y -= _entrySpacing;
    }
  }

  double _resolveMaxWidth(Rect bounds) {
    final candidate = bounds.width * _maxWidthFactor;
    return math.min(candidate, _maxWidthCap);
  }

  void _trimIfNeeded() {
    while (_entries.length > _maxEntries) {
      _entries.removeAt(0);
    }
  }

  void _scheduleExpiry(_GameLogEntry entry) {
    Future<void>.delayed(_entryLifetime, () {
      if (!_entries.remove(entry)) {
        return;
      }
      _layoutDirty = true;
    });
  }

  static TextStyle _textStyleFor(GameLogType type) {
    return _baseTextStyle.copyWith(color: _textColorFor(type));
  }

  static Color _textColorFor(GameLogType type) {
    switch (type) {
      case GameLogType.danger:
        return const Color(0xFFFFD6D6);
      case GameLogType.success:
        return const Color(0xFFD5F5E1);
      case GameLogType.selfTalk:
        return const Color(0xFFD7E8FF);
      case GameLogType.normal:
        return const Color(0xFFF2F2F2);
    }
  }

  static Color _backgroundFor(GameLogType type) {
    switch (type) {
      case GameLogType.danger:
        return const Color(0xCC3A1010);
      case GameLogType.success:
        return const Color(0xCC0F2E1A);
      case GameLogType.selfTalk:
        return const Color(0xCC10263D);
      case GameLogType.normal:
        return const Color(0xCC1C1C1C);
    }
  }
}

class _GameLogEntry {
  _GameLogEntry({
    required this.text,
    required this.type,
    required TextStyle textStyle,
    required Color backgroundColor,
  })  : _textPainter = TextPainter(
          text: TextSpan(text: text, style: textStyle),
          textAlign: TextAlign.left,
          textDirection: TextDirection.ltr,
        ),
        _backgroundPaint = Paint()..color = backgroundColor;

  final String text;
  final GameLogType type;
  final TextPainter _textPainter;
  final Paint _backgroundPaint;
  double _lastMaxWidth = -1;
  Size _size = Size.zero;
  RRect? _background;
  Offset? _textOffset;

  Size get size => _size;

  void layout({
    required double maxTextWidth,
    required double paddingX,
    required double paddingY,
  }) {
    if (_lastMaxWidth != maxTextWidth) {
      _textPainter.layout(maxWidth: maxTextWidth);
      _lastMaxWidth = maxTextWidth;
    }
    final textSize = _textPainter.size;
    _size = Size(
      textSize.width + paddingX * 2,
      textSize.height + paddingY * 2,
    );
  }

  void position({
    required Offset origin,
    required double paddingX,
    required double paddingY,
    required Radius radius,
  }) {
    final rect = Rect.fromLTWH(origin.dx, origin.dy, _size.width, _size.height);
    _background = RRect.fromRectAndRadius(rect, radius);
    _textOffset = Offset(origin.dx + paddingX, origin.dy + paddingY);
  }

  void render(Canvas canvas) {
    final background = _background;
    final textOffset = _textOffset;
    if (background == null || textOffset == null) {
      return;
    }
    canvas.drawRRect(background, _backgroundPaint);
    _textPainter.paint(canvas, textOffset);
  }
}
