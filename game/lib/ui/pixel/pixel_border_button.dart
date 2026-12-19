import 'dart:ui' as ui;

import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/stone.dart';

class PixelBorderButton extends StatefulWidget {
  const PixelBorderButton({
    super.key,
    required this.label,
    this.fillColor = menuFillPrimary,
    this.textColor = menuTextDark,
    this.onPressed,
    this.icon,
    this.detail,
    this.minHeight = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String label;
  final String? detail;
  final IconData? icon;
  final Color fillColor;
  final Color textColor;
  final VoidCallback? onPressed;
  final double minHeight;
  final EdgeInsets padding;

  @override
  State<PixelBorderButton> createState() => _PixelBorderButtonState();
}

class _PixelBorderButtonState extends State<PixelBorderButton> {
  bool _pressed = false;
  bool _highlight = false;
  late final identity = widget.label.split(':').first;
  late int _instance = identityHashCode(this);
  ui.FragmentShader? _shader;

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final danger =
        widget.fillColor == menuFillDelete ||
        widget.textColor == menuTextDanger;
    final ink = !enabled
        ? const Color(0xffe1d5c5)
        : danger
        ? const Color(0xfffff1d9)
        : const Color(0xff321504);
    final icon = widget.icon;
    final pressed = enabled && _pressed;
    final caption = Text(
      widget.label,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'mostly-fatal',
        fontSize: 20,
        height: 1.18,
        color: ink,
      ),
    );
    final face = ListenableBuilder(
      listenable: stone,
      builder: (context, child) => RepaintBoundary(
        child: CustomPaint(
          painter: StonePainter(
            stone.buttonSeed(identity, instance: _instance),
            enabled,
            danger,
            pressed,
            stone.dynamicSlabs
                ? (_shader ??= stone.program?.fragmentShader())
                : null,
          ),
          child: child,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: widget.minHeight < 48 ? 48 : widget.minHeight,
        ),
        child: Padding(
          padding: widget.padding,
          child: Center(
            widthFactor: icon == null ? null : 1,
            child: Transform.translate(
              offset: Offset(0, pressed ? 0 : -2),
              child: icon != null
                  ? Icon(icon, color: ink, size: 20)
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: widget.detail == null
                          ? caption
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                caption,
                                const SizedBox(width: 14),
                                Text(
                                  widget.detail!,
                                  style: TextStyle(
                                    color: ink,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                    ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.detail == null
          ? widget.label
          : '${widget.label}, ${widget.detail}',
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (focused) {
          if (mounted && _highlight != focused) {
            setState(() => _highlight = focused);
          }
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTapUp: enabled
              ? (_) => setState(() {
                  _pressed = false;
                  if (stone.dynamicSlabs && !stone.locked) _instance++;
                })
              : null,
          onTap: widget.onPressed,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: enabled && _highlight
                  ? Border.all(color: const Color(0xfffff3cb), width: 2)
                  : null,
            ),
            child: face,
          ),
        ),
      ),
    );
  }
}
