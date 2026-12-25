import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

Game game(Map<String, int> scores, {int? target}) {
  var result = Game.withPlayers(scores.keys, targetScore: target);
  var i = 0;
  for (final score in scores.values) {
    result = result.addPoints('p${++i}', score);
  }
  return result.finishRound();
}

void main() {
  test('names by use, then recency', () {
    final games = [
      game({'Ann': 1, 'Bob': 2}),
      game({'ann': 1, 'Cy': 2}),
    ];
    expect(frequentNames(games), ['ann', 'Cy', 'Bob']);
    expect(frequentNames(games, limit: 1), ['ann']);
    expect(() => frequentNames(games, limit: -1), throwsArgumentError);
  });

  test('wins and averages, unfinished games skipped', () {
    final stats = playerStats([
      game({'Ann': 10, 'Bob': 4}),
      game({'Ann': 2, 'Bob': 2}),
      game({'Ann': 50, 'Bob': 0}, target: 100),
      Game.withPlayers(['Ann']).addPoints('p1', 99),
    ]);
    expect(stats.map((s) => s.name), ['Ann', 'Bob']);
    expect(stats[0].games, 2);
    expect(stats[0].wins, 2);
    expect(stats[0].averageScore, 6);
    expect(stats[1].wins, 1);
    expect(stats[1].winRate, 0.5);
  });
}
