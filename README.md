# window-focus

A small macOS command-line tool that moves focus to a visible window to the left, right, up, or down. It starts from the focused window, or from the mouse pointer if it can't read the focused window's position.

## Build and install

The executable requires macOS 26 or later. To build it, use Swift 6.2 or later and the macOS 26 SDK, available with Xcode 26 or its Command Line Tools.

Run `make install` from the project directory to build the release executable and install it at `~/.local/bin/window-focus`.

```sh
make install
```

Use `make build` to build without installing. To install somewhere else, pass `PREFIX=/path/to/prefix` to `make install`. The executable goes in the prefix's `bin` directory.

If `~/.local/bin` is missing from your `PATH`, add this line to `~/.zshrc` and open a new terminal.

```sh
export PATH="$HOME/.local/bin:$PATH"
```

Run `make install` again after updating the source.

## Use

```sh
window-focus left
window-focus right
window-focus up
window-focus down
```

Each command moves focus in order of a specific window edge.

| Command | Edge | Order |
| --- | --- | --- |
| `window-focus right` | Left | Left to right |
| `window-focus left` | Right | Right to left |
| `window-focus down` | Top | Top to bottom |
| `window-focus up` | Bottom | Bottom to top |

Windows that share an edge keep a consistent order as focus changes. At the end of the edge order, focus cycles within the current stack, where windows overlap the focused window by at least 90% of the larger window's area. If there's no stack, focus stays put.

The command needs Accessibility access to focus windows. If it prints `Accessibility permission required.`, go to **System Settings → Privacy & Security → Accessibility** and enable access for the app launching it, such as your terminal or hotkey runner. [Apple's Accessibility settings guide](https://support.apple.com/guide/mac-help/allow-accessibility-apps-to-access-your-mac-mh43185/mac)

For keyboard shortcuts, use the absolute path to the installed executable under `~/.local/bin` and pass the direction as the argument.

## Test

```sh
make test
```

The tests cover directional edge ordering, stack cycling, and pointer fallback without requiring Accessibility permissions.

## License

[MIT License](LICENSE)
