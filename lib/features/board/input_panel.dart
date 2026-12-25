import 'package:flutter/material.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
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
  });

  final String title;
  final String value;
  final void Function(int points) onQuick;
  final void Function(int digit) onDigit;
  final VoidCallback onSign;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  Widget _key(
    BuildContext context,
    String label,
    VoidCallback onPressed, {
    bool quick = false,
    IconData? icon,
    String? semantics,
  }) {
    final theme = Theme.of(context);
    final child = FittedBox(
      fit: BoxFit.scaleDown,
      child: icon == null
          ? Text(label, maxLines: 1, semanticsLabel: semantics)
          : Icon(icon, semanticLabel: label),
    );
    final style = ButtonStyle(
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: SlGap.xs),
      ),
      minimumSize: const WidgetStatePropertyAll(Size.zero),
      textStyle: WidgetStatePropertyAll(theme.textTheme.titleMedium),
    );
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: SizedBox(
          height: 44,
          child: quick
              ? OutlinedButton(onPressed: onPressed, style: style, child: child)
              : FilledButton(
                  onPressed: onPressed,
                  style: style.copyWith(
                    backgroundColor: WidgetStatePropertyAll(
                      theme.colorScheme.surfaceContainer,
                    ),
                    foregroundColor: WidgetStatePropertyAll(
                      theme.colorScheme.onSurface,
                    ),
                  ),
                  child: child,
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget digit(int d) => _key(context, '$d', () => onDigit(d));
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
                TextButton(
                  onPressed: onClear,
                  child: Text(context.tr('Clear', '비우기')),
                ),
                const SizedBox(width: SlGap.s),
                Text(
                  value,
                  key: const Key('padValue'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w200,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              for (final step in quickSteps)
                _key(context, '+$step', () => onQuick(step), quick: true),
              _key(context, '−1', () => onQuick(-1), quick: true),
            ],
          ),
          Row(
            children: [
              digit(7),
              digit(8),
              digit(9),
              _key(
                context,
                context.tr('Delete', '지우기'),
                onBackspace,
                icon: Icons.backspace_outlined,
              ),
            ],
          ),
          Row(
            children: [
              digit(4),
              digit(5),
              digit(6),
              _key(
                context,
                '±',
                onSign,
                semantics: context.tr('Plus or minus', '부호 바꾸기'),
              ),
            ],
          ),
          Row(children: [digit(1), digit(2), digit(3), digit(0)]),
        ],
      ),
    );
  }
}
