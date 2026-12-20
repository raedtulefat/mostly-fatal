import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'board_actions.dart';
import 'board_dialogs.dart';
import 'board_layout.dart';
import 'board_widgets.dart';
import 'card_motion.dart';
import 'card_stock.dart';
import 'run.dart';
import 'session.dart';
import 'table_flights.dart';

class DungeonBoard extends StatefulWidget {
  const DungeonBoard({
    super.key,
    required this.session,
    required this.onMenu,
    required this.onRestart,
    required this.onLeave,
    this.suspended = false,
    this.practiceHint,
    this.launchComplete,
  });

  final DungeonSession session;
  final VoidCallback onMenu, onRestart, onLeave;
  final bool suspended;
  final String? Function(DungeonRun run)? practiceHint;
  final Future<void>? launchComplete;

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
  Offset get delta => point - start;
}

class _DungeonBoardState extends State<DungeonBoard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _surface = GlobalKey();
  final _cursor = ValueNotifier(Offset.zero);
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _motion = null);
      }
    });
  late Placement _placement;
  late BoardLayout _layout;
  DungeonRun? _observed;
  DungeonRun? _prior;
  TableMotion? _motion;
  _Drag? _drag;
  Spot? _inspecting, _focused;
  String? _notice;
  Timer? _noticeTimer;
  bool _opening = false;
  Future<void>? _ready;

  bool get _busy => widget.suspended || _motion?.dealing == true;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void didUpdateWidget(DungeonBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suspended || oldWidget.session != widget.session) {
      _resetInput();
      if (oldWidget.session != widget.session) _observed = null;
    }
  }

  void _resetInput() {
    _drag = null;
    _inspecting = null;
    _motion = null;
    _clock.stop();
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
    _noticeTimer?.cancel();
    _cursor.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _clearNotice() {
    _noticeTimer?.cancel();
    _notice = null;
  }

  void _say(String message) {
    _clearNotice();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  void _cancel() {
    if (mounted && _drag != null) setState(() => _drag = null);
  }

  void _animate(TableMotion motion, DungeonRun before, {bool opening = false}) {
    _clock.stop();
    _motion = null;
    if (_reduced || widget.suspended) return;
    _motion = motion;
    _prior = before;
    _clock.duration = Duration(milliseconds: motion.duration);
    _clock.value = 0;
    if (opening) {
      // A native game can be loaded under the launch message. Keep all four
      // cards on the deck until the player can actually see the first deal.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final launch = widget.launchComplete;
        final art = _ready;
        if (launch != null) await launch;
        if (art != null) await art;
        if (mounted && identical(_motion, motion)) _clock.forward();
      });
    } else {
      _clock.forward();
    }
  }

  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent ||
        _busy ||
        ModalRoute.of(context)?.isCurrent == false)
      return false;
    final key = event.logicalKey;
    if (_drag != null) {
      if (key != LogicalKeyboardKey.escape) return false;
      _cancel();
      return true;
    }
    final spot = _inspecting;
    final run = widget.session.run;
    if (spot == null || run == null || run.finished) return false;
    if (key == LogicalKeyboardKey.arrowDown && spot.inRoom) {
      _playDown(run, spot);
    } else if (const [
          LogicalKeyboardKey.escape,
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.space,
        ].contains(key) ||
        key == LogicalKeyboardKey.arrowDown) {
      _putBack();
    } else {
      final i = const [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
      ].indexOf(key);
      if (i < 0) return false;
      final move = spot.dropOn(Spot.values[i], run);
      if (move != null && run.blocked(move) == null) {
        _commit(run, move, source: spot, release: _layout.inspection(spot));
      }
    }
    return true;
  }

  Offset _point(PointerEvent e) =>
      (_surface.currentContext!.findRenderObject()! as RenderBox).globalToLocal(
        e.position,
      );

  void _down(PointerDownEvent e, Spot spot, DungeonRun run) {
    if (_busy ||
        _drag != null ||
        e.buttons != 1 ||
        run.finished ||
        !identical(run, widget.session.run) ||
        (_inspecting != null && _inspecting != spot))
      return;
    final p = _point(e);
    _cursor.value = p;
    setState(() {
      _clock.stop();
      _motion = null;
      _clearNotice();
      _drag = _Drag(e.pointer, run, spot, p);
    });
  }

  bool _swipeDown(Offset delta) {
    final threshold = (_layout.inspection(_inspecting!).width * .21).clamp(
      34.0,
      68.0,
    );
    return delta.dy >= threshold && delta.dy > delta.dx.abs() * 1.18;
  }

  void _move(PointerEvent e) {
    final drag = _drag;
    if (drag == null || drag.pointer != e.pointer) return;
    if (_busy || !identical(drag.from, widget.session.run)) {
      _cancel();
      return;
    }
    final p = _point(e);
    drag.point = p;
    if (!drag.lifted && drag.delta.distance < 7) return;
    final over = _inspecting == null
        ? _layout.at(p)
        : _swipeDown(drag.delta) && drag.source.inRoom
        ? Spot.bottom
        : null;
    _cursor.value = p;
    if (!drag.lifted || over != drag.over) {
      setState(() {
        drag.lifted = true;
        drag.over = over;
      });
    }
  }

  CardPose _inspectionPose(Spot spot, Offset offset) =>
      _layout.inspection(spot).shifted(offset * .42);

  void _up(PointerUpEvent e) {
    final drag = _drag;
    if (drag == null || drag.pointer != e.pointer) return;
    _move(e);
    if (_drag != drag) return;
    setState(() => _drag = null);
    final spot = drag.source;
    final run = drag.from;
    if (_inspecting != null) {
      final pose = _inspectionPose(spot, drag.delta);
      if (drag.over == Spot.bottom) {
        _playDown(run, spot, pose);
      } else if (!drag.lifted || drag.delta.distance >= 28) {
        _putBack(pose);
      }
      return;
    }
    if (!drag.lifted) {
      _inspect(run, spot);
      return;
    }
    final dest = drag.over;
    final move = dest == null ? null : spot.dropOn(dest, run);
    final held = _layout.held(spot, drag.start, drag.point);
    if (move != null && run.blocked(move) == null) {
      _commit(run, move, source: spot, release: held);
      return;
    }
    _animate(
      TableMotion.single(_layout, spot, held, _layout.poses[spot]!),
      run,
    );
    final blocked = move == null ? null : run.blocked(move);
    if (blocked != null) _say(reason(blocked, run));
  }

  void _inspect(DungeonRun run, Spot source) {
    if (_busy ||
        _drag != null ||
        _inspecting != null ||
        !identical(run, widget.session.run) ||
        source.card(run) == null)
      return;
    setState(() {
      _clearNotice();
      _inspecting = source;
      _animate(
        TableMotion.single(
          _layout,
          source,
          _layout.poses[source]!,
          _layout.inspection(source),
          inspect: true,
        ),
        run,
      );
    });
  }

  void _putBack([CardPose? from]) {
    final spot = _inspecting;
    if (spot == null || _drag != null) return;
    setState(() {
      _inspecting = null;
      _animate(
        TableMotion.single(
          _layout,
          spot,
          from ?? _layout.inspection(spot),
          _layout.poses[spot]!,
          inspect: true,
        ),
        _layout.run,
      );
    });
  }

  void _playDown(DungeonRun run, Spot spot, [CardPose? from]) {
    final move = spot.dropOn(Spot.bottom, run);
    if (move != null)
      _commit(
        run,
        move,
        source: spot,
        release: from ?? _layout.inspection(spot),
      );
  }

  void _commit(DungeonRun run, Move move, {Spot? source, CardPose? release}) {
    if (_busy || _drag != null || !widget.session.play(run, move)) return;
    final next = widget.session.run!;
    final inspected = _inspecting != null;
    final old = _layout;
    setState(() {
      _observed = next;
      _inspecting = null;
      _focused = null;
      _motion = null;
      if (!next.finished) {
        _layout = BoardLayout(old.size, next, _placement, old.safe);
        _animate(
          TableMotion.play(
            old,
            _layout,
            move,
            source: source,
            release: release,
            inspected: inspected,
          ),
          run,
        );
      }
    });
    if (next.finished) return;
    _say(widget.practiceHint?.call(next) ?? moveReport(run, move, next));
    if (next.number != run.number || move.kind == MoveKind.flee)
      warmRoom(context, next);
  }

  String _feedback(DungeonRun run) {
    final drag = _drag;
    if (drag != null && drag.lifted) {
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
    if (run.isFinalRoom) return 'Resolve both cards to finish.';
    return '';
  }

  Widget _status(DungeonRun run) {
    if (widget.session.saveFailed && _drag == null) {
      return Center(
        child: TextButton(
          onPressed: widget.session.retrySave,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            'Couldn’t save. Tap to retry.',
            style: tableInk.copyWith(color: danger),
          ),
        ),
      );
    }
    final text = _feedback(run);
    if (text.isEmpty) return const SizedBox.shrink();
    final over = _drag?.over;
    final move = over == null ? null : _drag?.source.dropOn(over, run);
    final warning =
        move != null &&
        (run.blocked(move) != null || run.hp + run.hpChange(move) <= 0);
    final dragging = _drag?.lifted == true;
    return IgnorePointer(
      child: Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: dragging
              ? const BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xf0110703),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                )
              : const BoxDecoration(),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: math.max(320, _layout.status.width),
              child: Text(
                text,
                key: const ValueKey('move-feedback'),
                textAlign: TextAlign.center,
                style: tableInk.copyWith(
                  fontSize: dragging ? 19 : 17,
                  color: warning
                      ? danger
                      : dragging
                      ? amber
                      : ivory,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<CustomSemanticsAction, VoidCallback> _actions(
    Spot spot,
    DungeonRun run,
  ) => {
    for (final move in spot.choices(run))
      if (run.blocked(move) == null)
        CustomSemanticsAction(label: preview(run, move)): () {
          if (!identical(_observed, run)) return;
          _commit(
            run,
            move,
            source: spot,
            release: _inspecting == spot
                ? _layout.inspection(spot)
                : _layout.poses[spot],
          );
        },
  };

  Widget _touch(Spot spot, DungeonRun run, Key key, Widget child) => Listener(
    key: key,
    behavior: HitTestBehavior.opaque,
    onPointerDown: (e) => _down(e, spot, run),
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: (e) {
      if (e.pointer == _drag?.pointer) _cancel();
    },
    child: child,
  );

  Widget _tile(Spot spot, CardPose pose, DungeonRun run) {
    final card = spot.card(run)!;
    final drag = _drag;
    final possible = drag?.source.dropOn(spot, run);
    final allowed = possible != null && run.blocked(possible) == null;
    final hovered = drag?.over == spot && drag!.source != spot;
    final source = drag?.source == spot;
    final active = drag?.lifted == true;
    final hidden =
        (source && active) ||
        spot == _inspecting ||
        _motion?.hidden.contains(spot) == true;
    final label =
        '${spot == Spot.weapon ? "Equipped " : ""}${card.name}, ${card.kind.name}, power ${card.power}${spot == Spot.weapon ? ", ${weaponLimit(run)}" : ""}';
    final mark = hovered
        ? (allowed ? ivory : danger)
        : _focused == spot || (active && allowed)
        ? amber
        : null;

    return Positioned.fromRect(
      rect: pose.rect,
      key: ValueKey(spot),
      child: Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        hint: spot.hint(run),
        onTap: () => _inspect(run, spot),
        customSemanticsActions: _actions(spot, run),
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.grab,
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
          child: Opacity(
            opacity: hidden
                ? 0
                : active && !allowed && !hovered
                ? .73
                : 1,
            child: CardStock(
              pose: pose,
              mark: mark,
              child: _touch(
                spot,
                run,
                ValueKey('spot-${spot.name}'),
                CardFace(card, key: ValueKey(card)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _held(_Drag drag) => Positioned.fill(
    child: IgnorePointer(
      child: ValueListenableBuilder<Offset>(
        valueListenable: _cursor,
        child: CardFace(drag.source.card(drag.from)!),
        builder: (_, p, child) {
          final pose = _layout.held(drag.source, drag.start, p);
          return Stack(
            children: [
              Positioned.fromRect(
                rect: pose.rect,
                child: CardStock(pose: pose, child: child!),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _detail(DungeonRun run, Spot spot) {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => _putBack(),
            excludeFromSemantics: true,
            behavior: HitTestBehavior.opaque,
          ),
          ValueListenableBuilder<Offset>(
            valueListenable: _cursor,
            child: Semantics(
              onDismiss: _putBack,
              customSemanticsActions: _actions(spot, run),
              child: CardDetailsBack(run: run, spot: spot),
            ),
            builder: (_, p, child) {
              final pose = _inspectionPose(
                spot,
                _drag == null ? Offset.zero : p - _drag!.start,
              );
              return Stack(
                children: [
                  Positioned.fromRect(
                    rect: pose.rect,
                    child: CardStock(
                      pose: pose,
                      child: _touch(
                        spot,
                        run,
                        const ValueKey('inspected-card'),
                        child!,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _table(DungeonRun run, Size size, EdgeInsets safe) {
    if (_opening) {
      _opening = false;
      _layout = BoardLayout(size, run, _placement, safe);
      if (widget.session.moves.isEmpty) {
        _animate(TableMotion.opening(_layout), run, opening: true);
      }
    } else if (_layout.size != size || _layout.safe != safe) {
      _resetInput();
      _layout = BoardLayout(size, run, _placement, safe);
    }
    if (_reduced && _motion != null) {
      _clock.stop();
      _motion = null;
    }
    final layout = _layout;
    final drag = _drag;
    final inspecting = _inspecting;
    final motion = _motion;
    final bottomActive =
        drag != null && drag.lifted && drag.source.inRoom && inspecting == null;
    final onBottom = bottomActive && drag.over == Spot.bottom;
    final showHelp =
        motion?.dealing != true &&
        (inspecting == null || drag?.over == Spot.bottom);
    return Stack(
      key: _surface,
      fit: StackFit.expand,
      children: [
        const TableSurface(),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: layout.header.bottom + 8,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xb30d0502),
                  Color(0x68120400),
                  Color(0x00000000),
                ],
                stops: [0, .7, 1],
              ),
            ),
          ),
        ),
        ExcludeSemantics(
          excluding: inspecting != null,
          child: IgnorePointer(
            ignoring: inspecting != null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                IgnorePointer(
                  ignoring: drag != null,
                  child: FocusTraversalGroup(
                    // Keep keyboard access in the same order as before:
                    // Flee, menu, then the cards.
                    policy: WidgetOrderTraversalPolicy(),
                    child: Stack(
                      children: [
                        Positioned.fromRect(
                          rect: layout.flee,
                          child: FleeButton(
                            run: run,
                            onFlee: () => _commit(run, const Move.flee()),
                            onBlocked: _say,
                          ),
                        ),
                        Positioned.fromRect(
                          rect: layout.header,
                          child: BoardHeader(
                            run: run,
                            healthWidth: layout.healthWidth,
                            practice: widget.practiceHint != null,
                            onMenu: widget.onMenu,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: layout.bottom,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      key: const ValueKey('spot-bottom'),
                      decoration: BoxDecoration(
                        gradient: bottomActive
                            ? LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  const Color(0x00ffb042),
                                  Color(onBottom ? 0x87ffae38 : 0x34ffa62c),
                                ],
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                if (motion == null)
                  DrawPile(layout: layout, count: run.draw.length),
                if (motion?.dealing != true &&
                    motion?.hidden.contains(Spot.weapon) != true &&
                    !bottomActive)
                  Positioned.fromRect(
                    rect: run.weapon == null ? layout.invitation : layout.limit,
                    child: HandLabel(run: run),
                  ),
                for (final entry in layout.poses.entries)
                  _tile(entry.key, entry.value, run),
              ],
            ),
          ),
        ),
        if (inspecting != null)
          const IgnorePointer(child: ColoredBox(color: Color(0x680a0502))),
        if (motion != null)
          TableFlights(
            layout: layout,
            motion: motion,
            source: _prior!,
            clock: _clock,
          ),
        if (inspecting != null && motion == null) _detail(run, inspecting),
        if (inspecting == null && drag != null && drag.lifted) _held(drag),
        if (showHelp)
          Positioned.fromRect(
            rect: inspecting == null ? layout.status : layout.header,
            child: _status(run),
          ),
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
        _resetInput();
        _clearNotice();
        _placement = Placement(math.Random().nextInt(1 << 30));
        _opening = true;
        if (!run.finished) _ready = warmRoom(context, run);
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
      final safe = MediaQuery.paddingOf(context);
      return ExcludeFocus(
        excluding: widget.suspended || _inspecting != null,
        child: AbsorbPointer(
          absorbing: widget.suspended,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = Size(
                math.max(272 + safe.horizontal, box.maxWidth),
                math.max(236 + safe.vertical, box.maxHeight),
              );
              final table = SizedBox.fromSize(
                size: size,
                child: _table(run, size, safe),
              );
              return size == box.biggest ? table : FittedBox(child: table);
            },
          ),
        ),
      );
    },
  );
}
