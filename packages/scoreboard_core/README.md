# scoreboard_core

Core logic of the SanglimSoft Game Score Board app, in pure Dart with no dependencies.

- Any number of players, round scores that may be negative or blank
- High or low score wins, with an optional target score
- Totals, running totals, ranking with 1-1-3 or 1-1-2 ties and the gap to the leader
- One-tap and number pad input, score editing, round deletion and undo
- Players joining and leaving mid-game, rematches and frequently used names
- `NdM+K` dice, picking a starter and splitting teams
- Text and CSV results, wins and averages per player, JSON

```dart
import 'package:scoreboard_core/scoreboard_core.dart';

void main() {
  var history = History(Game.withPlayers(['Ann', 'Bob'], targetScore: 10));
  history = history.push(history.present.addPoints('p1', 10));
  history = history.push(history.present.finishRound());
  print(history.present.winners.single.name); // Ann
  print(history.present.toShareText());
}
```

## Limits

- A game ends when any total reaches a positive target, for both scoring rules. Countdown targets are not supported.
- Scores are whole numbers.
- Player names must be unique within a game; statistics match them ignoring case and extra spaces.
- Nothing is stored; saving the JSON is up to your app.

## License

Apache-2.0. The SanglimSoft name, app names and icons are not included; see `NOTICE`.
