# IRON ASCENT

Learn fitness by playing it. A Flutter low-poly 3D fitness RPG vertical slice:
**Build Your First Chest Day**.

The six documents in `docs/` are the implementation contract. Gameplay rules
live in pure Dart (`lib/domain`), frame state lives in the game runtime
(`lib/game`), and Flutter only presents (`lib/features`).

## MVP progress

- [x] Inspect specifications and publish original source
- [x] Flutter bootstrap (routing, theme, flutter_scene asset hook)
- [x] Structured content (exercises, quest, district, coach, knowledge) + parsing/validation tests
- [x] Domain rules: discovery, Codex, session validation, training formulas, quest engine, recovery, XP/levels
- [x] Local-first save with schemaVersion, New Game / Continue / Reset, and
  manual JSON backup export / restore
- [x] Generated original low-poly model kit (`tool/assets/generate_models.dart`) and audio cues (`tool/assets/generate_audio.dart`)
- [x] 3D Hypertrophy Gym: player, coach, three stations, water station, recovery mat, signage, lighting, shadows
- [x] Movement (WASD / arrows / virtual joystick), follow camera, collision, one contextual interaction prompt
- [x] Coach dialogue, exercise inspection + discovery, Session Builder, five-rep training minigame, condition changes, recovery, idempotent quest completion
- [x] Six playable districts with campaign progression, local records, and
  touch controls
- [x] Product surfaces: main menu, HUD, Quest Log, Codex, Session Builder,
  Iron Map, Settings, and a refusal-only Supporter screen
- [x] Accessibility: keyboard navigation, touch controls, scalable text, reduced motion (slower training window), labelled status
- [x] Unit + widget tests; manual end-to-end pass on web (expanded and compact layouts) including restart → Continue

## Development

The project requires Flutter **3.47.2** or later. Web release builds use
Flutter **3.50.0** for content-hashed PWA assets. `flutter run -d chrome` needs
no flags; native platforms use Flutter GPU (enabled in the Android manifest
and iOS/macOS `Info.plist`; pass `--enable-flutter-gpu` when running on desktop).

```sh
flutter pub get
dart run tool/assets/generate_models.dart   # regenerate assets/models/*.glb
dart run tool/assets/generate_audio.dart    # regenerate assets/audio/*.wav
dart format .
flutter analyze
flutter test
flutter run -d chrome                        # or: flutter run --enable-flutter-gpu
```

Optional store configuration (never committed):

```sh
flutter run --dart-define=REVENUECAT_API_KEY=<public sdk key> \
            --dart-define=REVENUECAT_ENTITLEMENT=supporter
```

On Vercel, the optional `REVENUECAT_API_KEY` project env var accepts only
`test_` Test Store keys. Live platform keys are ignored, and the game stays
fully playable without real payments.

## Android preview APK

Run **Android preview APK** from GitHub Actions (`workflow_dispatch`) and download
the `iron-ascent-android-preview-only` artifact. It is debug-signed for preview;
the CI signing key is not stable between runs, so uninstall before installing a
new build. This is not a store release.

## Install on mobile

- **Android:** open the Vercel app in Chrome and choose **Install app**.
- **iOS:** open the Vercel app in Safari, tap **Share**, then choose **Add to Home Screen**.

The PWA uses the same web deployment and does not require an app-store account.

## Shipaton Manila mini-hackathon entry

- **Category (one per entry):** Help Apps Lose Money — hosted on a paid Vercel
  seat, earns nothing by design. The Anti-Monetization screen shows the hosting
  ledger against ₱0.00 real revenue. Production is configured with a RevenueCat
  **Test Store** key (`REVENUECAT_API_KEY` Vercel env var → `--dart-define`), so
  purchases are sandbox-only; without a key the adapter refuses every payment.
- **Built with AI, prompts shown:** the brief is
  `IRON_ASCENT_Coding_Agent_Master_Instruction.md`; the follow-up prompts are on
  the "How it was built" slide of the demo deck.
- **Runs + 1–2 minute demo:** https://iron-ascent-three.vercel.app and
  https://iron-ascent-three.vercel.app/demo/
