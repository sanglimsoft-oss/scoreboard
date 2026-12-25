import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/theme.dart';
import '../../core/tr.dart';
import '../../data/games_controller.dart';
import '../board/board_page.dart';

/// Longest player name that can be typed.
const maxNameLength = 24;

class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({super.key});

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  final _title = TextEditingController();
  final _name = TextEditingController();
  final _target = TextEditingController();
  final _nameFocus = FocusNode();
  final _players = <String>[];
  var _rule = ScoringRule.highWins;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _name.dispose();
    _target.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  bool _taken(String name) =>
      _players.any((p) => foldName(p) == foldName(name));

  bool _add(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return false;
    if (_taken(name)) {
      setState(
        () =>
            _error = context.tr('That name is already added.', '이미 넣은 이름입니다.'),
      );
      return false;
    }
    setState(() {
      _players.add(name);
      _error = null;
    });
    return true;
  }

  void _submitName() {
    if (_add(_name.text)) _name.clear();
    _nameFocus.requestFocus();
  }

  void _start() {
    // A name still in the field counts as a player.
    if (_name.text.trim().isNotEmpty) {
      if (!_add(_name.text)) return;
      _name.clear();
    }
    if (_players.isEmpty) return;
    final target = int.tryParse(_target.text);
    final id = ref
        .read(gamesProvider.notifier)
        .create(
          Game.withPlayers(
            _players,
            rule: _rule,
            targetScore: target == null || target < 1 ? null : target,
          ),
          name: _title.text,
        );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => BoardPage(id: id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final records = ref.watch(gamesProvider).records;
    final suggestions = [
      for (final name in frequentNames(records.map((r) => r.game)))
        if (!_taken(name)) name,
    ].take(16);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('New game', '새 게임'))),
      body: SafeArea(
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _title,
              maxLength: 40,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: context.tr('Game name (optional)', '게임 이름 (선택)'),
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('playerName'),
              controller: _name,
              focusNode: _nameFocus,
              maxLength: maxNameLength,
              onSubmitted: (_) => _submitName(),
              decoration: InputDecoration(
                labelText: context.tr('Player name', '플레이어 이름'),
                errorText: _error,
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: context.tr('Add player', '플레이어 추가'),
                  icon: const Icon(Icons.person_add_alt),
                  onPressed: _submitName,
                ),
              ),
            ),
            if (suggestions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final name in suggestions)
                    ActionChip(label: Text(name), onPressed: () => _add(name)),
                ],
              ),
            ],
            for (var i = 0; i < _players.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 6, backgroundColor: seatColor(i)),
                title: Text(_players[i]),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: context.tr('Move up', '위로'),
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: i == 0
                          ? null
                          : () => setState(() {
                              final name = _players.removeAt(i);
                              _players.insert(i - 1, name);
                            }),
                    ),
                    IconButton(
                      tooltip: context.tr('Remove', '빼기'),
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _players.removeAt(i)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            SegmentedButton<ScoringRule>(
              segments: [
                ButtonSegment(
                  value: ScoringRule.highWins,
                  label: Text(context.tr('High score wins', '높은 점수 승')),
                ),
                ButtonSegment(
                  value: ScoringRule.lowWins,
                  label: Text(context.tr('Low score wins', '낮은 점수 승')),
                ),
              ],
              selected: {_rule},
              onSelectionChanged: (s) => setState(() => _rule = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('target'),
              controller: _target,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: InputDecoration(
                labelText: context.tr('Target score (optional)', '목표 점수 (선택)'),
                helperText: context.tr(
                  'You are told when someone reaches it.',
                  '누군가 도달하면 알려 줍니다.',
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: ValueListenableBuilder(
            valueListenable: _name,
            builder: (context, value, _) => FilledButton(
              onPressed: _players.isEmpty && value.text.trim().isEmpty
                  ? null
                  : _start,
              child: Text(context.tr('Start', '시작')),
            ),
          ),
        ),
      ),
    );
  }
}
