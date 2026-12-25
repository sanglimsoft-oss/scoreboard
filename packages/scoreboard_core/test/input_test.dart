import 'package:scoreboard_core/scoreboard_core.dart';
import 'package:test/test.dart';

void main() {
  test('parses sums and blanks', () {
    expect(parseScore(' 10 + 5-3 '), 12);
    expect(parseScore('\u22127'), -7);
    expect(parseScore('  '), isNull);
  });

  test('rejects other text', () {
    for (final bad in [
      'a',
      '1.5',
      '5+',
      '--1',
      '1234567890',
      '999999999+1',
    ]) {
      expect(() => parseScore(bad), throwsFormatException, reason: bad);
    }
  });

  test('number pad', () {
    var pad = const ScorePad().toggleSign();
    expect(pad.value, isNull);
    pad = pad.digit(0).digit(4).digit(2);
    expect(pad.value, -42);
    expect(pad.backspace().value, -4);
    expect(pad.backspace().backspace().backspace().display, '');
    expect(() => pad.digit(10), throwsRangeError);
    for (var i = 0; i < 20; i++) {
      pad = pad.digit(1);
    }
    expect(pad.value, -421111111);
  });
}
