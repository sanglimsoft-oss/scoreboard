import 'game.dart';
import 'model.dart';

/// How ranks continue after a tie.
enum TieStyle {
  /// 1, 1, 3: tied places are skipped.
  competition,

  /// 1, 1, 2: the next rank follows directly.
  dense,
}

/// One line of the ranking.
class Standing {
  /// Creates a ranking line.
  const Standing({
    required this.player,
    required this.total,
    required this.rank,
    required this.behindLeader,
  });

  /// The ranked player.
  final Player player;

  /// Sum of the player's scores.
  final int total;

  /// Rank starting at 1; tied players share it.
  final int rank;

  /// Points between this player and the leader, never negative.
  final int behindLeader;
}

/// Totals, ranking and end of game.
extension Standings on Game {
  /// Sum of a player's scores; [finishedOnly] leaves out the open round.
  int total(String id, {bool finishedOnly = false}) {
    player(id);
    final count = finishedOnly ? finishedRounds : rounds.length;
    var sum = 0;
    for (var i = 0; i < count; i++) {
      sum += rounds[i].scores[id] ?? 0;
    }
    return sum;
  }

  /// The running total of a player after each round.
  List<int> runningTotals(String id) {
    player(id);
    var sum = 0;
    return [for (final round in rounds) sum += round.scores[id] ?? 0];
  }

  /// Players ordered from first to last; ties keep their seating order.
  List<Standing> standings({
    TieStyle ties = TieStyle.competition,
    bool includeLeft = false,
    bool finishedOnly = false,
  }) {
    final entries = [
      for (var i = 0; i < players.length; i++)
        if (includeLeft || players[i].isActive)
          (
            seat: i,
            player: players[i],
            total: total(players[i].id, finishedOnly: finishedOnly),
          ),
    ];
    final sign = rule == ScoringRule.highWins ? -1 : 1;
    entries.sort((a, b) {
      final byTotal = sign * a.total.compareTo(b.total);
      return byTotal != 0 ? byTotal : a.seat.compareTo(b.seat);
    });
    final result = <Standing>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final int rank;
      if (i == 0) {
        rank = 1;
      } else if (entry.total == result.last.total) {
        rank = result.last.rank;
      } else {
        rank = ties == TieStyle.dense ? result.last.rank + 1 : i + 1;
      }
      result.add(Standing(
        player: entry.player,
        total: entry.total,
        rank: rank,
        behindLeader: (entry.total - entries.first.total).abs(),
      ));
    }
    return result;
  }

  /// Active players whose finished rounds have reached the target.
  List<Player> get reachedTarget {
    final target = targetScore;
    if (target == null) return const [];
    return [
      for (final p in players)
        if (p.isActive && total(p.id, finishedOnly: true) >= target) p,
    ];
  }

  /// Whether a finished round has taken someone to the target.
  bool get isOver => reachedTarget.isNotEmpty;

  /// The leaders once the game is over, otherwise empty.
  List<Player> get winners => isOver
      ? [
          for (final s in standings(finishedOnly: true))
            if (s.rank == 1) s.player,
        ]
      : const [];
}
