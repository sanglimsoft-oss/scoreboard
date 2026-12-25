import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/tr.dart';
import '../../data/games_controller.dart';
import '../../data/platform.dart';
import '../dice/dice_page.dart';
import '../home/home_page.dart';
import '../result/result_page.dart';
import 'input_panel.dart';
import 'players_sheet.dart';
import 'score_table.dart';

class BoardPage extends ConsumerStatefulWidget {
  const BoardPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<BoardPage> createState() => _BoardPageState();
}

class _BoardPageState extends ConsumerState<BoardPage> {
  /// Selected round, or null to follow the round being played.
  int? _round;
  String? _player;
  var _pad = const ScorePad();
  late final Future<void> Function(bool) _wakelock;

  GamesController get _games => ref.read(gamesProvider.notifier);
  Game get _game => ref.read(recordProvider(widget.id))!.game;

  @override
  void initState() {
    super.initState();
    _wakelock = ref.read(wakelockProvider);
    if (ref.read(gamesProvider).keepAwake) _wakelock(true);
  }

  @override
  void dispose() {
    _wakelock(false);
    super.dispose();
  }

  static int _current(Game game) =>
      game.openRound == null ? game.rounds.length : game.rounds.length - 1;

  /// The selected cell, moved into range after edits, undo or player changes.
  (int, String) _cursor(Game game) {
    var round = _round ?? _current(game);
    if (round > _current(game)) round = _current(game);
    final playing = [
      for (final p in game.players)
        if (p.playsIn(round)) p.id,
    ];
    if (playing.isEmpty) {
      return (_current(game), game.players.firstWhere((p) => p.isActive).id);
    }
    return (round, playing.contains(_player) ? _player! : playing.first);
  }

  void _select(int round, String player) => setState(() {
    _round = round == _current(_game) ? null : round;
    _player = player;
    _pad = const ScorePad();
  });

  /// Saves [next] and announces the first time the target is reached.
  void _apply(Game next) {
    final wasOver = _game.isOver;
    _games.update(widget.id, next);
    if (!wasOver && next.isOver) _announceTarget(next);
  }

  void _write(int? score) {
    var game = _game;
    final (round, player) = _cursor(game);
    if (round == game.rounds.length) {
      if (score == null) return;
      game = game.startRound();
    }
    // An unchanged cell must not become an undo step.
    if (game.rounds[round].scores[player] != score) {
      _apply(game.setScore(round, player, score));
    }
    // Stay on this cell even once it is no longer the next row.
    _round = round == _current(_game) ? null : round;
    _player = player;
  }

  int? _cellValue() {
    final (round, player) = _cursor(_game);
    return round < _game.rounds.length
        ? _game.rounds[round].scores[player]
        : null;
  }

  void _quick(int points) => setState(() {
    _pad = const ScorePad();
    _write(((_cellValue() ?? 0) + points).clamp(-maxScore, maxScore));
  });

  void _digit(int digit) => setState(() {
    _pad = _pad.digit(digit);
    _write(_pad.value);
  });

  void _sign() => setState(() {
    final current = _cellValue();
    if (_pad.value == null && current != null) {
      _write(-current);
    } else {
      _pad = _pad.toggleSign();
      if (_pad.value != null) _write(_pad.value);
    }
  });

  void _backspace() => setState(() {
    if (_pad.value == null) {
      _pad = const ScorePad();
      _write(null);
    } else {
      _pad = _pad.backspace();
      _write(_pad.value);
    }
  });

  void _clear() => setState(() {
    _pad = const ScorePad();
    _write(null);
  });

  void _next() {
    final game = _game;
    final (round, player) = _cursor(game);
    final playing = [
      for (final p in game.players)
        if (p.playsIn(round)) p.id,
    ];
    final at = playing.indexOf(player);
    if (at + 1 < playing.length) {
      _select(round, playing[at + 1]);
    } else if (game.openRound != null && round == game.rounds.length - 1) {
      _endRound();
    } else {
      final following = round < _current(game) ? round + 1 : round;
      _select(following, playing.first);
    }
  }

  void _endRound() {
    if (_game.openRound == null) return;
    setState(() {
      _round = null;
      _player = null;
      _pad = const ScorePad();
    });
    _apply(_game.finishRound());
  }

  Future<void> _deleteRound(int index) async {
    final ok = await confirm(
      context,
      context.tr('Delete round ${index + 1}?', '${index + 1}라운드를 삭제할까요?'),
      context.tr('Delete', '삭제'),
    );
    if (!ok || !mounted || index >= _game.rounds.length) return;
    setState(() {
      _round = null;
      _pad = const ScorePad();
    });
    _apply(_game.deleteRound(index));
  }

