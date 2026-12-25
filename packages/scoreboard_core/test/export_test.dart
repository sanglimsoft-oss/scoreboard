import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

void main() {
  test('share text', () {
    final game = Game.withPlayers(['Ann', 'Bob'])
        .addPoints('p1', 2)
        .addPoints('p2', 8)
        .finishRound()
        .removePlayer('p1');
    expect(game.toShareText(), '1. Bob: 8\n2. Ann (left): 2\nRounds: 1');
  });

  test('CSV escapes names and keeps blanks', () {
    final game = Game.withPlayers(['A,"B"', '=SUM(1)'])
        .addPoints('p1', -2)
        .finishRound();
    expect(
      game.toCsv(),
      'Round,"A,""B""",\'=SUM(1)\r\n1,-2,\r\nTotal,-2,0\r\n',
    );
  });
}
