import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/theme.dart';
import '../../core/tr.dart';
import '../../data/game_record.dart';
import '../../data/games_controller.dart';
import '../../data/platform.dart';
import '../board/board_page.dart';
import '../home/home_page.dart';

/// The ranking as shareable text in the current language.
String resultText(BuildContext context, GameRecord record) {
  var text = record.game.toShareText();
  if (context.isKorean) {
    final lines = text.split('\n');
    lines.last = lines.last.replaceFirst('Rounds:', '라운드:');
    text = lines.join('\n').replaceAll(' (left): ', ' (나감): ');
  }
  return record.name.isEmpty ? text : '${record.name}\n$text';
}

class ResultPage extends ConsumerStatefulWidget {
  const ResultPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends ConsumerState<ResultPage> {
  final _card = GlobalKey();
  var _sharing = false;

  /// Where the share sheet points on tablets.
  Rect? _origin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _share({GameRecord? image, String? text}) async {
    if (_sharing) return;
    _sharing = true;
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('Could not share.', '공유하지 못했습니다.');
    final share = ref.read(shareProvider);
    final origin = _origin();
    try {
      if (image == null) {
        await share(text: text, origin: origin);
      } else {
        final boundary =
            _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        // Keep very long rankings within the texture size limit.
        final ratio = (8000 / boundary.size.height).clamp(1.0, 3.0);
        final picture = await boundary.toImage(pixelRatio: ratio);
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        picture.dispose();
        await share(png: bytes!.buffer.asUint8List(), origin: origin);
      }
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      _sharing = false;
    }
  }

  void _open(String id) => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => BoardPage(id: id)),
    (route) => route.isFirst,
  );

  @override
  Widget build(BuildContext context) {
    final record = ref.watch(recordProvider(widget.id));
    if (record == null) return const Scaffold();
    final game = record.game;
    final theme = Theme.of(context);
    final standings = game.standings(includeLeft: true);
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(record.endedAt ?? record.createdAt);
    final rule = game.rule == ScoringRule.highWins
        ? context.tr('High score wins', '높은 점수 승')
        : context.tr('Low score wins', '낮은 점수 승');

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Result', '결과'))),
      body: SafeArea(
        // Not a lazy list: the card must stay painted for the picture even
        // when it is scrolled out of view.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RepaintBoundary(
                key: _card,
                child: Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        recordTitle(record),
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        context.tr(
                          '$date · $rule · Rounds: ${game.rounds.length}',
                          '$date · $rule · ${game.rounds.length}라운드',
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      for (final s in standings) _row(context, game, s),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _share(image: record),
                icon: const Icon(Icons.image_outlined),
                label: Text(context.tr('Share image', '이미지 공유')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _share(text: resultText(context, record)),
                icon: const Icon(Icons.notes),
                label: Text(context.tr('Share text', '텍스트 공유')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    _open(ref.read(gamesProvider.notifier).rematch(record.id)),
                icon: const Icon(Icons.replay),
                label: Text(
                  context.tr('New game, same players', '같은 인원으로 새 게임'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  ref.read(gamesProvider.notifier).resume(record.id);
                  _open(record.id);
                },
                child: Text(context.tr('Edit or continue', '고치거나 이어 하기')),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: Text(context.tr('Done', '완료')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Game game, Standing s) {
    final theme = Theme.of(context);
    final first = s.rank == 1;
    final style = first
        ? theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.titleMedium;
    final seat = game.players.indexWhere((p) => p.id == s.player.id);
    final left = s.player.isActive ? '' : ' (${context.tr('left', '나감')})';
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: first ? theme.colorScheme.primaryContainer : null,
        border: Border(left: BorderSide(color: seatColor(seat), width: 4)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            Text(context.tr('#${s.rank}', '${s.rank}위'), style: style),
            const SizedBox(width: 12),
            Expanded(child: Text('${s.player.name}$left', style: style)),
            const SizedBox(width: 8),
            // A long total shrinks instead of pushing past the card.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('${s.total}', style: style),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
