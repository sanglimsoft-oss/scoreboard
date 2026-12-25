import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import '../../core/app_info.dart';
import '../../core/tr.dart';
import '../../data/game_record.dart';
import '../../data/games_controller.dart';
import '../board/board_page.dart';
import '../dice/dice_page.dart';
import '../result/result_page.dart';
import '../settings/settings_page.dart';
import '../stats/stats_page.dart';
import '../setup/setup_page.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(gamesProvider).records.reversed.toList();
    final open = records.where((r) => !r.isEnded).toList();
    final past = records.where((r) => r.isEnded).toList()
      ..sort((a, b) => b.endedAt!.compareTo(a.endedAt!));
    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

    final newGame = context.tr('New game', '새 게임');

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(AppInfo.nameEn, AppInfo.nameKo)),
        actions: [
          IconButton(
            tooltip: context.tr('Dice and draw', '주사위·뽑기'),
            icon: const Icon(Icons.casino_outlined),
            onPressed: () => push(
              DicePage(
                names: records.isEmpty
                    ? const []
                    : [
                        for (final p in records.first.game.players)
                          if (p.isActive) p.name,
                      ],
              ),
            ),
          ),
          IconButton(
            tooltip: context.tr('Player stats', '전적'),
            icon: const Icon(Icons.leaderboard_outlined),
            onPressed: () => push(const StatsPage()),
          ),
          IconButton(
            tooltip: context.tr('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => push(const SettingsPage()),
          ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: records.isEmpty
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(SlGap.l),
                  child: Text(
                    context.tr(
                      'No games yet. Add players and keep score round by round.',
                      '아직 게임이 없습니다. 플레이어를 넣고 라운드별로 점수를 적어 보세요.',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : CustomScrollView(
                slivers: [
                  if (open.isNotEmpty) ...[
                    _header(context, context.tr('Continue', '이어 하기')),
                    _grid(context, open),
                  ],
                  if (past.isNotEmpty) ...[
                    _header(context, context.tr('Past games', '지난 게임')),
                    _grid(context, past),
                  ],
                  const SliverPadding(
                    padding: EdgeInsets.only(bottom: SlGap.m),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: ActionDock(
        action: ActionDot(
          icon: Icons.add,
          tooltip: newGame,
          onPressed: () => push(const SetupPage()),
        ),
        title: newGame,
        onTap: () => push(const SetupPage()),
        trailing: open.isEmpty
            ? null
            : IconButton(
                tooltip: context.tr('Continue', '이어 하기'),
                icon: const Icon(Icons.play_arrow),
                onPressed: () => push(BoardPage(id: open.first.id)),
              ),
      ),
    );
  }

  Widget _header(BuildContext context, String text) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(SlGap.m, SlGap.m, SlGap.m, SlGap.s),
    sliver: SliverToBoxAdapter(
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );

  Widget _grid(BuildContext context, List<GameRecord> records) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: SlGap.m),
    sliver: SliverGrid.builder(
      gridDelegate: tileGrid(context, captions: true),
      itemCount: records.length,
      itemBuilder: (context, index) => _GameTile(records[index]),
    ),
  );
}

/// The title shown for a game: its name, or else its players.
String recordTitle(GameRecord record) =>
    record.name.isEmpty ? record.playerNames : record.name;

class _GameTile extends ConsumerWidget {
  const _GameTile(this.record);

  final GameRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = MaterialLocalizations.of(context)
        .formatShortMonthDay(record.endedAt ?? record.createdAt);
    final rounds = record.game.rounds.length;
    final people = record.game.players.length;
    return Stack(
      fit: StackFit.expand,
      children: [
        SlTile(
          label: recordTitle(record),
          value: date,
          caption: context.tr(
            '$people pl. · $rounds rd.',
            '$people명 · $rounds라운드',
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => record.isEnded
                  ? ResultPage(id: record.id)
                  : BoardPage(id: record.id),
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: PopupMenuButton<String>(
            tooltip: context.tr('Game menu', '게임 메뉴'),
            onSelected: (action) async {
              final games = ref.read(gamesProvider.notifier);
              if (action == 'rematch') {
                final id = games.rematch(record.id);
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => BoardPage(id: id)),
                );
                return;
              }
              final ok = await confirm(
                context,
                context.tr('Delete this game?', '이 게임을 삭제할까요?'),
                context.tr('Delete', '삭제'),
              );
              if (ok) games.delete(record.id);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'rematch',
                child: Text(
                  context.tr('New game, same players', '같은 인원으로 새 게임'),
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(context.tr('Delete', '삭제')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Asks a yes-or-no question; dismissing counts as no.
Future<bool> confirm(
  BuildContext context,
  String question,
  String action,
) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(context.tr('Cancel', '취소')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return answer ?? false;
}
