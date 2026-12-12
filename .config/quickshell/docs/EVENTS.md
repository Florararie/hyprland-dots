# Event hooks

The shell exposes state changes as newline-delimited JSON on a Unix socket.
The bus is one-way: events come out, commands still go in through the normal
`qs ipc call` handlers.

## Subscribe

```bash
socat - "UNIX-CONNECT:${XDG_RUNTIME_DIR:-$HOME/.local/share}/quickshell-events.sock"
```

Or use any Unix-socket tool (`nc -U <path>`, a small Python script, ...).
`qs ipc call shell eventSocket` prints the exact path the running instance
uses. The path is stable across `shell reload`, so long-lived subscribers can
reconnect to the same path. A new subscriber receives `bus.ready` followed by
the retained backlog, then one line per event.

`qs ipc call shell events` returns the same backlog as a JSON array for
scripts that prefer polling.

## Format

Every line is one object. Fields other than `event` and `time` depend on the
event:

```json
{"event":"media.changed","time":1760000000000,"playing":true,"title":"...","artist":"...","identity":"...","hasPlayer":true}
```

`time` is a JavaScript millisecond timestamp.

## Events

| Event | Fields |
| --- | --- |
| `bus.ready` | `socket` — sent once when a subscriber connects |
| `shell.ready` | — emitted once when the shell starts |
| `media.changed` | `playing`, `title`, `artist`, `identity`, `hasPlayer` |
| `notifications.changed` | `count`, `toasts`, `unread` |
| `dnd.changed` | `active`, `timed`, `until` (ISO string or empty) |
| `panel.changed` | `panel` — open bar popout, empty when closed |
| `nightlight.changed` | `enabled`, `temperature` |
| `workspace.changed` | `id`, `name` |

Events describe what the shell last observed. They are not replayed on shell
restart beyond the in-memory backlog, and subscribers that connect late only
see that backlog plus later changes.

## Commands

Commands stay on the existing IPC targets. Toggles keep their names; query
verbs are separate so scripts can read state without changing it.

Query verbs declare a return type, so `qs ipc call` prints their value.
The toggles are untyped and stay silent.

| Command | Result |
| --- | --- |
| `qs ipc call shell state` | JSON: open panel and overlays, DND, unread and notification counts, media, workspace, night light, event socket |
| `qs ipc call shell panels` | JSON array of popout names accepted by `panel` |
| `qs ipc call shell panel <name>` | Open a popout; `true`, or `false` for an unknown name |
| `qs ipc call shell panel ""` | Close the open popout; `true` |
| `qs ipc call shell events` | JSON array of recent events |
| `qs ipc call shell eventSocket` | Path of the event socket |
| `qs ipc call shell actions` | JSON action names, labels and kinds |
| `qs ipc call shell action <name>` | Run a power or media action by name; `false` if unknown |
| `qs ipc call shell workspace <id>` | Focus a workspace |
| `qs ipc call shell workspaceCycle <±1>` | Move to the previous or next workspace |
| `qs ipc call shell osd <kind>` | Show an OSD: `volume`, `mic`, `brightness`; `false` for another kind |
| `qs ipc call shell dnd` | Toggle Do Not Disturb |
| `qs ipc call shell dndFor <minutes>` | Timed Do Not Disturb |
| `qs ipc call shell dndClear` | End manual and timed DND |
| `qs ipc call shell settingsPanel` | Toggle the settings window |
| `qs ipc call shell openSetting <page> <key>` | Open Settings on one catalog key; `false` for an unknown page |
| `qs ipc call shell launcher` | Toggle the launcher |
| `qs ipc call shell power` | Toggle the power menu |
| `qs ipc call shell wallpaper` | Toggle the wallpaper picker |
| `qs ipc call shell screenshot` | Toggle the screenshot menu |
| `qs ipc call shell capture <mode> <format> <quality> <delay>` | Capture immediately and print the saved path; empty output for an invalid mode or format |
| `qs ipc call shell nightlight` | Toggle night light |
| `qs ipc call shell reload` | Reload the shell configuration |
| `qs ipc call emoji toggle` | Toggle the emoji panel |
| `qs ipc call powermenu toggle` | Toggle the power menu |
| `qs ipc call screenshot toggle` | Toggle the screenshot menu |
| `qs ipc call media playPause` | Play or pause the current player |
| `qs ipc call media next` | Next track |
| `qs ipc call media previous` | Previous track |
| `qs ipc call media cycle` | Switch to the next MPRIS player |
| `qs ipc call notifications count` | Inbox size |
| `qs ipc call notifications list` | JSON inbox rows |
| `qs ipc call notifications dnd` | JSON DND state |
| `qs ipc call notifications dndFor <minutes>` | Timed DND |
| `qs ipc call notifications clear` | Dismiss every notification |

The overlay targets `launcher`, `wallpaper`, `screenshot`, `powermenu` and
`emoji` also expose a `toggle` alias; `shell` remains the canonical command
set for scripts.

### Capture options

`shell capture` takes its options per call instead of needing a second
command:

| Option | Values |
| --- | --- |
| `mode` | `full`, `window`, `select`, `region` |
| `format` | `png` or `jpeg` (`jpg` is accepted) |
| `quality` | `1`–`100`; JPEG only, ignored for PNG |
| `delay` | `0`–`30` seconds of countdown before the capture |

```bash
# Full-screen PNG, clipped to the focused monitor.
qs ipc call shell capture full png 90 0

# Active window as a small JPEG after a three second countdown.
file="$(qs ipc call shell capture window jpeg 40 3)"
```

The printed path is decided before the capture starts, so a script can watch
for the file to appear. Invalid modes or formats print nothing and do not
notify; an existing file at the same path is replaced. The screenshot menu
itself always saves PNG through the same script.

## Example: move a wallpaper when media starts

```bash
#!/usr/bin/env bash
socat - "UNIX-CONNECT:${XDG_RUNTIME_DIR:-$HOME/.local/share}/quickshell-events.sock" |
while IFS= read -r line; do
    case "$line" in
        *'"event":"media.changed"'*'"playing":true'*)
            # run a hook here
            ;;
    esac
done
```
