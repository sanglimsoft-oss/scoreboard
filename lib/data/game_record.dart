import 'package:scoreboard_core/scoreboard_core.dart';

/// A saved game with its title and times.
class GameRecord {
  const GameRecord({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.game,
    this.endedAt,
  });

  factory GameRecord.fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'name': final String name,
      'createdAt': final String created,
      'game': final Object game,
    }) {
      final ended = json['endedAt'];
      final parsed = Game.fromJson(game);
      // The score table needs a player to select.
      if (!parsed.players.any((p) => p.isActive)) {
        throw const FormatException('game without players');
      }
      return GameRecord(
        id: id,
        name: name,
        createdAt: DateTime.parse(created),
        endedAt: ended is String ? DateTime.parse(ended) : null,
        game: parsed,
      );
    }
    throw const FormatException('invalid record');
  }

  final String id;

  /// Title typed by the user; may be empty.
  final String name;
  final DateTime createdAt;
  final DateTime? endedAt;
  final Game game;

  bool get isEnded => endedAt != null;

  String get playerNames => game.players.map((p) => p.name).join(', ');

  GameRecord copyWith({Game? game, DateTime? endedAt, bool resume = false}) =>
      GameRecord(
        id: id,
        name: name,
        createdAt: createdAt,
        game: game ?? this.game,
        endedAt: resume ? null : endedAt ?? this.endedAt,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    if (endedAt != null) 'endedAt': endedAt!.toIso8601String(),
    'game': game.toJson(),
  };
}

/// Everything the app keeps on the device.
class AppData {
  const AppData({this.records = const [], this.keepAwake = true});

  /// Reads [toJson] output. Records that cannot be read are left out and
  /// reported through [onBroken].
  factory AppData.fromJson(Object? json, {void Function()? onBroken}) {
    if (json case {'records': final List<Object?> raw}) {
      final records = <GameRecord>[];
      for (final item in raw) {
        try {
          records.add(GameRecord.fromJson(item));
        } on FormatException {
          onBroken?.call();
        }
      }
      return AppData(records: records, keepAwake: json['keepAwake'] != false);
    }
    throw const FormatException('invalid data');
  }

  /// Oldest first.
  final List<GameRecord> records;

  /// Whether the screen stays on while the score table is open.
  final bool keepAwake;

  AppData copyWith({List<GameRecord>? records, bool? keepAwake}) => AppData(
    records: records ?? this.records,
    keepAwake: keepAwake ?? this.keepAwake,
  );

  Map<String, Object?> toJson() => {
    'keepAwake': keepAwake,
    'records': [for (final r in records) r.toJson()],
  };
}
