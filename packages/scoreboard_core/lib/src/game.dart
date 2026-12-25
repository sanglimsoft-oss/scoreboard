import 'model.dart';

/// An immutable game: players, rounds and the rules that decide the winner.
///
/// Only the last round may be unfinished. Every change returns a new game, so
/// earlier values can be kept for undo.
class Game {
  /// Creates a game; throws [ArgumentError] if the parts do not fit together.
  Game({
    this.rule = ScoringRule.highWins,
    this.targetScore,
    List<Player> players = const [],
    List<Round> rounds = const [],
  })  : players = List.unmodifiable(players),
        rounds = List.unmodifiable(rounds) {
    final target = targetScore;
    if (target != null && (target < 1 || target > maxScore)) {
      throw ArgumentError.value(target, 'targetScore');
    }
    final byId = <String, Player>{};
    final names = <String>{};
    for (final player in this.players) {
      if (byId.containsKey(player.id)) {
        throw ArgumentError.value(player.id, 'players', 'duplicate id');
      }
      byId[player.id] = player;
      if (!names.add(foldName(player.name))) {
        throw ArgumentError.value(player.name, 'players', 'duplicate name');
      }
      if (player.joinedRound > this.rounds.length ||
          (player.leftRound ?? 0) > this.rounds.length) {
        throw ArgumentError.value(player.id, 'players', 'round out of range');
      }
    }
    for (var i = 0; i < this.rounds.length; i++) {
      if (!this.rounds[i].isFinished && i != this.rounds.length - 1) {
        throw ArgumentError('only the last round may be unfinished');
      }
      for (final id in this.rounds[i].scores.keys) {
        if (!(byId[id]?.playsIn(i) ?? false)) {
          throw ArgumentError.value(id, 'rounds', 'score without a player');
        }
      }
    }
  }

  /// Creates a game with one player per name, with ids `p1`, `p2`, …
  factory Game.withPlayers(
    Iterable<String> names, {
    ScoringRule rule = ScoringRule.highWins,
    int? targetScore,
  }) {
    var next = 0;
    return Game(
      rule: rule,
      targetScore: targetScore,
      players: [
        for (final name in names) Player(id: 'p${++next}', name: name.trim()),
      ],
    );
  }

  /// Reads a game written by [toJson]; throws [FormatException] if broken.
  factory Game.fromJson(Object? json) {
    if (json
        case {
          'version': 1,
          'rule': final String ruleName,
          'players': final List<Object?> players,
          'rounds': final List<Object?> rounds,
        }) {
      final rule = ScoringRule.values.asNameMap()[ruleName];
      final target = json['targetScore'];
      if (rule != null && target is int?) {
        try {
          return Game(
            rule: rule,
            targetScore: target,
            players: [for (final p in players) Player.fromJson(p)],
            rounds: [for (final r in rounds) Round.fromJson(r)],
          );
        } on ArgumentError catch (e) {
          throw FormatException('inconsistent game: ${e.message}');
        }
      }
    }
    throw const FormatException('not a version 1 game');
  }

  /// Which totals win.
  final ScoringRule rule;

  /// The game ends once a total reaches this value, or never if null.
  final int? targetScore;

  /// Everyone who has played, including players who left.
  final List<Player> players;

  /// Rounds in play order.
  final List<Round> rounds;

  /// Number of finished rounds.
  int get finishedRounds => rounds.isEmpty || rounds.last.isFinished
      ? rounds.length
      : rounds.length - 1;

  /// The unfinished round, or null between rounds.
  Round? get openRound => finishedRounds == rounds.length ? null : rounds.last;

  /// The player with [id]; throws [ArgumentError] if unknown.
  Player player(String id) => players.firstWhere(
        (p) => p.id == id,
        orElse: () => throw ArgumentError.value(id, 'id', 'unknown player'),
      );

  /// Returns a changed copy; [clearTarget] removes the target score.
  Game copyWith({
    ScoringRule? rule,
    int? targetScore,
    bool clearTarget = false,
    List<Player>? players,
    List<Round>? rounds,
  }) =>
      Game(
        rule: rule ?? this.rule,
        targetScore: clearTarget ? null : targetScore ?? this.targetScore,
        players: players ?? this.players,
        rounds: rounds ?? this.rounds,
      );