  Future<void> _announceTarget(Game game) async {
    final names = game.reachedTarget.map((p) => p.name).join(', ');
    final target = game.targetScore!;
    final finish = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(context.tr('Target reached', '목표 점수 도달')),
        content: Text(
          context.tr(
            '$names reached $target points.',
            '$names 님이 $target점에 도달했습니다.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(context.tr('Keep playing', '계속하기')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.tr('See result', '결과 보기')),
          ),
        ],
      ),
    );
    if (finish == true && mounted) _finishGame();
  }

  void _finishGame() {
    _games.end(widget.id);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => ResultPage(id: widget.id)),
    );
  }

  Future<void> _menu(String action) async {
    final game = _game;
    switch (action) {
      case 'players':
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => PlayersSheet(id: widget.id),
        );
        // The selected player may have changed, so typing starts over.
        if (mounted) setState(() => _pad = const ScorePad());
      case 'rule':
        _apply(
          game.copyWith(
            rule: game.rule == ScoringRule.highWins
                ? ScoringRule.lowWins
                : ScoringRule.highWins,
          ),
        );
      case 'dice':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DicePage(
              names: [
                for (final p in game.players)
                  if (p.isActive) p.name,
              ],
            ),
          ),
        );
      case 'deleteRound':
        await _deleteRound(game.rounds.length - 1);
      case 'end':
        _finishGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = ref.watch(recordProvider(widget.id));
    if (record == null) return const Scaffold();
    final game = record.game;
    final (round, playerId) = _cursor(game);
    final player = game.player(playerId);
    final score = round < game.rounds.length
        ? game.rounds[round].scores[playerId]
        : null;
    final high = game.rule == ScoringRule.highWins;
    final rule = high
        ? context.tr('High score wins', '높은 점수 승')
        : context.tr('Low score wins', '낮은 점수 승');
    final target = game.targetScore;

    final table = ScoreTable(
      game: game,
      selectedRound: round,
      selectedPlayer: playerId,
      onSelect: _select,
      onDeleteRound: _deleteRound,
    );
    final panel = InputPanel(
      title: context.tr(
        'Round ${round + 1} · ${player.name}',
        '${round + 1}라운드 · ${player.name}',
      ),
      value: score?.toString() ?? (_pad.isNegative ? '-' : '–'),
      onQuick: _quick,
      onDigit: _digit,
      onSign: _sign,
      onBackspace: _backspace,
      onClear: _clear,
    );
    final nextLabel = context.tr('Next', '다음');
    final dock = ActionDock(
      action: ActionDot(
        icon: Icons.arrow_forward,
        tooltip: nextLabel,
        onPressed: _next,
      ),
      title: nextLabel,
      caption: target == null ? rule : '${context.tr('Target', '목표')} $target',
      onTap: _next,
      // The dock is narrow in landscape, so large text shrinks to fit.
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 160),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TextButton(
            onPressed: game.openRound == null ? null : _endRound,
            child: Text(context.tr('End round', '라운드 끝')),
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              recordTitle(record),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              target == null
                  ? rule
                  : '$rule · ${context.tr('Target', '목표')} $target',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.tr('Undo', '되돌리기'),
            icon: const Icon(Icons.undo),
            onPressed: _games.canUndo(widget.id)
                ? () => setState(() {
                    _pad = const ScorePad();
                    _games.undo(widget.id);
                  })
                : null,
          ),
          IconButton(
            tooltip: context.tr('End game', '게임 끝내기'),
            icon: const Icon(Icons.flag_outlined),
            onPressed: _finishGame,
          ),
          PopupMenuButton<String>(
            tooltip: context.tr('More', '더 보기'),
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'players',
                child: Text(context.tr('Players', '플레이어')),
              ),
              PopupMenuItem(
                value: 'rule',
                child: Text(
                  high
                      ? context.tr('Switch to low score wins', '낮은 점수 승으로 바꾸기')
                      : context.tr(
                          'Switch to high score wins',
                          '높은 점수 승으로 바꾸기',
                        ),
                ),
              ),
              PopupMenuItem(
                value: 'dice',
                child: Text(context.tr('Dice and draw', '주사위·뽑기')),
              ),
              PopupMenuItem(
                value: 'deleteRound',
                enabled: game.rounds.isNotEmpty,
                child: Text(context.tr('Delete last round', '마지막 라운드 삭제')),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth > constraints.maxHeight) {
              return Row(
                children: [
                  Expanded(child: table),
                  SizedBox(
                    width: 300,
                    child: SingleChildScrollView(
                      child: Column(children: [panel, dock]),
                    ),
                  ),
                ],
              );
            }
            return Column(
              children: [
                Expanded(child: table),
                const Divider(height: 1),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight * 0.6,
                  ),
                  child: SingleChildScrollView(child: panel),
                ),
                dock,
              ],
            );
          },
        ),
      ),
    );
  }
}
