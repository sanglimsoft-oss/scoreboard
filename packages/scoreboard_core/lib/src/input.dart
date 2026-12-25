import 'model.dart';

/// Step sizes for one-tap scoring.
const List<int> quickSteps = [1, 5, 10];

const int _maxDigits = 9;

/// Reads typed score input such as `12`, `-5` or `10+5-3`.
///
/// Blank input gives null, which stands for an empty cell. Anything else that
/// is not a sum of whole numbers, or is too large, throws [FormatException].
int? parseScore(String input) {
  final text = input.replaceAll(RegExp(r'\s'), '').replaceAll('\u2212', '-');
  if (text.isEmpty) return null;
  if (!RegExp('^[+-]?[0-9]{1,$_maxDigits}([+-][0-9]{1,$_maxDigits})*\$')
      .hasMatch(text)) {
    throw FormatException('not a score', input);
  }
  var sum = 0;
  for (final term in RegExp(r'[+-]?[0-9]+').allMatches(text)) {
    sum += int.parse(term[0]!);
    if (sum.abs() > maxScore) throw FormatException('score too large', input);
  }
  return sum;
}

/// The state of an on-screen number pad.
class ScorePad {
  /// An empty pad.
  const ScorePad() : this._('', false);

  const ScorePad._(this._digits, this.isNegative);

  final String _digits;

  /// Whether the minus sign is on.
  final bool isNegative;

  /// The entered score, or null while no digit is typed.
  int? get value =>
      _digits.isEmpty ? null : int.parse(_digits) * (isNegative ? -1 : 1);

  /// What the pad shows.
  String get display => '${isNegative ? '-' : ''}$_digits';

  /// Types one digit; extra digits beyond nine are ignored.
  ScorePad digit(int digit) {
    RangeError.checkValueInInterval(digit, 0, 9, 'digit');
    if (_digits.length >= _maxDigits) return this;
    final next = _digits == '0' ? '$digit' : '$_digits$digit';
    return ScorePad._(next, isNegative);
  }

  /// Switches between plus and minus.
  ScorePad toggleSign() => ScorePad._(_digits, !isNegative);

  /// Deletes the last digit, or the minus sign once no digit is left.
  ScorePad backspace() => _digits.isEmpty
      ? const ScorePad()
      : ScorePad._(_digits.substring(0, _digits.length - 1), isNegative);
}
