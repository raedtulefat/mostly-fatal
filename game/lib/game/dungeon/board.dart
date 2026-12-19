import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'board_actions.dart';
import 'board_dialogs.dart';
import 'board_layout.dart';
import 'board_widgets.dart';
import 'deck.dart';
import 'run.dart';
import 'session.dart';

class DungeonBoard extends StatefulWidget {
  const DungeonBoard({
    super.key,
    required this.session,
    required this.onMenu,
    required this.onRestart,
    required this.onLeave,
    this.suspended = false,
    this.practiceHint,
  });

  final DungeonSession session;
  final VoidCallback onMenu, onRestart, onLeave;
  final bool suspended;
  final String? Function(DungeonRun run)? practiceHint;

  @override
  State<DungeonBoard> createState() => _DungeonBoardState();
}

class _Drag {
  _Drag(this.pointer, this.from, this.source, this.start) : point = start;
  final int pointer;
  final DungeonRun from;
  final Spot source;
  final Offset start;
  Offset point;
  bool lifted = false;
  Spot? over;
}

typedef _Effect = ({Rect from, Rect to, DungeonCard card, bool slash});

class _DungeonBoardState extends State<DungeonBoard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _surface = GlobalKey();
  final _cursor = ValueNotifier(Offset.zero);
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 190),
  );
  BoardLayout? _layout;
  _Drag? _drag;
  _Effect? _effect;
  String? _notice;
  Spot? _focused;
  DungeonRun? _observed;
  bool _inspecting = false;

  bool get _blocked => widget.suspended || _inspecting;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
  }

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape &&
        _drag != null) {
      _cancel();
      return true;
    }
    return false;
  }

  @override
  void didUpdateWidget(DungeonBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suspended || oldWidget.session != widget.session) {
      _drag = null;
      _effect = null;
      _motion.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _cancel();
  }

  @override
  void didChangeMetrics() => _cancel();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_key);
    _cursor.dispose();
    _motion.dispose();
    super.dispose();
  }

  void _cancel() {
    if (mounted && _drag != null) setState(() => _drag = null);
  }

  Offset _point(PointerEvent e) =>
      (_surface.currentContext!.findRenderObject()! as RenderBox).globalToLocal(
        e.position,
      );

  void _down(PointerDownEvent e, Spot spot, DungeonRun run) {
    if (_blocked ||
        _drag != null ||
        e.buttons != 1 ||
        run.finished ||
        !identical(run, widget.session.run))
      return;
    _motion.stop();
    _effect = null;
    final point = _point(e);
    _cursor.value = point;
    setState(() {
      _drag = _Drag(e.pointer, run, spot, point);
      _notice = null;
    });
  }

  void _move(PointerEvent e) {
    final drag = _drag;
    if (drag == null || drag.pointer != e.pointer) return;
    if (_blocked || !identical(drag.from, widget.session.run)) {
      _cancel();
      return;
    }
    final p = _point(e);
    drag.point = p;
    if (!drag.lifted && (p - drag.start).distance < 7) return;
    final over = _layout!.at(p);
    _cursor.value = p;
    if (!drag.lifted || over != drag.over) {
      setState(() {
        drag.lifted = true;
        drag.over = over;
      });
    }
  }

  void _up(PointerUpEvent e) {
    final drag = _drag;
    if (drag == null || drag.pointer != e.pointer) return;
    _move(e);
    if (_drag != drag) return;
    setState(() => _drag = null);
    if (!drag.lifted) {
      _inspect(drag.from, drag.source);
      return;
    }
    final dest = drag.over;
    final move = dest == null ? null : drag.source.dropOn(dest, drag.from);
    if (move != null && drag.from.blocked(move) == null) {
      _commit(drag.from, move);
      return;
    }
    final card = drag.source.card(drag.from);
    final home = _layout!.boxes[drag.source]!;
    if (card != null) {
      _animate((
        card: card,
        from: _floatingRect(drag.point),
        to: home,
        slash: false,
      ));
    }
    final blocked = move == null ? null : drag.from.blocked(move);
    _say(blocked == null ? 'Move cancelled.' : reason(blocked, drag.from));
  }

  void _animate(_Effect effect) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _effect = effect;
    _motion.forward(from: 0);
  }

  void _say(String message) => setState(() => _notice = message);

  Future<void> _inspect(DungeonRun run, Spot source) async {
    if (_blocked || _drag != null || !identical(run, widget.session.run))
      return;
    if (source.card(run) == null) {
      _say(source.hint(run));
      return;
    }
    _inspecting = true;
    try {
      final move = await inspectCard(context, run, source);
      if (mounted && move != null && !widget.suspended) _commit(run, move);
    } finally {
      _inspecting = false;
    }
  }

  void _commit(DungeonRun run, Move move) {
    if (widget.suspended || _drag != null) return;
    if (!widget.session.play(run, move)) return;
    final next = widget.session.run!;
    if (move.isFight && !next.finished) {
      final rect = _layout!.boxes[Spot.values[run.slots.indexOf(move.target)]]!;
      _animate((card: move.target!, from: rect, to: rect, slash: true));
    }
    setState(() {
      _observed = next;
      _notice = widget.practiceHint?.call(next) ?? moveReport(run, move, next);
      _focused = null;
    });
    if (!next.finished &&
        (next.number != run.number || move.kind == MoveKind.flee)) {
      warmRoom(context, next);
    }
  }

  Rect _floatingRect(Offset p) {
    final layout = _layout!;
    final dock = layout.boxes[Spot.hands]!;
    final width = math.min(100.0, layout.boxes[Spot.first]!.width * .70);
    // A card held over a dock should never cover its damage or cost preview.
    final overDock = p.dy >= dock.top;
    final w = overDock ? math.min(width, dock.height * .51) : width;
    final y = overDock ? dock.center.dy : p.dy - w * .43;
    final x = p.dx.clamp(w / 2, layout.size.width - w / 2);
    return Rect.fromCenter(center: Offset(x, y), width: w, height: 1.5 * w);
  }

  String _feedback(DungeonRun run) {
    final drag = _drag;
    if (drag != null) {
      final over = drag.over;
      if (over != null) {
        final move = drag.source.dropOn(over, run);
        if (move != null) return preview(run, move);
      }
      return drag.source.hint(run);
    }
    if (_notice != null) return _notice!;
    final hint = widget.practiceHint?.call(run);
    if (hint != null) return hint;
    if (run.isFinalRoom)
      return 'Last room. Resolve both cards. You cannot flee.';
    if (run.fledLastRoom && run.played == 0)
      return 'You fled the last room. Face this one.';
    if (run.movesLeft == 1)
      return 'One move left. The other card goes to the next room.';
    return 'Drag to play. Tap a card to inspect it and choose a move.';
  }

  Widget _tile(Spot spot, DungeonRun run) {
    final card = spot.card(run);
    if (spot.inRoom && card == null) return const EmptySlot();
    final drag = _drag;
    final possible = drag?.source.dropOn(spot, run);
    final allowed = possible != null && run.blocked(possible) == null;
    final hovered = drag?.over == spot;
    final source = drag?.source == spot;
    final active = drag != null && drag.source.card(run) != null;
    final lit = active && allowed;
    final faded = active && !source && !allowed;
    final mark = hovered && !source && active
        ? (allowed ? Icons.check_circle : Icons.cancel)
        : null;
    final label = spot == Spot.health
        ? 'Health, ${run.hp} of 20, ${run.healUsed ? "healing used" : "healing ready"}'
        : spot == Spot.hands
        ? 'Fight barehanded'
        : card == null
        ? 'Empty weapon slot'
        : '${spot == Spot.weapon ? "Equipped " : ""}${card.name}, ${card.kind.name}, power ${card.power}${spot == Spot.weapon ? ", ${weaponLimit(run)}" : ""}';
    final content = spot.inRoom
        ? CardFace(card!, key: ValueKey(card))
        : DockTile(spot: spot, run: run);
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: () => _inspect(run, spot),
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) {
          if (mounted)
            setState(
              () => _focused = value
                  ? spot
                  : _focused == spot
                  ? null
                  : _focused,
            );
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _inspect(run, spot);
              return null;
            },
          ),
        },
        child: Listener(
          key: ValueKey('spot-${spot.name}'),
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e, spot, run),
          onPointerMove: _move,
          onPointerUp: _up,
          onPointerCancel: (e) {
            if (e.pointer == _drag?.pointer) _cancel();
          },
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Opacity(
                opacity: faded
                    ? .43
                    : source && drag!.lifted
                    ? .48
                    : 1,
                child: content,
              ),
              if (lit || _focused == spot || mark != null)
                Positioned(
                  left: -2,
                  top: -2,
                  right: -2,
                  bottom: -2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(spot.inRoom ? 5 : 11),
                      border: Border.all(
                        color: mark == Icons.cancel ? danger : amber,
                        width: hovered ? 4 : 2,
                      ),
                      boxShadow: lit
                          ? [
                              BoxShadow(
                                color: amber.withValues(
                                  alpha: hovered ? .2 : .07,
                                ),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              if (lit || mark != null)
                Positioned(
                  right: 3,
                  top: spot.inRoom ? null : 3,
                  bottom: spot.inRoom ? 3 : null,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xff1b1510),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      mark ?? Icons.add_circle_outline,
                      size: 22,
                      color: lit ? amber : danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _effects() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) {
            final fx = _effect;
            if (fx == null || !_motion.isAnimating)
              return const SizedBox.shrink();
            final t = Curves.easeOut.transform(_motion.value);
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: Rect.lerp(fx.from, fx.to, t)!,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Opacity(opacity: 1 - t, child: CardFace(fx.card)),
                      if (fx.slash) CustomPaint(painter: Slash(_motion.value)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _floating(DungeonCard card) => Positioned.fill(
    child: IgnorePointer(
      child: ValueListenableBuilder<Offset>(
        valueListenable: _cursor,
        child: Opacity(opacity: .82, child: CardFace(card)),
        builder: (_, p, child) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(rect: _floatingRect(p), child: child!),
          ],
        ),
      ),
    ),
  );

  Widget _status(DungeonRun run, BoardLayout layout) {
    if (widget.session.saveFailed && _drag == null) {
      return Center(
        child: TextButton(
          onPressed: widget.session.retrySave,
          child: const Text(
            'Couldn’t save. Tap to retry.',
            style: TextStyle(color: danger),
          ),
        ),
      );
    }
    final text = _feedback(run);
    final hover = _drag?.over;
    final move = hover == null ? null : _drag?.source.dropOn(hover, run);
    final warning =
        move != null &&
        (run.blocked(move) != null || run.hp + run.hpChange(move) <= 0);
    return ColoredBox(
      color: _drag?.lifted == true
          ? const Color(0xf4111217)
          : Colors.transparent,
      child: Semantics(
        liveRegion: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: math.max(320, layout.status.width),
            child: Text(
              text,
              key: const ValueKey('move-feedback'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: layout.size.height < 475 ? 13 : 15,
                fontWeight: FontWeight.w600,
                height: 1.12,
                color: warning
                    ? danger
                    : _drag == null
                    ? secondaryInk
                    : amber,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _table(DungeonRun run, Size size) {
    if (_layout?.size != size) {
      _drag = null;
      _effect = null;
    }
    final layout = _layout = BoardLayout(size, finalRoom: run.isFinalRoom);
    final held = _drag?.source.card(run);
    return Stack(
      key: _surface,
      fit: StackFit.expand,
      children: [
        Positioned.fromRect(
          rect: layout.header,
          child: IgnorePointer(
            ignoring: _drag != null,
            child: BoardHeader(
              run: run,
              practice: widget.practiceHint != null,
              onMenu: widget.onMenu,
              onFlee: () => _commit(run, const Move.flee()),
              onBlocked: _say,
            ),
          ),
        ),
        for (final entry in layout.boxes.entries)
          Positioned.fromRect(
            rect: entry.value,
            key: ValueKey(entry.key),
            child: _tile(entry.key, run),
          ),
        _effects(),
        if (_drag?.lifted == true && held != null) _floating(held),
        Positioned.fromRect(rect: layout.status, child: _status(run, layout)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final run = widget.session.run;
      if (run == null) return const SizedBox.shrink();
      if (!identical(_observed, run)) {
        _observed = run;
        _drag = null;
        _notice = null;
        _effect = null;
        if (!run.finished) warmRoom(context, run);
      }
      if (run.finished)
        return RunResult(
          run: run,
          onRestart: widget.onRestart,
          onMenu: widget.onLeave,
          onRetrySave: widget.session.saveFailed
              ? widget.session.retrySave
              : null,
        );
      return ExcludeFocus(
        excluding: widget.suspended,
        child: AbsorbPointer(
          absorbing: widget.suspended,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                colors: [Color(0xff28262a), Color(0xff101116)],
                radius: .86,
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = Size(
                    math.max(272, box.maxWidth),
                    math.max(236, box.maxHeight),
                  );
                  final board = SizedBox.fromSize(
                    size: size,
                    child: _table(run, size),
                  );
                  return size == box.biggest ? board : FittedBox(child: board);
                },
              ),
            ),
          ),
        ),
      );
    },
  );
}
