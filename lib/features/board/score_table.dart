import 'package:flutter/material.dart';
import 'package:scoreboard_core/scoreboard_core.dart';

import '../../core/theme.dart';
import '../../core/tr.dart';

/// Players as columns and rounds as rows, with names and totals always in view.
class ScoreTable extends StatefulWidget {
  const ScoreTable({
    super.key,
    required this.game,
    required this.selectedRound,
    required this.selectedPlayer,
    required this.onSelect,
    required this.onDeleteRound,
  });

  final Game game;
  final int selectedRound;
  final String selectedPlayer;
  final void Function(int round, String playerId) onSelect;
  final void Function(int round) onDeleteRound;

  @override
  State<ScoreTable> createState() => _ScoreTableState();
}

class _ScoreTableState extends State<ScoreTable> {
  static const _labelWidth = 48.0;
  static const _minColumn = 72.0;

  final _horizontal = ScrollController();
  final _vertical = ScrollController();
  final _labels = ScrollController();
  var _rowHeight = 40.0;
  var _column = _minColumn;

  @override
  void initState() {
    super.initState();
    _vertical.addListener(_syncLabels);
    _reveal();
  }

  @override
  void didUpdateWidget(ScoreTable old) {
    super.didUpdateWidget(old);
    if (old.selectedRound != widget.selectedRound ||
        old.selectedPlayer != widget.selectedPlayer) {
      _reveal();
    }
  }

  void _syncLabels() {
    if (_labels.hasClients) _labels.jumpTo(_vertical.offset);
  }

  /// Scrolls just far enough to show the selected cell.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final seat = widget.game.players.indexWhere(
        (p) => p.id == widget.selectedPlayer,
      );
      if (seat >= 0) _show(_horizontal, seat * _column, _column);
      _show(_vertical, widget.selectedRound * _rowHeight, _rowHeight);
    });
  }

  void _show(ScrollController controller, double start, double size) {
    if (!controller.hasClients) return;
    final position = controller.position;
    var to = position.pixels;
    if (start < to) to = start;
    final end = start + size - position.viewportDimension;
    if (end > to) to = end;
    to = to.clamp(0.0, position.maxScrollExtent);
    if (to != position.pixels) controller.jumpTo(to);
  }

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    _labels.dispose();
    super.dispose();
  }

  Widget _cell(
    Widget child, {
    required double width,
    required double height,
    Color? color,
    Border? border,
  }) => Container(
    width: width,
    height: height,
    alignment: Alignment.center,
    padding: const EdgeInsets.symmetric(horizontal: 4),
    decoration: BoxDecoration(color: color, border: border),
    child: child,
  );

  Widget _fit(String text, [TextStyle? style]) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, style: style),
  );

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    _rowHeight = scaler.scale(20).clamp(20.0, 32.0) + 20;
    final headerHeight = _rowHeight + 8;
    final footerHeight = scaler.scale(34).clamp(34.0, 56.0) + 18;
    // One row more than played while no round is open.
    final rows = game.rounds.length + (game.openRound == null ? 1 : 0);
    final ranks = {
      for (final s in game.standings(includeLeft: true)) s.player.id: s,
    };
    // Ranks among the players still in the game, computed once per build.
    final places = {for (final s in game.standings()) s.player.id: s.rank};
    final started = game.rounds.isNotEmpty;
    final line = BorderSide(color: colors.outlineVariant);

    return LayoutBuilder(
      builder: (context, constraints) {
        final free = constraints.maxWidth - _labelWidth;
        final even = free / game.players.length;
        _column = even > _minColumn ? even : _minColumn;
        return Row(
          children: [
            SizedBox(
              width: _labelWidth,
              child: Column(
                children: [
                  _cell(
                    _fit('R'),
                    width: _labelWidth,
                    height: headerHeight,
                    border: Border(bottom: line),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _labels,
                      physics: const NeverScrollableScrollPhysics(),
                      itemExtent: _rowHeight,
                      itemCount: rows,
                      itemBuilder: (context, round) => Semantics(
                        button: true,
                        label: context.tr(
                          'Round ${round + 1}',
                          '${round + 1}라운드',
                        ),
                        child: InkWell(
                          onLongPress: round < game.rounds.length
                              ? () => widget.onDeleteRound(round)
                              : null,
                          child: _cell(
                            _fit('${round + 1}'),
                            width: _labelWidth,
                            height: _rowHeight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _cell(
                    _fit(context.tr('Total', '합계')),
                    width: _labelWidth,
                    height: footerHeight,
                    border: Border(top: line),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const Key('tableColumns'),
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: _column * game.players.length,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (var i = 0; i < game.players.length; i++)
                            _cell(
                              Text(
                                game.players[i].name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: game.players[i].isActive
                                      ? null
                                      : colors.outline,
                                ),
                              ),
                              width: _column,
                              height: headerHeight,
                              border: Border(
                                bottom: BorderSide(
                                  color: seatColor(i),
                                  width: 3,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Expanded(
                        child: ListView.builder(
                          key: const Key('tableRows'),
                          controller: _vertical,
                          itemExtent: _rowHeight,
                          itemCount: rows,
                          itemBuilder: (context, round) => Row(
                            children: [
                              for (final player in game.players)
                                _scoreCell(context, round, player, line),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final player in game.players)
                            _cell(
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    flex: 3,
                                    child: _fit(
                                      '${ranks[player.id]!.total}',
                                      theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    flex: 2,
                                    child: _fit(
                                      !player.isActive
                                          ? context.tr('left', '나감')
                                          : started
                                          ? _rankLabel(
                                              context,
                                              places[player.id]!,
                                            )
                                          : '–',
                                      theme.textTheme.labelSmall,
                                    ),
                                  ),
                                ],
                              ),
                              width: _column,
                              height: footerHeight,
                              color: colors.surfaceContainerHighest,
                              border: Border(top: line),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _rankLabel(BuildContext context, int rank) =>
      context.tr('#$rank', '$rank위');

  Widget _scoreCell(
    BuildContext context,
    int round,
    Player player,
    BorderSide line,
  ) {
    final colors = Theme.of(context).colorScheme;
    final plays = player.playsIn(round);
    final selected =
        round == widget.selectedRound && player.id == widget.selectedPlayer;
    final score = round < widget.game.rounds.length
        ? widget.game.rounds[round].scores[player.id]
        : null;
    return Semantics(
      selected: selected,
      child: InkWell(
        key: Key('cell-$round-${player.id}'),
        onTap: plays ? () => widget.onSelect(round, player.id) : null,
        child: _cell(
          _fit(plays ? '${score ?? ''}' : '·'),
          width: _column,
          height: _rowHeight,
          color: selected ? colors.primaryContainer : null,
          border: selected
              ? Border.all(color: colors.primary, width: 2)
              : Border(bottom: line),
        ),
      ),
    );
  }
}
