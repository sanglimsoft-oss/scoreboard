import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import 'game_record.dart';
import 'store.dart';

final storeProvider = Provider<GameStore>((ref) => MemoryStore());

final initialDataProvider = Provider<AppData>((ref) => const AppData());

/// Counts failed saves so the app can tell the user.
final saveErrorProvider = NotifierProvider<SaveErrors, int>(SaveErrors.new);

class SaveErrors extends Notifier<int> {
  @override
  int build() => 0;

  void report() => state++;
}

final gamesProvider = NotifierProvider<GamesController, AppData>(
  GamesController.new,
);

/// The record with the given id, or null after it was deleted.
final recordProvider = Provider.family<GameRecord?, String>((ref, id) {
  for (final record in ref.watch(gamesProvider).records) {
    if (record.id == id) return record;
  }
  return null;
});

class GamesController extends Notifier<AppData> {
  final _history = <String, History<Game>>{};
  var _lastId = 0;

  @override
  AppData build() => ref.watch(initialDataProvider);

  void _save(AppData data) {
    state = data;
    ref.read(storeProvider).write(jsonEncode(data.toJson())).catchError((
      Object _,
    ) {
      if (ref.mounted) ref.read(saveErrorProvider.notifier).report();
    });
  }

  GameRecord _find(String id) => state.records.firstWhere((r) => r.id == id);

  void _replace(GameRecord changed) => _save(
    state.copyWith(
      records: [
        for (final r in state.records) r.id == changed.id ? changed : r,
      ],
    ),
  );

  /// Saves a new game and returns its id.
  String create(Game game, {String name = ''}) {
    final now = DateTime.now();
    final stamp = now.microsecondsSinceEpoch;
    _lastId = stamp > _lastId ? stamp : _lastId + 1;
    final record = GameRecord(
      id: 'g$_lastId',
      name: name.trim(),
      createdAt: now,
      game: game,
    );
    _save(state.copyWith(records: [...state.records, record]));
    return record.id;
  }

  /// Starts another game with the same rules and players.
  String rematch(String id) {
    final record = _find(id);
    return create(record.game.rematch(), name: record.name);
  }

  /// Applies [next] to a game, remembering the old value for [undo].
  void update(String id, Game next) {
    final record = _find(id);
    _history[id] = (_history[id] ?? History(record.game)).push(next);
    _replace(record.copyWith(game: next));
  }

  bool canUndo(String id) => _history[id]?.canUndo ?? false;

  void undo(String id) {
    final history = _history[id];
    if (history == null || !history.canUndo) return;
    final previous = history.undo();
    _history[id] = previous;
    _replace(_find(id).copyWith(game: previous.present));
  }

  /// Closes the open round, dropping it if empty, and marks the game ended.
  void end(String id) {
    final record = _find(id);
    var game = record.game;
    final open = game.openRound;
    if (open != null) {
      game = open.scores.isEmpty
          ? game.deleteRound(game.rounds.length - 1)
          : game.finishRound();
    }
    _history.remove(id);
    _replace(record.copyWith(game: game, endedAt: DateTime.now()));
  }

  void resume(String id) => _replace(_find(id).copyWith(resume: true));

  void delete(String id) {
    _history.remove(id);
    _save(
      state.copyWith(
        records: [
          for (final r in state.records)
            if (r.id != id) r,
        ],
      ),
    );
  }

  void setKeepAwake(bool value) => _save(state.copyWith(keepAwake: value));
}
