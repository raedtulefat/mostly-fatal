import 'package:material_ui/material_ui.dart';

import 'board_layout.dart';
import 'board_widgets.dart';
import 'card_motion.dart';
import 'card_stock.dart';
import 'run.dart';

/// The layer order is physical: returning cards go under the pile, newly
/// dealt cards and cards in the player's hand pass above it.
class TableFlights extends StatelessWidget {
  const TableFlights({
    super.key,
    required this.layout,
    required this.motion,
    required this.source,
    required this.clock,
  });
  final BoardLayout layout;
  final TableMotion motion;
  final DungeonRun source;
  final Animation<double> clock;

  Widget _flight(CardFlight flight, double ms) {
    final progress = flight.progress(ms);
    if ((progress == 1 && flight.lands == null) ||
        (ms <= flight.start && flight.kind == FlightKind.deal)) {
      return const SizedBox.shrink();
    }
    final pose = flight.at(progress);
    final back = pose.turn > .5;
    final hit = flight.kind == FlightKind.hit;
    final Widget surface = back
        ? flight.detail == null
              ? const PrintedBack()
              : CardDetailsBack(run: source, spot: flight.detail!)
        : CardFace(flight.card);
    final card = CardStock(pose: pose, child: surface);
    return Positioned.fromRect(
      key: ValueKey('flight-${flight.kind.name}-${flight.card.name}'),
      rect: pose.rect,
      child: hit
          ? Stack(
              fit: StackFit.expand,
              children: [
                Opacity(opacity: 1 - progress * progress, child: card),
                CustomPaint(painter: Slash(progress)),
              ],
            )
          : card,
    );
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final ms = clock.value * motion.duration;
        return Stack(
          children: [
            for (final path in motion.flights)
              if (path.kind == FlightKind.tuck) _flight(path, ms),
            DrawPile(layout: layout, count: motion.deckCount(ms)),
            for (final path in motion.flights)
              if (path.kind != FlightKind.tuck) _flight(path, ms),
          ],
        );
      },
    ),
  );
}
