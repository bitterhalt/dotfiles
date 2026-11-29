# IPC cheat sheet

```bash
qs ipc call <target> <call> [arguments]
```

## Popups and menus

| Target               | Calls                                                    | Effect                                  |
| -------------------- | -------------------------------------------------------- | --------------------------------------- |
| `audio`              | `toggle`, `open`, `close`                                | Audio menu                              |
| `bluetooth`          | `toggle`, `open`, `close`                                | Bluetooth menu                          |
| `clipboard`          | `toggle`, `open`, `close`, `refresh`, `copySelected`, `deleteSelected` | Clipboard picker |
| `network`            | `toggle`, `open`, `close`                                | Network menu                            |
| `notificationCenter` | `toggle`, `open`, `close`                                | Notification history                    |
| `powermenu`          | `toggle`, `open`, `close`                                | Power menu                              |
| `settings`           | `toggle`, `open`, `close`                                | Settings window                         |
| `translator`         | `toggle`, `open`, `close`                                | Translator                              |
| `updates`            | `toggle`, `open`, `close`                                | Package updates popup                   |
| `wallpaper`          | `toggle`, `open`, `close`                                | Wallpaper picker                        |
| `weather`            | `toggle`, `open`, `close`                                | Weather forecast                        |

## Launcher

| Call               | Effect                              |
| ------------------ | ----------------------------------- |
| `toggle`           | Open or close                       |
| `open`, `close`    | Open in Apps mode or close          |
| `apps`             | Apps mode                           |
| `emoji`            | Emoji mode                          |
| `files`, `search`  | File Search mode                    |
| `calculator`       | Apps mode with `=` typed            |
| `dmenuSession`     | Current dmenu session ID            |
| `dmenu ...`        | Internal dmenu runner call          |

## Bar and appearance

| Target  | Calls                     | Effect                                |
| ------- | ------------------------- | ------------------------------------- |
| `bar`   | `toggle`, `hide`, `show`, `isVisible` | Bar visibility             |
| `bg`    | `reload`                  | Reload wallpaper                      |
| `theme` | `refresh`, `usingHellwal` | Regenerate palette or query source    |

## Session and hardware

| Target          | Calls                                                         | Effect                              |
| --------------- | ------------------------------------------------------------- | ----------------------------------- |
| `drives`        | `status`, `refresh`, `mount <path>`, `unmount <path>`, `poweroff <path>`, `open <path>` | Removable drives. Actions return `ok` or `error`. |
| `idle`          | `toggle`, `isDisabled`, `settings`                            | Idle handling                       |
| `lock`          | `lock`                                                        | Lock the session                    |
| `locker`        | `isSecure`                                                    | Lock screen state                   |
| `notifications` | `toggleDnd`, `enableDnd`, `disableDnd`, `isDnd`, `clear`, `count` | Do Not Disturb and history      |
| `power`         | `suspend`, `exit`, `reboot`, `shutdown`                       | Power actions                       |
| `recorder`      | `fullscreen`, `region`, `stop`, `isRecording`                 | Screen recording                    |
| `volume`        | `up`, `down`, `mute`                                          | Output volume and OSD               |

# Launcher guide

Open with `Mod+D` or `qs ipc call launcher toggle`. Typing filters the current mode, and `Esc` closes it.

## Modes

| Mode  | Shortcut | Searches                               |
| ----- | -------- | -------------------------------------- |
| Apps  | `Ctrl+A` | Applications and quick actions         |
| Emoji | `Ctrl+E` | Emoji by name                          |
| Files | `Ctrl+S` | Local files                            |

`Ctrl+←` and `Ctrl+→` cycle modes.

## Navigation

`Up` and `Down` move the selection. `Tab` and `Shift+Tab` do the same. `PageUp` and `PageDown` jump a page, `Ctrl+J` and `Ctrl+K` move down and up, and `Enter` activates.

The first seven application rows show a number. `Ctrl+1` through `Ctrl+7` launch the matching app.

## Apps

An empty query lists pinned apps, then recent apps, then the rest alphabetically. Search matches names, generic names, IDs, keywords and comments.

`Ctrl+P` pins or unpins the selected app. Pins live in `~/.local/share/quickshell-launcher-pins.json`. Commands cannot be pinned.

Type `=1+2` for an explicit calculation or plain math like `12*8`. `Enter` copies the result.

## Quick actions

Type `:` to list commands. Narrow by category with `:quickshell` or `:misc`, then filter with text such as `:misc notif`.

Built-in actions live in `components/QuickshellActions.qml`, personal ones in `launcher/UserActions.qml`. Actions with `confirm: true` ask Yes or No first.

## File search

Needs at least two characters. `fd` searches `~/.config`, `~/Documents`, `~/.local/bin` and `/etc`. Text files open in your editor, other files through `xdg-open`.

## Emoji

Type a name and press `Enter` to copy the selected emoji.

## Dmenu

`launcher/dmenu-runner` supports `-p` or `--prompt`, `-l <number>` or `--lines <number>`, `--minimal-lines`, and `--index`.

```bash
printf '%s\n' Search 'New Note' TODO Delete | ~/.config/quickshell/launcher/dmenu-runner -p "Notes" -l 4 --minimal-lines
```
