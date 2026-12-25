# Game Score Board

Open-source app by SanglimSoft for iOS and Android. 한국어 이름: 게임 점수판

Keep score for board games, card games and dice games. No ads, no account, no network: everything stays on your device.

| Games | Scoring | Result |
|---|---|---|
| <img src="docs/home.png" width="240" alt="List of games in progress"> | <img src="docs/board.png" width="240" alt="Score table with the number pad"> | <img src="docs/result.png" width="240" alt="Final ranking"> |

## Features

- Any number of players, round by round, negative scores included
- +1, +5, +10 and −1 buttons and a number pad; every input is saved at once
- Running totals and ranking, high score wins or low score wins
- Target score alert
- Add, rename or remove players during a game; undo; delete a round
- Game history, continue later, new game with the same players
- Share the result as an image or text
- Player stats over ended games: games, wins, win rate and average
- Dice roller, first-player draw and random teams
- Keeps the screen on while scoring (can be turned off)
- English and Korean, light and dark

- `lib/` — the Flutter app
- `packages/scoreboard_core/` — the logic, in pure Dart

## Build

```sh
flutter pub get
flutter run
```

## License

Apache-2.0. The SanglimSoft name, the app name and the icons are not included; see `NOTICE`.
