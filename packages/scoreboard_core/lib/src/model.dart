/// Which end of the score table wins.
enum ScoringRule {
  /// The highest total wins.
  highWins,

  /// The lowest total wins.
  lowWins,
}

/// Largest score or target accepted, in either direction.
const int maxScore = 999999999;

/// Folds a player name for comparisons: trimmed, single spaced, lower case.
String foldName(String name) =>
    name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

/// A participant of one game.
class Player {
  /// Creates a player who takes part from round index [joinedRound].
  Player({
    required this.id,
    required this.name,
    this.joinedRound = 0,
    this.leftRound,
  }) {
    if (id.isEmpty) throw ArgumentError.value(id, 'id');
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (joinedRound < 0) throw ArgumentError.value(joinedRound, 'joinedRound');
    final left = leftRound;
    if (left != null && left < joinedRound) {
      throw ArgumentError.value(left, 'leftRound');
    }
  }

  /// Reads a player written by [toJson]; throws [FormatException] if broken.
  factory Player.fromJson(Object? json) {
    if (json
        case {
          'id': final String id,
          'name': final String name,
          'joinedRound': final int joined,
        }) {
      final left = json['leftRound'];
      if (left is int?) {
        try {
          return Player(
            id: id,
            name: name,
            joinedRound: joined,
            leftRound: left,
          );
        } on ArgumentError catch (e) {
          throw FormatException('invalid player: ${e.name}');
        }
      }
    }
    throw const FormatException('invalid player');
  }

  /// Identifier that is unique within a game.
  final String id;

  /// Display name.
  final String name;

  /// Index of the first round this player takes part in.
  final int joinedRound;

  /// Index of the first round after this player left, or null while playing.
  final int? leftRound;

  /// Whether the player is still in the game.
  bool get isActive => leftRound == null;

  /// Whether the player takes part in the round at [index].
  bool playsIn(int index) =>
      index >= joinedRound && (leftRound == null || index < leftRound!);

  /// Returns a changed copy; [clearLeftRound] puts the player back in.
  Player copyWith({
    String? name,
    int? joinedRound,
    int? leftRound,
    bool clearLeftRound = false,
  }) =>
      Player(
        id: id,
        name: name ?? this.name,
        joinedRound: joinedRound ?? this.joinedRound,
        leftRound: clearLeftRound ? null : leftRound ?? this.leftRound,
      );

  /// JSON form of the player.
  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'joinedRound': joinedRound,
        if (leftRound != null) 'leftRound': leftRound,
      };
}

/// The scores of one round; a player without an entry has a blank cell.
class Round {
  /// Creates a round from scores keyed by player id.
  Round({Map<String, int> scores = const {}, this.isFinished = false})
      : scores = Map.unmodifiable(scores) {
    for (final score in this.scores.values) {
      if (score.abs() > maxScore) throw ArgumentError.value(score, 'scores');
    }
  }

  /// Reads a round written by [toJson]; throws [FormatException] if broken.
  factory Round.fromJson(Object? json) {
    if (json
        case {
          'scores': final Map<String, Object?> raw,
          'finished': final bool finished,
        }) {
      final scores = <String, int>{};
      for (final MapEntry(:key, :value) in raw.entries) {
        if (value is! int || value.abs() > maxScore) {
          throw const FormatException('invalid score');
        }
        scores[key] = value;
      }
      return Round(scores: scores, isFinished: finished);
    }
    throw const FormatException('invalid round');
  }

  /// Score per player id.
  final Map<String, int> scores;

  /// Whether the round is over and counts towards the end of the game.
  final bool isFinished;

  /// Returns a changed copy.
  Round copyWith({Map<String, int>? scores, bool? isFinished}) => Round(
        scores: scores ?? this.scores,
        isFinished: isFinished ?? this.isFinished,
      );

  /// JSON form of the round.
  Map<String, Object?> toJson() => {
        'scores': scores,
        'finished': isFinished,
      };
}