- **Bonus 2 — FlutterFlow and its AI:** FlutterFlow project `game-q04txb` edited
  through FlutterFlow AI (`tool/flutterflow/edit_home_page.dart`).
- **Bonus 1 — break the agent on purpose:** not pre-recorded; run it live and
  show the prompt (accidents do not count).
- **Not allowed list:** nothing illegal/NSFW/malicious; the app annoys nobody
  and harms nobody — the only "loss" is our hosting bill.

## Demo deck

`docs/demo/index.html` is a self-contained slide deck built from the verified
gameplay screenshots (arrow keys / swipe). It is published with the game at
https://iron-ascent-three.vercel.app/demo/ .

## Deployment

Production: https://iron-ascent-three.vercel.app (Vercel project `iron-ascent`,
Git-linked to `main`; `vercel.json` + `tool/vercel_build.sh` install Flutter and
publish `build/web`).

## Embedding in FlutterFlow (or any host app)

The 3D runtime depends on `flutter_scene` (build hook, Flutter GPU flags,
Flutter 3.47+), which FlutterFlow custom code cannot host, so integrate the
deployed web build through a WebView:

1. Add a **WebView** widget (full page, JavaScript enabled) with URL
   `https://iron-ascent-three.vercel.app/?embed=1`.
2. `?embed=1` skips the title screen: it continues the device's save or starts
   a new game, and the pause menu shows **EXIT GAME** instead of Return to
   Title.
3. Optional: register a JavaScript channel named `IronAscent` on the WebView
   (or listen for `message` events on an iframe host). The game posts JSON
   strings `{"source":"iron-ascent","type":...}` with types `ready`,
   `progress` (`level`, `xp`), `quest_complete` (`questId`) and `exit`, so the
   host can close the game view or reflect progress.
4. Recommended: landscape or full-screen page, WebGL2-capable device (any
   modern phone), hardware acceleration left on.

### FlutterFlow MCP (build the FlutterFlow shell from Cursor)

The repo is pre-wired for FlutterFlow's official MCP server
(`flutterflow_cli` → `flutterflow ai mcp`), declared in `.cursor/mcp.json` as
`flutterflow_ai`. One-time setup needs your FlutterFlow API key
(FlutterFlow → Account → API Token; requires a plan with API access):

```sh
FF_API_KEY=<key> FF_PROJECT_ID=<existing project id, optional> bash tool/flutterflow_setup.sh
```

This installs the CLI and creates the git-ignored `flutterflow_workspace/`
bound to your project (or a new app). Then reload MCP servers in Cursor,
approve `flutterflow_ai`, and drive the FlutterFlow project from chat, e.g.:

> Create a page `IronAscentGame` with a full-screen WebView (JavaScript
> enabled) loading `https://iron-ascent-three.vercel.app/?embed=1`, a
> JavaScript channel `IronAscent`, and navigate back when a message with
> `"type":"exit"` arrives.

Useful CLI checks from inside `flutterflow_workspace/`: `flutterflow ai status
<project-id>`, `flutterflow ai doctor`, `flutterflow ai context-check`.

Current state: FlutterFlow project **game** (`game-q04txb`) has its `HomePage`
app bar titled IRON ASCENT and a full-body `IronAscentGame` WebView loading
`https://iron-ascent-three.vercel.app/?embed=1` (pushed with the edit flow kept
in `tool/flutterflow/edit_home_page.dart`).

## Layout

```text
assets/data/        structured content (exercises, quest, district, npc, knowledge)
assets/models/      generated GLB kit (converted to .fsceneb by hook/build.dart)
assets/audio/       generated WAV cues
lib/domain/         pure Dart rules, engine and events
lib/application/    GameSession (use cases, persistence orchestration)
lib/data/           content loading, save codec, save repositories
lib/game/           runtime: world, input, collision, interaction, camera
lib/features/       Flutter screens, HUD, panels
lib/infrastructure/ monetization (RevenueCat adapter), audio
tool/assets/        reproducible asset generators
```

The original downloaded specifications are preserved in `Downloads`; this
repository lives in `Desktop/Iron-Mark-Repos/Hackathon-Shipathon_2026`.
