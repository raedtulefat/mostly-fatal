import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/stone.dart';

class Modal extends StatelessWidget {
  const Modal({
    required this.title,
    required this.child,
    required this.onClose,
    this.maxWidth = 520,
    this.heightFraction = 0.6,
  });

  final String title;
  final Widget child;
  final VoidCallback onClose;
  final double maxWidth;
  final double heightFraction;

  @override
  Widget build(BuildContext context) {
    final panel = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: ListenableBuilder(
                listenable: stone,
                builder: (context, _) => CustomPaint(
                  painter: StonePainter.modal(
                    stone.buttonSeed(
                      'modal:$title',
                      instance: identityHashCode(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: StonePainter.modalPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(child: child),
              ],
            ),
          ),
        ],
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Container(color: Colors.black54),
          ),
        ),
        SafeArea(
          minimum: const EdgeInsets.only(top: 8),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxHeight = constraints.maxHeight * heightFraction;
              return Align(
                alignment: const Alignment(0, -0.12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxWidth,
                      maxHeight: maxHeight,
                    ),
                    child: panel,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
