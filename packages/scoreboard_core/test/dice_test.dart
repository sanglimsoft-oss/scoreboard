import 'dart:math';

import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

void main() {
  test('parses notation', () {
    expect(DiceSpec.parse('2d6+3').toString(), '2d6+3');
    expect(DiceSpec.parse(' D20 ').toString(), '1d20');
    expect(DiceSpec.parse('3d8-1').modifier, -1);
  });

  test('rejects bad notation', () {
    for (final bad in ['', '6', 'd', '0d6', '101d6', '2d1', '2d6+', 'xd6']) {
      expect(() => DiceSpec.parse(bad), throwsFormatException, reason: bad);
    }
  });

  test('rolls stay in range and add the modifier', () {
    final roll = DiceSpec(50, 4, 2).roll(Random(1));
    expect(roll.values, everyElement(inInclusiveRange(1, 4)));
    expect(roll.total, roll.values.reduce((a, b) => a + b) + 2);
  });

  test('starter and teams', () {
    final names = ['a', 'b', 'c', 'd', 'e'];
    expect(names, contains(pickStarter(names, Random(2))));
    final teams = splitTeams(names, 2, Random(3));
    expect(teams.map((t) => t.length), [3, 2]);
    expect(teams.expand((t) => t), unorderedEquals(names));
    expect(names, ['a', 'b', 'c', 'd', 'e']);
    expect(() => pickStarter(<int>[], Random(4)), throwsArgumentError);
    expect(() => splitTeams(names, 6, Random(5)), throwsArgumentError);
    expect(() => splitTeams(names, 0, Random(6)), throwsArgumentError);
  });
}
