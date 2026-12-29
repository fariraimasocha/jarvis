<p align="center">
  <img src="Resources/favicon.png" width="96" alt="Jarvis icon" />
</p>

<h1 align="center">Jarvis</h1>

<p align="center">
  <strong>Private, offline dictation for Apple silicon Macs.</strong><br />
  Tap a key, talk, and the text appears wherever your cursor is.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.2%2B-black?logo=apple&logoColor=white" alt="macOS 14.2+" />
  <img src="https://img.shields.io/badge/Apple%20silicon-arm64-black" alt="Apple silicon" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white" alt="Swift 6" />
  <a href="https://github.com/ggml-org/whisper.cpp"><img src="https://img.shields.io/badge/powered%20by-whisper.cpp-blue" alt="whisper.cpp" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license" /></a>
  <a href="https://github.com/fariraimasocha/jarvis/stargazers"><img src="https://img.shields.io/github/stars/fariraimasocha/jarvis?style=social" alt="GitHub stars" /></a>
</p>

<p align="center">
  <a href="https://jarvis.fariraimasocha.co.zw">Website</a> ·
  <a href="#install">Install</a> ·
  <a href="#usage">Usage</a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#contributing">Contributing</a>
</p>

---

## Features

- **Fully on-device.** Speech is turned into text on your Mac. No account and no cloud. Audio never leaves the machine.
- **Works in any app.** The text is pasted at your cursor: editors, browsers, chat apps, terminals.
- **One-key control.** Tap to start and stop, or hold while you talk. Press **Esc** to cancel.
- **Pick your key.** Right Option (default), Left Option, or Right Command.
- **Fast and accurate.** Whisper large-v3-turbo runs on the GPU through [whisper.cpp](https://github.com/ggml-org/whisper.cpp). Silero VAD trims the silence.
- **Personal dictionary.** If Jarvis gets a word wrong every time, tell it once what to write.
- **History and stats.** Every dictation is saved locally. You can see your weekly word count and the apps you dictate into.
- **Small touches.** Optional start and stop sounds, open at login, and a fix for the macOS "Hey Siri" mic mute that records only silence.

## Install

1. [**Download Jarvis.dmg**](https://jarvis.fariraimasocha.co.zw/download/Jarvis.dmg) from [jarvis.fariraimasocha.co.zw](https://jarvis.fariraimasocha.co.zw).
2. Open it and drag Jarvis to **Applications**.
3. Open Jarvis. The app is not notarized by Apple yet, so macOS blocks it the first time. Go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once per download.

If you would rather build it yourself, it takes about a minute:

```bash
git clone https://github.com/fariraimasocha/jarvis.git
cd jarvis
make install   # builds Jarvis.app, copies it to /Applications and opens it
```

### Requirements

- **System:** macOS 14.2 or later
- **Hardware:** Apple silicon (M1 or later). Intel Macs are not supported.
- **Tools:** Xcode Command Line Tools (`xcode-select --install`), only if you build it yourself
- **Disk:** about 600 MB for the voice model
- **Permissions:**
  - **Microphone**, to hear you
  - **Accessibility**, to notice the shortcut key and paste the text

On first launch Jarvis downloads the voice model (~575 MB) from Hugging Face and checks its SHA-256. After that it works offline.

## Usage

1. Click into any text field.
2. Tap **right ⌥** and start talking.
3. Tap it again. The text is pasted where your cursor is.

You can also hold the key while you talk and let go when you are done. **Esc** cancels a dictation.
To change the key, the tap/hold mode, sounds, or open at login, go to **Settings**.

## Build from source

```bash
make run       # build build/Jarvis.app and open it
make install   # build and install to /Applications
make app       # build only
make test      # run the tests (swift test)
make dmg       # package the app as site/public/download/Jarvis.dmg
```

The website lives in [`site/`](site). It is a [TanStack Start](https://tanstack.com/start) app (React and Vite) that is prerendered to static files, so nothing runs on a server. Run these from `site/` after `npm install`:

```sh
npm run dev      # serve it locally
npm run build    # prerender the page into site/dist/client
npm run deploy   # rebuild the DMG, build the site and publish both to Cloudflare
```

It is a plain Swift package with no Xcode project. `swift build` fetches the whisper.cpp XCFramework from `Package.swift`, and the `Makefile` puts the `.app` bundle together and signs it ad hoc.

Notes:

- The transcription tests run only after the voice model has been downloaded. Launch the app once first.
- Local builds are **ad hoc signed** and pinned to the bundle identifier, so macOS keeps the Accessibility permission across rebuilds. If Accessibility stops working after a rebuild, remove Jarvis from **System Settings → Privacy & Security → Accessibility** and allow it again.
- To share a build with others, sign it with your own Developer ID and notarize it.

## How it works

```
key press ─▶ HotkeyGesture ─▶ Recorder ─▶ Transcriber (whisper.cpp) ─▶ Replacement ─▶ Paster ─▶ History
```

| File | Role |
| --- | --- |
| `DictationController.swift` | Runs one dictation from key press to paste |
| `HotkeyMonitor.swift` / `HotkeyGesture.swift` | Watch the key and work out whether it was a tap, a hold, or Esc |
| `Recorder.swift` | Captures microphone audio |
| `MicrophoneMute.swift` | Unmutes the mic while recording (works around the "Hey Siri" mute) |
| `Transcriber.swift` | Owns the Whisper model and releases it when idle |
| `ModelStore.swift` | Downloads and checks the voice models |
| `Replacement.swift` | Applies dictionary replacements |
| `Paster.swift` | Pastes the text into the app in front |
| `History.swift` | Stores past dictations |
| `Preferences.swift` | Settings and the dictionary |
| `MainView.swift` | Window with the sidebar and its four pages (Home, History, Dictionary, Settings) |
| `Pill.swift` | The floating recorder (never takes focus, so your cursor stays put) |

Data lives in `~/Library/Application Support/Jarvis`: models, recordings, and history.

The UI design is in `design/Jarvis.zob` (page "Jarvis v3").

## Privacy

Jarvis has no analytics, no telemetry, and no server. The app goes online only to download the voice models from Hugging Face the first time. Recordings and text stay on your Mac. You can delete them anytime from **Settings → Storage → Delete all**.

## Contributing

Contributions are welcome.

- **Open an issue first** for anything bigger than a small fix, so we can agree on the approach.
- **Keep PRs focused.** One change per PR.
- **Run `make test`** before you open a PR, and test the change in the real app with `make run`.
- **Match the existing style.** Small files, plain SwiftUI, no new dependencies without a good reason.

Bug reports are most useful when they include your macOS version, your Mac model, and the steps to reproduce.

## License & acknowledgments

- Jarvis is released under the [MIT License](LICENSE).
- Speech recognition: [whisper.cpp](https://github.com/ggml-org/whisper.cpp) (MIT) with OpenAI's [Whisper](https://github.com/openai/whisper) large-v3-turbo model (MIT) and [Silero VAD](https://github.com/snakers4/silero-vad) (MIT).
- The model download, idle release, and waveform follow Korev (MIT, © 2026 Thiago Salvatore).
- The [Onest](https://fonts.google.com/specimen/Onest) font is under the SIL Open Font License (`Resources/Fonts/onest-OFL.txt`).
