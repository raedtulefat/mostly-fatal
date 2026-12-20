import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/stone.dart';

const modalCopy = TextStyle(
  fontFamily: 'Crimson Pro',
  fontSize: 19,
  height: 1.18,
  fontWeight: FontWeight.w600,
  color: Color(0xffffeccc),
);

/// Route-based prompts use the same panel as the pause and settings overlays.
/// Keep the Navigator barrier for back, Escape and focus traversal. The
/// full-screen Modal below handles the one visible scrim and outside taps.
Future<T?> showGameModal<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  double maxWidth = 430,
}) => showDialog<T>(
  context: context,
  useSafeArea: false,
  barrierColor: Colors.transparent,
  builder: (route) => Material(
    type: MaterialType.transparency,
    child: Modal(
      title: title,
      maxWidth: maxWidth,
      heightFraction: .93,
      onClose: () => Navigator.of(route).maybePop(),
      child: Builder(builder: builder),
    ),
  ),
);

/// Preserve the utility sheets' drag-to-dismiss and keyboard behaviour.
Future<T?> showGameSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (ctx) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * .8,
          maxWidth: 540,
        ),
        child: Theme(
          data: ThemeData(
            colorScheme: const ColorScheme.dark(
              surface: Color(0xff211f22),
              primary: Color(0xffffcf83),
              onSurface: Color(0xffffefda),
            ),
          ),
          child: StonePanel(
            title: title,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  ),
);

class StonePanel extends StatelessWidget {
  const StonePanel({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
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
            Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'mostly-fatal',
                    fontSize: 27,
                    height: 1.1,
                    color: Color(0xffffdb9e),
                    shadows: [
                      Shadow(
                        offset: Offset(0, 2),
                        blurRadius: 3,
                        color: Colors.black,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: child),
          ],
        ),
      ),
    ],
  );
}

class Modal extends StatelessWidget {
  const Modal({
    super.key,
    required this.title,
    required this.child,
    required this.onClose,
    this.maxWidth = 520,
    this.heightFraction = .6,
  });
  final String title;
  final Widget child;
  final VoidCallback onClose;
  final double maxWidth;
  final double heightFraction;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onClose,
          excludeFromSemantics: true,
          child: const ColoredBox(color: Colors.black54),
        ),
      ),
      SafeArea(
        minimum: const EdgeInsets.only(top: 8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Align(
              alignment: const Alignment(0, -.12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: maxWidth,
                    maxHeight: constraints.maxHeight * heightFraction,
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {},
                    excludeFromSemantics: true,
                    child: StonePanel(title: title, child: child),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );
}
