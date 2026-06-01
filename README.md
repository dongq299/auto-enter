# Auto Enter

A tiny macOS utility that presses the **Enter** key on a timer.

Useful for keeping interactive prompts, REPLs, or dialog boxes advancing
without holding the key down. Two standalone implementations are included:

- `AutoEnter.swift` — native Cocoa app, injects keystrokes via `CGEvent`
- `auto_enter_gui.py` — Python/Tkinter version, sends Enter via `osascript`

## Features

- Adjustable interval (from 0.2s up)
- Start/stop toggle with a live countdown to the next keystroke
- Running `count` and `errors` counters
- Keyboard shortcuts: `space` toggle · `+`/`−` ±1s · `.`/`,` ±0.1s · `q` quit

## Requirements

macOS. The app needs **Accessibility** permission to send keystrokes:
System Settings → Privacy & Security → Accessibility.

## Build & run

### Swift

```sh
swiftc AutoEnter.swift -o AutoEnter
./AutoEnter
```

### Python

```sh
python3 auto_enter_gui.py
```

## How it works

A background timer fires every `interval` seconds. On each fire the app posts a
synthetic Return key-down/key-up to the focused application. Focus the target
window after pressing START so it receives the keystrokes.

## License

[MIT](LICENSE)
