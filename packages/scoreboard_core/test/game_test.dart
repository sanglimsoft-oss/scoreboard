import 'dart:convert';

import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

void main() {
  Game two() => Game.withPlayers(['Ann', 'Bob']);

  test('quick scoring, editing and blank cells', () {
    var game = two().addPoints('p1', 5).addPoints('p1', 10).addPoints('p2', -3);
    expect(game.openRound!.scores, {'p1': 15, 'p2': -3});
    game = game.finishRound().setScore(0, 'p2', null);
    expect(game.rounds[0].scores, {'p1': 15});
    expect(game.total('p2'), 0);
  });

  test('round state and bad arguments', () {
    expect(() => two().finishRound(), throwsStateError);
    expect(() => two().startRound().startRound(), throwsStateError);
    expect(() => two().setScore(0, 'p1', 1), throwsRangeError);
    expect(() => two().addPoints('zz', 1), throwsArgumentError);
    expect(() => Game.withPlayers(['A', ' a ']), throwsArgumentError);
    expect(() => Game.withPlayers(['A'], targetScore: 0), throwsArgumentError);
  });

  test('late join, leave and return', () {
    var game = two().addPoints('p1', 1).finishRound().addPlayer('Cy');
    expect(game.player('p3').joinedRound, 1);
    expect(() => game.startRound().setScore(0, 'p3', 1), throwsArgumentError);
    game = game.removePlayer('p2');
    expect(game.player('p2').leftRound, 1);
    expect(() => game.addPoints('p2', 1), throwsArgumentError);
    expect(game.returnPlayer('p2').addPoints('p2', 2).total('p2'), 2);
  });

  test('a player who never played is dropped', () {
    final game = two().addPlayer('Cy').removePlayer('p3');
    expect(game.players.map((p) => p.id), ['p1', 'p2']);
  });

  test('a score in the open round survives leaving', () {
    final game = two().addPoints('p2', 4).removePlayer('p2').finishRound();
    expect(game.total('p2'), 4);
    expect(game.player('p2').leftRound, 1);
  });

  test('deleting a round shifts join and leave points', () {
    var game = two().addPoints('p1', 1).addPoints('p2', 2).finishRound();
    game = game.addPlayer('Cy').addPoints('p3', 3).finishRound();
    game = game.removePlayer('p2').deleteRound(0);
    expect(game.player('p3').joinedRound, 0);
    expect(game.player('p2').leftRound, 1);
    expect(game.total('p1'), 0);
    expect(game.total('p3'), 3);
  });

  test('rematch keeps active players only', () {
    final game = two().addPoints('p1', 1).finishRound().removePlayer('p2');
    final again = game.rematch();
    expect(again.players.map((p) => p.name), ['Ann']);
    expect(again.rounds, isEmpty);
  });

  test('JSON round trip ignores unknown fields', () {
    var game = Game.withPlayers(['Ann', 'Bob'],
        rule: ScoringRule.lowWins, targetScore: 50);
    game = game.addPoints('p1', 7).finishRound().removePlayer('p2');
    final json = jsonDecode(jsonEncode(game.toJson())) as Map<String, Object?>;
    json['extra'] = true;
    expect(Game.fromJson(json).toJson(), game.toJson());
  });

  test('broken JSON throws FormatException', () {
    final good = two().addPoints('p1', 1).toJson();
    for (final bad in <Object?>[
      null,
      {...good, 'version': 2},
      {...good, 'rule': 'x'},
      {...good, 'targetScore': '5'},
      {...good, 'players': <Object?>[]},
      {
        ...good,
        'players': [
          {'id': '', 'name': 'a', 'joinedRound': 0},
        ],
      },
      {
        ...good,
        'rounds': [
          {
            'scores': {'p1': 1.5},
            'finished': true,
          },
        ],
      },
    ]) {
      expect(() => Game.fromJson(bad), throwsFormatException, reason: '$bad');
    }
  });

  test('history undoes within its limit', () {
    var history = History(0, limit: 2).push(1).push(2).push(3);
    history = history.undo().undo();
    expect(history.present, 1);
    expect(history.canUndo, isFalse);
    expect(history.undo().present, 1);
    expect(() => History(0, limit: 0), throwsArgumentError);
  });
}
