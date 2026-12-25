import 'game.dart';
import 'model.dart';
import 'standings.dart';

/// Names used in [games], most frequent first.
///
/// [games] must be oldest first: ties go to the name used most recently, and
/// its latest spelling is returned. Case and extra spaces are ignored.
List<String> frequentNames(Iterable<Game> games, {int? limit}) {
  if (limit != null && limit < 0) throw ArgumentError.value(limit, 'limit');
  final seen = <String, ({String name, int count, int last})>{};
  var index = 0;
  for (final game in games) {
    for (final player in game.players) {
      final key = foldName(player.name);
      seen[key] = (
        name: player.name,
        count: (seen[key]?.count ?? 0) + 1,
        last: index,
      );
    }
    index++;
  }
  final sorted = seen.values.toList()
    ..sort((a, b) {
      if (a.count != b.count) return b.count - a.count;
      if (a.last != b.last) return b.last - a.last;
      return a.name.compareTo(b.name);
    });
  return [for (final e in sorted.take(limit ?? sorted.length)) e.name];
}

/// Results of one name across several games.
class PlayerStats {
  /// Creates a summary.
  const PlayerStats({
    required this.name,
    required this.games,
    required this.wins,
    required this.totalScore,
  });

  /// The latest spelling of the name.
  final String name;

  /// Completed games played.
  final int games;

  /// Games finished in first place, shared wins included.
  final int wins;

  /// Sum of the final totals.
  final int totalScore;

  /// Average final total per game.
  double get averageScore => totalScore / games;

  /// Share of games won, from 0 to 1.
  double get winRate => wins / games;
}

/// Statistics per name over [games], most wins first.
///
/// A game counts once it has a finished round and no open one; with a target
/// score it must also have reached the target. Players who left count the game
/// but cannot win it.
List<PlayerStats> playerStats(Iterable<Game> games) {
  final byName = <String, PlayerStats>{};
  for (final game in games) {
    if (game.finishedRounds == 0 || game.openRound != null) continue;
    if (game.targetScore != null && !game.isOver) continue;
    final winners = {
      for (final s in game.standings())
        if (s.rank == 1) s.player.id,
    };
    for (final player in game.players) {
      final key = foldName(player.name);
      final old = byName[key];
      byName[key] = PlayerStats(
        name: player.name,
        games: (old?.games ?? 0) + 1,
        wins: (old?.wins ?? 0) + (winners.contains(player.id) ? 1 : 0),
        totalScore: (old?.totalScore ?? 0) + game.total(player.id),
      );
    }
  }
  return byName.values.toList()
    ..sort((a, b) {
      if (a.wins != b.wins) return b.wins - a.wins;
      if (a.games != b.games) return a.games - b.games;
      return a.name.compareTo(b.name);
    });
}
