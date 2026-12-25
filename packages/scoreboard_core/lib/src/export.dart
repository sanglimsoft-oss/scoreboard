import 'game.dart';
import 'standings.dart';

/// Plain text and CSV renderings of a game.
extension GameExport on Game {
  /// The ranking as text, one player per line, followed by the round count.
  String toShareText({TieStyle ties = TieStyle.competition}) {
    final buffer = StringBuffer();
    for (final s in standings(ties: ties, includeLeft: true)) {
      final left = s.player.isActive ? '' : ' (left)';
      buffer.writeln('${s.rank}. ${s.player.name}$left: ${s.total}');
    }
    buffer.write('Rounds: ${rounds.length}');
    return buffer.toString();
  }

  /// A CSV table with one row per round and a final row of totals.
  ///
  /// Blank cells stay empty. Names that a spreadsheet would run as a formula
  /// get a leading apostrophe.
  String toCsv() {
    String cell(String text) {
      final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(text) ? "'$text" : text;
      return RegExp('[",\r\n]').hasMatch(safe)
          ? '"${safe.replaceAll('"', '""')}"'
          : safe;
    }

    final rows = [
      ['Round', for (final p in players) cell(p.name)],
      for (var i = 0; i < rounds.length; i++)
        [
          '${i + 1}',
          for (final p in players) '${rounds[i].scores[p.id] ?? ''}'
        ],
      ['Total', for (final p in players) '${total(p.id)}'],
    ];
    return rows.map((row) => '${row.join(',')}\r\n').join();
  }
}