  /// Adds a player, who joins the open round or else the next one.
  Game addPlayer(String name) {
    var highest = 0;
    for (final p in players) {
      final number = int.tryParse(p.id.substring(1)) ?? 0;
      if (number > highest) highest = number;
    }
    return copyWith(players: [
      ...players,
      Player(
        id: 'p${highest + 1}',
        name: name.trim(),
        joinedRound: finishedRounds,
      ),
    ]);
  }

  /// Takes a player out of the coming rounds; earlier scores stay.
  ///
  /// A player who never scored and finished no round is removed entirely.
  Game removePlayer(String id) {
    final leaving = player(id);
    if (!leaving.isActive) return this;
    final scoredOpen = openRound?.scores.containsKey(id) ?? false;
    final left = scoredOpen ? rounds.length : finishedRounds;
    if (left <= leaving.joinedRound) {
      return copyWith(players: [
        for (final p in players)
          if (p.id != id) p,
      ]);
    }
    return _replace(leaving.copyWith(leftRound: left));
  }

  /// Brings back a player who left; the rounds missed stay blank.
  Game returnPlayer(String id) {
    final back = player(id);
    return back.isActive ? this : _replace(back.copyWith(clearLeftRound: true));
  }

  /// Changes a player's name.
  Game renamePlayer(String id, String name) =>
      _replace(player(id).copyWith(name: name.trim()));

  Game _replace(Player changed) => copyWith(players: [
        for (final p in players) p.id == changed.id ? changed : p,
      ]);

  /// Opens a new round; throws [StateError] if one is already open.
  Game startRound() {
    if (openRound != null) throw StateError('a round is already open');
    return copyWith(rounds: [...rounds, Round()]);
  }

  /// Closes the open round; throws [StateError] if there is none.
  Game finishRound() {
    final open = openRound;
    if (open == null) throw StateError('no open round');
    return copyWith(rounds: [
      ...rounds.take(rounds.length - 1),
      open.copyWith(isFinished: true),
    ]);
  }

  /// Sets or, with null, blanks the score of a player in any round.
  Game setScore(int round, String id, int? score) {
    RangeError.checkValidIndex(round, rounds, 'round');
    if (!player(id).playsIn(round)) {
      throw ArgumentError.value(id, 'id', 'not playing in round $round');
    }
    final scores = Map.of(rounds[round].scores);
    if (score == null) {
      scores.remove(id);
    } else {
      scores[id] = score;
    }
    return copyWith(rounds: [
      for (var i = 0; i < rounds.length; i++)
        i == round ? rounds[i].copyWith(scores: scores) : rounds[i],
    ]);
  }

  /// Adds [points] to a player's cell in the open round, opening one if needed.
  Game addPoints(String id, int points) {
    final game = openRound == null ? startRound() : this;
    final index = game.rounds.length - 1;
    final current = game.rounds[index].scores[id] ?? 0;
    return game.setScore(index, id, current + points);
  }

  /// Removes a round and shifts when players joined and left to match.
  Game deleteRound(int index) {
    RangeError.checkValidIndex(index, rounds, 'index');
    int shift(int at) => index < at ? at - 1 : at;
    return copyWith(
      players: [
        for (final p in players)
          p.copyWith(
            joinedRound: shift(p.joinedRound),
            leftRound: p.leftRound == null ? null : shift(p.leftRound!),
          ),
      ],
      rounds: [
        for (var i = 0; i < rounds.length; i++)
          if (i != index) rounds[i],
      ],
    );
  }

  /// A fresh game with the same rules and the players still in this one.
  Game rematch() => Game(
        rule: rule,
        targetScore: targetScore,
        players: [
          for (final p in players)
            if (p.isActive) Player(id: p.id, name: p.name),
        ],
      );

  /// JSON form of the game.
  Map<String, Object?> toJson() => {
        'version': 1,
        'rule': rule.name,
        if (targetScore != null) 'targetScore': targetScore,
        'players': [for (final p in players) p.toJson()],
        'rounds': [for (final r in rounds) r.toJson()],
      };
}
