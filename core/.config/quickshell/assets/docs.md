# Slimshell

Slimshell runs inside a Niri session you already have up and running. Your compositor config stays exactly as it is.

## 1. Install dependencies

Grab these from your distro's package manager:

- Niri plus a current Qt 6 build of [Quickshell](https://quickshell.org/docs/guide/install-setup/), with its Wayland, PipeWire, Networking, Bluetooth, UPower, Polkit and PAM modules.
- PipeWire, NetworkManager, BlueZ, UPower and polkit, and make sure those services are actually running.
- Symbols Nerd Font Mono for the icons, plus whatever text font you like.
- Git, for cloning the repo.
- `dbus-monitor`, which ships with D-Bus. Clocks refresh right after resume because of it.

Only install the extras for features you'll use:

| Feature                    | Dependencies                                                              |
| -------------------------- | ------------------------------------------------------------------------- |
| Clipboard history          | `cliphist`, `wl-clipboard`                                                |
| File search                | `fd`; file opening also uses `file`, `xdg-open`, a terminal and an editor |
| Administrator file editing | `sudo` with permission to use `sudoedit`                                  |
| Calculator                 | `qalc`, `wl-copy`                                                         |
| Emoji                      | An emoji list, described below; `wl-copy` to copy selections              |
| Audio card profiles        | `pactl` and PipeWire's PulseAudio compatibility service                   |
| Removable drives           | `udisks2` (`udisksctl`) and `lsblk`; `xdg-open` to open mountpoints       |
| Screen recording           | `gpu-screen-recorder`, `notify-send`                                      |
| Wallpaper helper           | Python 3, ImageMagick (`magick`), `awww`; Hellwal for generated colors    |
| Translation                | Python 3, `wl-copy`, and a DeepL API key                                  |
| Locking and suspension     | Linux-PAM, Bash and systemd/logind; see the lock-screen check below       |

`notify-send` comes from a package called `libnotify` on most distros. Some rename `fd`, but Slimshell looks for `fd` on `PATH`. Menus launch `$TERMINAL` and commands go through a shell, so set `TERMINAL` and `EDITOR` in whatever starts the shell. Leave them unset and file search uses `foot` and `nvim`.

## 2. Install the configuration

Back up any existing `~/.config/quickshell` before you start. Then clone the dotfiles and link the shell in:

```sh
mkdir -p ~/.config
git clone https://github.com/bitterhalt/dotfiles.git ~/dotfiles
ln -sfT ~/dotfiles/core/.config/quickshell ~/.config/quickshell
```

Keep that `~/.config/quickshell` path: several helpers hard-code it. If you put the shell somewhere else, adjust the link accordingly.

Appearance and behavior live in the Settings menu (`qs ipc call settings open`). The optional launcher actions in `launcher/UserActions.qml` cover local tools like `sup`, `vopen`, and `tmux-sysmon.sh`. Some of those entries point at personal scripts from my [dotfiles](https://github.com/bitterhalt/dotfiles), so look them over and swap out anything you don't want. None of this touches your own dmenu scripts.

## 3. Try it in your Niri session

Stop Mako, Dunst, or whatever notification daemon you're running, and don't start a second polkit agent. If you're replacing an old bar, turn off its autostart too.

```sh
slim-runner.py -n --no-detailed-logs
```

Leave the terminal open so you can see errors. Ctrl+C stops the foreground instance.

### Check the lock screen

Open a second terminal while Slimshell is still running:

```sh
qs ipc call lock lock
```

Make sure you can unlock again before you trust automatic locking or suspension. The bundled `lock/pam/quickshell-lock` policy uses `pam_unix` and `pam_faillock`. Adapt it if your distro does authentication differently, and keep another way into your session while you test.

Automatic locking, monitor power-off and suspension are on the Idle page of the Settings menu (`qs ipc call idle settings`). A timeout of `0` turns that action off.

## 4. Add Niri startup and keybindings

Drop this into your Niri config, folding the bindings into your existing `binds` block:

```kdl
spawn-sh-at-startup "qs -n --no-detailed-logs"

binds {
    Mod+Space { spawn-sh "qs ipc call launcher toggle"; }
    Mod+V { spawn-sh "qs ipc call clipboard toggle"; }
    Mod+N { spawn-sh "qs ipc call notificationCenter toggle"; }
    Mod+Shift+L { spawn-sh "qs ipc call lock lock"; }
    XF86AudioRaiseVolume { spawn-sh "qs ipc call volume up"; }
    XF86AudioLowerVolume { spawn-sh "qs ipc call volume down"; }
    XF86AudioMute { spawn-sh "qs ipc call volume mute"; }
}
```

Startup takes effect on your next session. Don't launch a second copy if one is already up. The [IPC cheat sheet](#ipc-cheat-sheet) below lists the other calls.

## 5. Set up optional features

### Settings

`qs ipc call settings open` brings up the Settings menu, and there's a Settings launcher action too. It is one scrolling list with a bar for each of Appearance, Audio, Bar, Bluetooth, Idle, Launcher, Notifications and Theming; click a bar, or press Enter or Space on it, to open or close that section. Every section starts closed; a closed bar shows its number, and pressing 1-9 opens or closes it. Ctrl+A opens every section, or closes them all when they are all open. Esc closes the window. Tab and Up/Down walk the controls, Left/Right step a value, and Ctrl+J/K jump between sections.

Your choices land in `~/.local/share/quickshell-config.json`, and Slimshell reloads that file when you edit it. Invalid values get replaced with safe defaults, and a malformed JSON file leaves your previous settings alone. No file yet means the built-in defaults apply. `quickshell-settings.json` holds idle timeouts, workspace layout, bar visibility and the Theming color options. In the Theming section, the Bar opacity and OSD opacity settings save immediately. Idle and the color controls need Apply (Ctrl+Enter), and applying colors rebuilds them from the current wallpaper.

A status line under the list carries errors and save confirmations. Power actions sit in the launcher.

### Clipboard history

Slimshell shows clipboard history but doesn't collect it. If you have no clipboard watchers yet, add these to Niri's startup entries:

```kdl
spawn-at-startup "wl-paste" "--type" "text" "--watch" "cliphist" "store"
spawn-at-startup "wl-paste" "--type" "image" "--watch" "cliphist" "store"
```

### Wallpaper and colors

`swayimg ~/Pictures/wallpaper` opens the directory, and pressing `b` sets the selected image as the wallpaper. The helper updates the desktop and a blurred `overview` copy for niri, so it needs two awww daemons. `awww.sh` starts both:

```kdl
spawn-sh-at-startup "awww.sh"

layer-rule {
    match namespace="overview"
    place-within-backdrop true
}
```

Generated wallpaper and lock-screen images end up in `~/.local/share/wall`. Until Hellwal writes `~/.cache/hellwal/colors.css`, the shell uses its fallback palette. The Hellwal mode, offsets, grayscale and fixed background live under Settings → Theming, along with the Bar and OSD opacity settings.

### Emoji

The bundled UTF-8 list is `components/emoji/emoji.txt`. One emoji per line, then its search description:

```text
🐀 rat
😀 grinning face
```

### Translation

Set `DEEPL_API` in the environment before you launch Slimshell. Keep the key out of this repo and out of your commits.

### Weather

Hover the clock and click the weather to see the forecast. F5 refreshes it. Open Settings and find the Weather section to set the location by hand. Flip "Use environment values" off and type a city into the Location field. The helper geocodes it through Open-Meteo and fetches fresh conditions right away.

Leave that toggle on to keep using the shell's environment. `WEATHER_LOCATION` sets a city; `WEATHER_LAT` and `WEATHER_LON` with an optional `WEATHER_NAME` set exact coordinates. With nothing set, the helper falls back to rough IP geolocation. Conditions are cached for an hour.

### Launcher actions

The shell's own graphical commands are built in, under the `quickshell` category with the `settings` icon. That covers power actions, lock screen, settings, updates and screen recording. You'll find their definitions in `components/QuickshellActions.qml`, kept apart from personal commands so other menus can share the list. Type `:quickshell` to see them.

Personal commands go in `launcher/UserActions.qml` as a QML list. Every entry needs a `category`, a `label`, a `keyword` and a `command`. `confirm` is optional and defaults to `true`:

```qml
import QtQuick

QtObject {
    readonly property var actions: [
        {
            category: "misc",
            label: "Notification test",
            keyword: "notify",
            command: "notify-send hello",
            confirm: false
        }
    ]
}
```

Quickshell watches QML sources, so edits reload on their own. Since this is QML and not JSON, comments and trailing commas are fine, and a syntax error shows up in the QML logs instead of silently keeping the old list.

Type the keyword or part of the label to find an action. In a category view actions show as `[action] <category>: <label>`, and personal commands get the `utilities-terminal` icon while built-ins use `settings`. A `confirm: true` entry asks Yes/No first. Type `:` to list everything, `:misc` for that personal category, or `:misc notif` to filter inside it. Commands cannot be pinned, and they go through the shell, so only add ones you trust.

While Slimshell is running, scripts can call `~/.config/quickshell/launcher/dmenu-runner`. The [Dmenu](#dmenu) section below shows how.

### Updates

Updates opens from its built-in launcher action in the `quickshell` category, or with `qs ipc call updates toggle`. Nothing polls in the background. The first open in a session runs a package check, later opens reuse the cached report, and **Refresh** (`r`) checks again. Long reports cap at three quarters of the screen and scroll with the wheel, Up/Down, PageUp/PageDown or Home/End. A thin bar on the right shows where you are.

Checks cover `pacman` (plus `checkupdates` when installed) and AUR through `yay` or `paru`, along with `apt`, `dnf`, `flatpak`, `snap` and `pipx` when those tools are present. **Upgrade** (`u`) runs `updates/upgrade.sh` in your terminal, upgrading whatever managers are installed and leaving prompts visible.

## IPC cheat sheet

```bash
qs ipc call <target> <call> [arguments]
```

### Popups and menus

| Target               | Calls                                                                  | Effect                |
| -------------------- | ---------------------------------------------------------------------- | --------------------- |
| `audio`              | `toggle`, `open`, `close`                                              | Audio menu            |
| `bluetooth`          | `toggle`, `open`, `close`                                              | Bluetooth menu        |
| `clipboard`          | `toggle`, `open`, `close`, `refresh`, `copySelected`, `deleteSelected` | Clipboard picker      |
| `network`            | `toggle`, `open`, `close`                                              | Network menu          |
| `notificationCenter` | `toggle`, `open`, `close`                                              | Notification history  |
| `settings`           | `toggle`, `open`, `close`                                              | Settings window       |
| `translator`         | `toggle`, `open`, `close`                                              | Translator            |
| `updates`            | `toggle`, `open`, `close`                                              | Package updates popup |
| `weather`            | `toggle`, `open`, `close`                                              | Weather forecast      |

### Launcher

| Call              | Effect                     |
| ----------------- | -------------------------- |
| `toggle`          | Open or close              |
| `open`, `close`   | Open in Apps mode or close |
| `apps`            | Apps mode                  |
| `emoji`           | Emoji mode                 |
| `files`, `search` | File Search mode           |
| `calculator`      | Apps mode with `=` typed   |
| `dmenuSession`    | Current dmenu session ID   |
| `dmenu ...`       | Internal dmenu runner call |

### Bar and appearance

| Target  | Calls                                 | Effect                             |
| ------- | ------------------------------------- | ---------------------------------- |
| `bar`   | `toggle`, `hide`, `show`, `isVisible` | Bar visibility                     |
| `bg`    | `reload`                              | Reload wallpaper                   |
| `theme` | `refresh`, `usingHellwal`             | Regenerate palette or query source |

### Session and hardware

| Target          | Calls                                                                                   | Effect                                            |
| --------------- | --------------------------------------------------------------------------------------- | ------------------------------------------------- |
| `drives`        | `status`, `refresh`, `mount <path>`, `unmount <path>`, `poweroff <path>`, `open <path>` | Removable drives. Actions return `ok` or `error`. |
| `idle`          | `toggle`, `isDisabled`, `settings`                                                      | Idle handling                                     |
| `lock`          | `lock`                                                                                  | Lock the session                                  |
| `locker`        | `isSecure`                                                                              | Lock screen state                                 |
| `notifications` | `toggleDnd`, `enableDnd`, `disableDnd`, `isDnd`, `clear`, `count`                       | Do Not Disturb and history                        |
| `power`         | `suspend`, `exit`, `reboot`, `shutdown`                                                 | Power actions                                     |
| `recorder`      | `fullscreen`, `region`, `stop`, `isRecording`                                           | Screen recording                                  |
| `volume`        | `up`, `down`, `mute`                                                                    | Output volume and OSD                             |

## Launcher guide

Open with `Mod+D` or `qs ipc call launcher toggle`. Typing filters the current mode, and `Esc` closes it.

### Modes

| Mode  | Shortcut | Searches                       |
| ----- | -------- | ------------------------------ |
| Apps  | `Ctrl+A` | Applications and quick actions |
| Emoji | `Ctrl+E` | Emoji by name                  |
| Files | `Ctrl+S` | Local files                    |

`Ctrl+←` and `Ctrl+→` cycle modes.

### Navigation

`Up` and `Down` move the selection. `Tab` and `Shift+Tab` do the same. `PageUp` and `PageDown` jump a page, `Ctrl+J` and `Ctrl+K` move down and up, and `Enter` activates.

The first seven application rows show a number. `Ctrl+1` through `Ctrl+7` launch the matching app.

### Apps

An empty query lists pinned apps, then recent apps, then the rest alphabetically. Search matches names, generic names, IDs, keywords and comments.

`Ctrl+P` pins or unpins the selected app. Pins live in `~/.local/share/quickshell-launcher-pins.json`. Commands cannot be pinned.

Type `=1+2` for an explicit calculation or plain math like `12*8`. `Enter` copies the result.

### Quick actions

Type `:` to list commands. Narrow by category with `:quickshell` or `:misc`, then filter with text such as `:misc notif`. [Launcher actions](#launcher-actions) above covers adding your own commands.

### File search

Needs at least two characters. `fd` searches `~/.config`, `~/Documents`, `~/.local/bin` and `/etc`. Text files open in your editor, other files through `xdg-open`.

### Emoji mode

Type a name and press `Enter` to copy the selected emoji.

### Dmenu

`launcher/dmenu-runner` supports `-p` or `--prompt`, `-l <number>` or `--lines <number>`, `--minimal-lines`, and `--index`.

```bash
printf '%s\n' Search 'New Note' TODO Delete | ~/.config/quickshell/launcher/dmenu-runner -p "Notes" -l 4 --minimal-lines
```

## Updating and troubleshooting

Update with `git -C ~/.config/quickshell pull --ff-only`. Commit or stash local changes first, since Git won't overwrite conflicting work.

If startup breaks, stop the running instance and rerun the foreground command from step 3. A missing QML module means your Quickshell build is too old or missing an integration. Missing icons usually means you skipped the Nerd Font.
