import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/theme.dart';
import '../../core/tr.dart';
import '../../data/games_controller.dart';
import '../setup/setup_page.dart';

/// Adds, renames, removes and brings back players during a game.
class PlayersSheet extends ConsumerWidget {
  const PlayersSheet({super.key, required this.id});

  final String id;

  Future<String?> _askName(
    BuildContext context,
    Game game, {
    Player? current,
  }) => showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(game: game, current: current),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(recordProvider(id))?.game;
    if (game == null) return const SizedBox.shrink();
    final games = ref.read(gamesProvider.notifier);
    final active = game.players.where((p) => p.isActive).length;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (var i = 0; i < game.players.length; i++)
            ListTile(
              leading: CircleAvatar(radius: 6, backgroundColor: seatColor(i)),
              title: Text(game.players[i].name),
              subtitle: game.players[i].isActive
                  ? null
                  : Text(context.tr('left', '나감')),
              onTap: () async {
                final player = game.players[i];
                final name = await _askName(context, game, current: player);
                if (name != null) {
                  games.update(id, game.renamePlayer(player.id, name));
                }
              },
              trailing: game.players[i].isActive
                  ? IconButton(
                      tooltip: context.tr('Remove from game', '게임에서 빼기'),
                      icon: const Icon(Icons.person_remove_outlined),
                      onPressed: active < 2
                          ? null
                          : () => games.update(
                              id,
                              game.removePlayer(game.players[i].id),
                            ),
                    )
                  : IconButton(
                      tooltip: context.tr('Bring back', '다시 참여'),
                      icon: const Icon(Icons.undo),
                      onPressed: () => games.update(
                        id,
                        game.returnPlayer(game.players[i].id),
                      ),
                    ),
            ),
          ListTile(
            leading: const Icon(Icons.person_add_alt),
            title: Text(context.tr('Add player', '플레이어 추가')),
            onTap: () async {
              final name = await _askName(context, game);
              if (name != null) games.update(id, game.addPlayer(name));
            },
          ),
        ],
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.game, this.current});

  final Game game;
  final Player? current;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _name = TextEditingController(text: widget.current?.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final taken = widget.game.players.any(
      (p) => p.id != widget.current?.id && foldName(p.name) == foldName(name),
    );
    if (taken) {
      setState(
        () =>
            _error = context.tr('That name is already added.', '이미 넣은 이름입니다.'),
      );
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: maxNameLength,
      onSubmitted: (_) => _submit(),
      decoration: InputDecoration(
        labelText: context.tr('Player name', '플레이어 이름'),
        errorText: _error,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Cancel', '취소')),
      ),
      FilledButton(onPressed: _submit, child: Text(context.tr('OK', '확인'))),
    ],
  );
}
