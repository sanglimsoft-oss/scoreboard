import 'dart:math';

import 'package:flutter/material.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/tr.dart';

/// Dice rolls, a first-player draw and random teams.
class DicePage extends StatefulWidget {
  const DicePage({super.key, this.names = const [], this.random});

  /// Players of the game in hand; more can be typed in.
  final List<String> names;
  final Random? random;

  @override
  State<DicePage> createState() => _DicePageState();
}

class _DicePageState extends State<DicePage> {
  late final _random = widget.random ?? Random();
  late final _names = TextEditingController(text: widget.names.join(', '));
  var _count = 2;
  var _sides = 6;
  DiceRoll? _roll;
  String? _starter;
  List<List<String>>? _teams;
  var _teamCount = 2;

  @override
  void dispose() {
    _names.dispose();
    super.dispose();
  }

  List<String> get _list => [
    for (final name in _names.text.split(','))
      if (name.trim().isNotEmpty) name.trim(),
  ];

  Widget _stepper(
    String label,
    int value,
    int min,
    int max,
    void Function(int) onChanged,
  ) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        tooltip: '$label −',
        icon: const Icon(Icons.remove),
        onPressed: value > min ? () => onChanged(value - 1) : null,
      ),
      Text('$value'),
      IconButton(
        tooltip: '$label +',
        icon: const Icon(Icons.add),
        onPressed: value < max ? () => onChanged(value + 1) : null,
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roll = _roll;
    final names = _list;
    final teams = _teams;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Dice and draw', '주사위·뽑기'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('Dice', '주사위'),
                style: theme.textTheme.titleMedium,
              ),
              _stepper(
                context.tr('Number of dice', '주사위 수'),
                _count,
                1,
                12,
                (v) => setState(() => _count = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final sides in const [4, 6, 8, 10, 12, 20, 100])
                    ChoiceChip(
                      label: Text('d$sides'),
                      selected: sides == _sides,
                      onSelected: (_) => setState(() => _sides = sides),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => setState(
                  () => _roll = DiceSpec(_count, _sides).roll(_random),
                ),
                child: Text(context.tr('Roll', '굴리기')),
              ),
              if (roll != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${roll.total}',
                  key: const Key('diceTotal'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.displayMedium,
                ),
                Text(roll.values.join(' · '), textAlign: TextAlign.center),
              ],
              const Divider(height: 32),
              Text(
                context.tr('Who goes first', '선 정하기'),
                style: theme.textTheme.titleMedium,
              ),
              TextField(
                controller: _names,
                minLines: 1,
                maxLines: 4,
                onChanged: (_) => setState(() {
                  _starter = null;
                  _teams = null;
                }),
                decoration: InputDecoration(
                  labelText: context.tr(
                    'Names, separated by commas',
                    '이름 (쉼표로 구분)',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: names.isEmpty
                    ? null
                    : () => setState(
                        () => _starter = pickStarter(names, _random),
                      ),
                child: Text(context.tr('Draw', '뽑기')),
              ),
              if (_starter != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _starter!,
                    key: const Key('starter'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
              if (names.length > 2) ...[
                const Divider(height: 32),
                _stepper(
                  context.tr('Teams', '팀 수'),
                  min(_teamCount, names.length),
                  2,
                  names.length,
                  (v) => setState(() {
                    _teamCount = v;
                    _teams = null;
                  }),
                ),
                OutlinedButton(
                  onPressed: () => setState(
                    () => _teams = splitTeams(
                      names,
                      min(_teamCount, names.length),
                      _random,
                    ),
                  ),
                  child: Text(context.tr('Make teams', '팀 나누기')),
                ),
                if (teams != null)
                  for (var i = 0; i < teams.length; i++)
                    ListTile(
                      title: Text(context.tr('Team ${i + 1}', '${i + 1}팀')),
                      subtitle: Text(teams[i].join(', ')),
                    ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
