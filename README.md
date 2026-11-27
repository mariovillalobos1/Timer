# Workout Timer for Apple TV

A big, simple workout clock for tvOS that you can read from across the room. You set it with the Siri Remote, hit Start, and it beeps you through the workout.

## What it does

- **Quick Rest:** one click starts a 30s, 45s, 1:00, 1:30, 2:00 or 3:00 rest. When it ends, **Again** is already selected, so you can click once to start the next rest.
- **AMRAP:** counts down from N minutes. Swipe up on the remote to count rounds, and swipe down to undo one.
- **EMOM:** every X seconds for N rounds, with a "go" beep at the start of each round.
- **Intervals:** work / rest × rounds (for example Tabata: 20s on / 10s off × 8).
- **For Time:** a stopwatch with an optional time cap and a round counter. Press Menu, then **Stop Clock**, to record your time.
- **Rest:** a rest of any length, from 5 seconds to 15 minutes.

Every workout except Rest starts with an optional "Get Ready" countdown (10 seconds by default). The app remembers every setting, so next time you can open a workout and press Start. While a timer runs, the screen won't sleep.

### Colors and sounds

| | Color | Sound |
|---|---|---|
| Get Ready | Orange | 3‑2‑1 ticks |
| Work | Green | High "go" beep, 3‑2‑1 ticks before it ends, double beep at 1 minute left on long segments |
| Rest | Red | Falling two-tone beep |
| Paused | Gray | — |
| Done | — | Triple finish beep |

The beeps play over any audio that's already playing.

### Remote controls while a timer runs

| Button | Action |
|---|---|
| Click (touch surface) or Play/Pause | Pause / resume |
| Swipe up / down | Add / remove a round (AMRAP, For Time) |
| Menu / Back | Pause and ask: Resume, Stop Clock (stopwatch only), or Exit |

## Running it on your Apple TV

You'll need a Mac with **Xcode 16 or newer**. The Apple TV must be on tvOS 17 or newer.

1. Open `WorkoutTimer.xcodeproj` in Xcode.
2. Select the **WorkoutTimer** target, open **Signing & Capabilities**, and choose your **Team**. A free Apple ID works, but the app then expires after 7 days and you re-run it from Xcode. A paid developer account lasts a year. If Xcode complains about the bundle ID, change `com.example.WorkoutTimer` to something unique, such as `com.yourname.WorkoutTimer`.
3. Pair the Apple TV with your Mac. Both must be on the same network. On the Apple TV, open **Settings → Remotes and Devices → Remote App and Devices**. In Xcode, open **Window → Devices and Simulators**, select the Apple TV, and click **Pair**.
4. Pick the Apple TV as the run destination and press **⌘R**.

To try it without a TV, pick an **Apple TV** simulator. In the simulator, the arrow keys act as the remote, Return is Select, Esc is Menu, and Space is Play/Pause.

## Code layout

```
WorkoutTimer/
├── WorkoutTimerApp.swift      App entry point
├── Model/Workout.swift        Segments, workout builders (AMRAP, EMOM, …), formatting
├── Engine/TimerEngine.swift   Drift-free clock, pause/resume, cues
├── Engine/SoundPlayer.swift   Beeps generated in code (no audio files)
└── Views/
    ├── HomeView.swift         Quick rest buttons + workout cards
    ├── SetupView.swift        −/+ adjusters for each workout type
    └── TimerView.swift        Full-screen clock and finish screen
```

Every workout is a list of timed segments (Get Ready → Work → Rest → …), so adding a new workout type only takes a new builder in `Workout.swift`. The project uses Xcode's folder-synced groups, so any new `.swift` file you add under `WorkoutTimer/` is compiled automatically.
