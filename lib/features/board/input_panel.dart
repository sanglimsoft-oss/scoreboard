import 'package:flutter/material.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/tr.dart';

/// Quick-add buttons and the number pad for the selected cell.
class InputPanel extends StatelessWidget {
  const InputPanel({
    super.key,
    required this.title,
    required this.value,
    required this.onQuick,
    required this.onDigit,
    required this.onSign,
    required this.onBackspace,
    required this.onClear,
    required this.onNext,
    required this.onEndRound,
  });

  final String title;
  final String value;
  final void Function(int points) onQuick;
  final void Function(int digit) onDigit;
  final VoidCallback onSign;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onNext;

  /// Null while there is no open round.
  final VoidCallback? onEndRound;

  Widget _key(
    String label,
    VoidCallback? onPressed, {
    int flex = 1,
    bool accent = false,
    bool tonal = false,
    String? semantics,
  }) {
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        semanticsLabel: semantics,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 4),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    );
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: SizedBox(
          height: 44,
          child: accent
              ? FilledButton(onPressed: onPressed, style: style, child: child)
              : tonal
              ? FilledButton.tonal(
                  onPressed: onPressed,
                  style: style,
                  child: child,
                )
              : OutlinedButton(
                  onPressed: onPressed,
                  style: style,
                  child: child,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget digit(int d) => _key('$d', () => onDigit(d));
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  value,
                  key: const Key('padValue'),
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
          Row(
            children: [
              for (final step in quickSteps)
                _key('+$step', () => onQuick(step), tonal: true),
              _key('−1', () => onQuick(-1), tonal: true),
            ],
          ),
          Row(
            children: [
              digit(7),
              digit(8),
              digit(9),
              _key('⌫', onBackspace, semantics: context.tr('Delete', '지우기')),
            ],
          ),
          Row(
            children: [
              digit(4),
              digit(5),
              digit(6),
              _key(
                '±',
                onSign,
                semantics: context.tr('Plus or minus', '부호 바꾸기'),
              ),
            ],
          ),
          Row(
            children: [
              digit(1),
              digit(2),
              digit(3),
              _key(context.tr('Clear', '비우기'), onClear),
            ],
          ),
          Row(
            children: [
              digit(0),
              _key(context.tr('End round', '라운드 끝'), onEndRound, flex: 2),
              _key(context.tr('Next', '다음'), onNext, accent: true),
            ],
          ),
        ],
      ),
    );
  }
}
