# Jarvis

Dictation for Apple silicon Macs. Tap right Option and talk, tap again, and the text lands where your
cursor is. Or hold the key and let go. Esc cancels. Everything runs on the Mac. Settings changes the key.

    make run      # build and open
    make install  # build and copy to /Applications
    make test     # the transcription tests run once the voice model is downloaded

Needs macOS 14.2 and Xcode's command line tools.

- The voice model is Whisper large-v3-turbo (q5_0), run by [whisper.cpp](https://github.com/ggml-org/whisper.cpp) on the GPU.
- Recordings and text are in `~/Library/Application Support/Jarvis`.
- The design is `design/Jarvis.zob`, page "Jarvis v3".

`DictationController` runs one dictation from key press to paste. `HotkeyGesture` decides what a key press
means, `Transcriber` owns the model, `Paster` delivers the text, and `History` stores it.
`Preferences` keeps the settings and the dictionary, which `Replacement` applies before the text is pasted.
`MainView` holds the sidebar and its four pages.

The model download, idle release and waveform follow Korev (MIT, © 2026 Thiago Salvatore).
Onest is under the SIL Open Font License.
