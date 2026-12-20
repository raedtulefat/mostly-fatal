import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BoardFloor {
  dungeonStone('Dungeon stone', 'assets/table/dungeon_stone.webp'),
  walnut('Walnut table', 'assets/table/walnut.webp');

  const BoardFloor(this.label, this.asset);
  final String label;
  final String asset;
}

/// One device preference for play, practice and their results. The run
/// checkpoint and the card artwork are independent of the floor.
const _preferenceKey = 'boardFloor';
final _selection = ValueNotifier(BoardFloor.dungeonStone);
ValueListenable<BoardFloor> get boardFloor => _selection;

Future<void> loadBoardFloor() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.get(_preferenceKey);
    _selection.value = BoardFloor.values.firstWhere(
      (floor) => floor.name == saved,
      orElse: () => BoardFloor.dungeonStone,
    );
  } catch (_) {
    _selection.value = BoardFloor.dungeonStone;
  }
}

Future<void> selectBoardFloor(BoardFloor floor) async {
  _selection.value = floor;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_preferenceKey, floor.name);
  } catch (_) {
    // With storage disabled the selection still works for this visit.
  }
}
