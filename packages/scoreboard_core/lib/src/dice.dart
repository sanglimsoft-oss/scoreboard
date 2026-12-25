import 'dart:math';

/// A dice expression in `NdM+K` notation.
class DiceSpec {
  /// Creates [count] dice with [sides] sides plus [modifier].
  DiceSpec(this.count, this.sides, [this.modifier = 0]) {
    RangeError.checkValueInInterval(count, 1, 100, 'count');
    RangeError.checkValueInInterval(sides, 2, 1000, 'sides');
    RangeError.checkValueInInterval(modifier, -10000, 10000, 'modifier');
  }

  /// Reads text such as `2d6+3`, `d20` or `3D8-1`.
  factory DiceSpec.parse(String input) {
    final match = RegExp(r'^(\d{0,3})[dD](\d{1,4})([+-]\d{1,5})?$')
        .firstMatch(input.replaceAll(RegExp(r'\s'), ''));
    if (match == null) throw FormatException('not a dice expression', input);
    try {
      return DiceSpec(
        match[1]!.isEmpty ? 1 : int.parse(match[1]!),
        int.parse(match[2]!),
        int.parse(match[3] ?? '0'),
      );
    } on RangeError {
      throw FormatException('dice out of range', input);
    }
  }

  /// Number of dice.
  final int count;

  /// Sides per die.
  final int sides;

  /// Added to the sum of the dice.
  final int modifier;

  /// Rolls the dice with [random].
  DiceRoll roll(Random random) => DiceRoll(
        [for (var i = 0; i < count; i++) random.nextInt(sides) + 1],
        modifier,
      );

  @override
  String toString() {
    final extra = modifier == 0
        ? ''
        : modifier > 0
            ? '+$modifier'
            : '$modifier';
    return '${count}d$sides$extra';
  }
}

/// The outcome of one roll.
class DiceRoll {
  /// Keeps the face [values] and the [modifier].
  DiceRoll(List<int> values, this.modifier)
      : values = List.unmodifiable(values);

  /// The face of each die.
  final List<int> values;

  /// The fixed amount added.
  final int modifier;

  /// Sum of the faces and the modifier.
  int get total => values.fold(modifier, (sum, v) => sum + v);
}

/// Picks who goes first; throws [ArgumentError] if nobody is listed.
T pickStarter<T>(List<T> players, Random random) {
  if (players.isEmpty) throw ArgumentError.value(players, 'players', 'empty');
  return players[random.nextInt(players.length)];
}

/// Shuffles [players] into [teamCount] teams whose sizes differ by at most one.
List<List<T>> splitTeams<T>(List<T> players, int teamCount, Random random) {
  if (teamCount < 1 || teamCount > players.length) {
    throw ArgumentError.value(teamCount, 'teamCount');
  }
  final shuffled = List.of(players)..shuffle(random);
  return [
    for (var t = 0; t < teamCount; t++)
      [for (var i = t; i < shuffled.length; i += teamCount) shuffled[i]],
  ];
}
