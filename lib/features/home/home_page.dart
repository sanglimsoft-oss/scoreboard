import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_info.dart';
import '../../core/tr.dart';
import '../../data/game_record.dart';
import '../../data/games_controller.dart';
import '../board/board_page.dart';
import '../dice/dice_page.dart';
import '../result/result_page.dart';
import '../settings/settings_page.dart';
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
            tooltip: context.tr('Settings', '설정'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => push(const SettingsPage()),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: () => push(const SetupPage()),
                icon: const Icon(Icons.add),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(context.tr('New game', '새 게임')),
                ),
              ),
            ),
            if (records.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.tr(
                    'No games yet. Add players and keep score round by round.',
                    '아직 게임이 없습니다. 플레이어를 넣고 라운드별로 점수를 적어 보세요.',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            if (open.isNotEmpty) _Header(context.tr('Continue', '이어 하기')),
            for (final record in open) _GameTile(record),
            if (past.isNotEmpty) _Header(context.tr('Past games', '지난 게임')),
            for (final record in past) _GameTile(record),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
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
        .formatMediumDate(record.endedAt ?? record.createdAt);
    final rounds = record.game.rounds.length;
    final people = record.game.players.length;
    return ListTile(
      title: Text(
        recordTitle(record),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        context.tr(
          '$date · Players: $people · Rounds: $rounds',
          '$date · $people명 · $rounds라운드',
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => record.isEnded
              ? ResultPage(id: record.id)
              : BoardPage(id: record.id),
        ),
      ),
      trailing: PopupMenuButton<String>(
        tooltip: context.tr('Game menu', '게임 메뉴'),
        onSelected: (action) async {
          final games = ref.read(gamesProvider.notifier);
          if (action == 'rematch') {
            final id = games.rematch(record.id);
            await Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => BoardPage(id: id)));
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
            child: Text(context.tr('New game, same players', '같은 인원으로 새 게임')),
          ),
          PopupMenuItem(
            value: 'delete',
            child: Text(context.tr('Delete', '삭제')),
          ),
        ],
      ),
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
