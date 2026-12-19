import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'deck.dart';
import 'run.dart';

/// A checkpoint stores the deal and the decisions that led here. Replaying
/// them through the rules also validates health, carry, equipment and scoring.
class RunCheckpoint {
  RunCheckpoint(Iterable<DungeonCard> deal)
    : order = List.unmodifiable(deal),
      _position = DungeonRun.start(deal);

  final List<DungeonCard> order;
  final List<Move> _moves = [];
  DungeonRun _position;
  DungeonRun get position => _position;
  List<Move> get moves => List.unmodifiable(_moves);

  bool apply(DungeonRun from, Move move) {
    if (!identical(from, _position)) return false;
    final next = from.play(move);
    if (identical(next, from)) return false;
    _moves.add(move);
    _position = next;
    return true;
  }

  String encode() => jsonEncode({
    'order': [for (final c in order) c.asset],
    'moves': [
      for (final m in _moves)
        [m.kind.name, m.target?.asset, m.newWeapon?.asset],
    ],
  });

  static RunCheckpoint? decode(String raw) {
    try {
      final json = jsonDecode(raw) as Map;
      final order = (json['order'] as List)
          .map((id) => DungeonCard.byAsset[id]!)
          .toList();
      final checkpoint = RunCheckpoint(order);
      final actions = json['moves'] as List;
      // At most one flee before each full room of three moves.
      if (actions.length > order.length + order.length ~/ 3) return null;
      for (final action in actions) {
        if (action is! List || action.length != 3) return null;
        final target = DungeonCard.byAsset[action[1]];
        final weapon = DungeonCard.byAsset[action[2]];
        final move = switch (MoveKind.values.byName(action[0] as String)) {
          MoveKind.equip => Move.equip(target!),
          MoveKind.heal => Move.heal(target!),
          MoveKind.attack => Move.attack(target!),
          MoveKind.barehanded => Move.barehanded(target!),
          MoveKind.equipAndAttack => Move.combo(weapon!, target!),
          MoveKind.flee => const Move.flee(),
        };
        if (move.target?.asset != action[1] ||
            move.newWeapon?.asset != action[2] ||
            !checkpoint.apply(checkpoint.position, move))
          return null;
      }
      return checkpoint.position.finished ? null : checkpoint;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    } on TypeError {
      return null;
    }
  }
}

class LocalRunStore {
  const LocalRunStore();

  Future<Object?> read() async =>
      (await SharedPreferences.getInstance()).get(DungeonSession.storageKey);

  Future<bool> write(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    return value == null
        ? prefs.remove(DungeonSession.storageKey)
        : prefs.setString(DungeonSession.storageKey, value);
  }
}

enum LoadProblem { damaged, unavailable }

/// One local run. A fresh session can resume a partially cleared room without
/// drawing another card. In-memory sessions are used for practice and tests.
class DungeonSession extends ChangeNotifier {
  DungeonSession({
    this.deal,
    this.persist = true,
    this.store = const LocalRunStore(),
  });

  static const storageKey = 'mostlyFatal.run.v1';
  final List<DungeonCard> Function()? deal;
  final bool persist;
  final LocalRunStore store;
  RunCheckpoint? _current;
  Future<void>? _loaded;
  Future<void> _writes = Future.value();
  int _revision = 0;
  bool _disposed = false;
  LoadProblem? _problem;
  LoadProblem? get loadProblem => _problem;
  bool _saveFailed = false;
  bool get saveFailed => _saveFailed;

  DungeonRun? get run => _current?.position;
  List<Move> get moves => _current?.moves ?? const [];
  bool get canContinue => run != null && !run!.finished;
  Future<void> get saved => _writes;

  Future<void> load() => _loaded ??= _load();

  Future<void> _load() async {
    if (!persist || _current != null) return;
    try {
      final raw = await store.read();
      if (_current != null || _disposed || raw == null) return;
      _current = raw is String ? RunCheckpoint.decode(raw) : null;
      if (_current == null) _problem = LoadProblem.damaged;
    } catch (_) {
      if (_current != null || _disposed) return;
      _problem = LoadProblem.unavailable;
    }
    if (!_disposed) notifyListeners();
  }

  void start() {
    _current = RunCheckpoint(
      deal?.call() ?? ([...DungeonCard.deck]..shuffle()),
    );
    _problem = null;
    _changed();
  }

  bool play(DungeonRun from, Move move) {
    if (_disposed || _current?.apply(from, move) != true) return false;
    _changed();
    return true;
  }

  void _changed() {
    _save();
    notifyListeners();
  }

  void retrySave() => _save();

  // Serialise writes. A slower earlier save must never revive a finished run.
  void _save() {
    if (!persist || _current == null) return;
    final revision = ++_revision;
    final raw = canContinue ? _current!.encode() : null;
    _writes = _writes.then((_) async {
      bool ok;
      try {
        ok = await store.write(raw);
      } catch (_) {
        ok = false;
      }
      final failed = !ok;
      if (!_disposed && revision == _revision && saveFailed != failed) {
        _saveFailed = failed;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
