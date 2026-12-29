import QtQuick

// Personal launcher commands. Add entries here; built-in shell commands live in
// components/QuickshellActions.qml. Each entry needs a category, label, keyword,
// and command. `confirm` is optional and defaults to true. Every entry needs an
// inline category field.
QtObject {
    readonly property var actions: [
        // CMD
        {
            category: "cmd",
            label: "Trash menu",
            keyword: "trash",
            command: "menu-trash",
            icon: "edittrash",
            confirm: false
        },
        {
            category: "cmd",
            label: "Set theme",
            keyword: "theme",
            command: "menu-theme",
            confirm: false
        },
        {
            category: "cmd",
            label: "mpv (resume)",
            keyword: "mpvr",
            command: "mpv --player-operation-mode=pseudo-gui --script-opts-append=resume=yes",
            icon: "mpv",
            confirm: false
        },
        {
            category: "cmd",
            label: "Reload Portals",
            keyword: "reload-portals",
            command: "reload-portals.sh",
            confirm: false
        },
        {
            category: "cmd",
            label: "glyph",
            keyword: "nerd",
            command: "menu-glyph",
            confirm: false
        },
        {
            category: "cmd",
            label: "Gif Recorder",
            keyword: "gif",
            command: "$TERMINAL --class gifrec -e gif-rec",
            icon: "image-gif",
            confirm: false
        },
        // CONFIGS
        {
            category: "cfg",
            label: "Niri Configs",
            keyword: "niri",
            command: "$TERMINAL sh -c 'cd ~/.config/niri/ && nvim *'",
            confirm: false
        },
        {
            category: "cfg",
            label: "Nvim Configs",
            keyword: "nvim",
            command: "$TERMINAL sh -c 'cd ~/.config/nvim && vopen .'",
            confirm: false
        },
        {
            category: "cfg",
            label: "Hellwal Configs",
            keyword: "hellwal",
            command: "$TERMINAL -e nvim ~/.config/hellwal/templates/*",
            confirm: false
        },
        {
            category: "cfg",
            label: "Quickshell Configs",
            keyword: "quickshell",
            command: "$TERMINAL sh -c 'cd ~/.config/quickshell && vopen .'",
            confirm: false
        },
        {
            category: "cfg",
            label: "Foot Configs",
            keyword: "terminal",
            command: "$TERMINAL sh -c 'cd ~/.config/foot && nvim *'",
            confirm: false
        },
        {
            category: "cfg",
            label: "Show Actions",
            keyword: "actions",
            command: "$TERMINAL -e nvim ~/.config/quickshell/launcher/UserActions.qml",
            confirm: false
        },
        // CONNECTIONS
        {
            category: "connect",
            label: "Bluetooth Off",
            keyword: "bt-off",
            command: "bluetoothctl power off",
            icon: "bluetooth-disabled",
            confirm: false
        },
        {
            category: "connect",
            label: "Bluetooth On",
            keyword: "bt-on",
            command: "bluetoothctl power on",
            icon: "bluetooth-active",
            confirm: false
        },
        {
            category: "connect",
            label: "Bluetooth Settings",
            keyword: "bts",
            command: "$TERMINAL --class bluetui -e bluetui",
            icon: "bluetooth",
            confirm: false
        },
        {
            category: "connect",
            label: "Wifi Settings",
            keyword: "wifi",
            command: "$TERMINAL --class impala -e impala",
            icon: "network-wireless",
            confirm: false
        },
        {
            category: "connect",
            label: "Network Manager",
            keyword: "net",
            command: "$TERMINAL -e nmtui",
            confirm: false
        },
        {
            category: "connect",
            label: "Network Toggle",
            keyword: "net-toggle",
            command: "network-toggle",
            icon: "reload",
            confirm: false
        },
        // SYSTEM
        {
            category: "sys",
            label: "Install Packages",
            keyword: "pkg",
            command: "$TERMINAL --app-id pacseek -e pacseek -m",
            confirm: false
        },
        {
            category: "sys",
            label: "Snapshots",
            keyword: "snap",
            command: "$TERMINAL --class snap-tui -e snapshot-tui",
            confirm: false
        },
        {
            category: "sys",
            label: "System maintenance",
            keyword: "clean",
            command: "$TERMINAL -e system-mainenance",
            confirm: false
        },
        // MEDIA
        {
            category: "media",
            label: "Play / Pause",
            keyword: "play",
            command: "playerctl play-pause",
            confirm: false,
            icon: "media-playback-playing"
        },
        {
            category: "media",
            label: "Next Track",
            keyword: "next",
            command: "playerctl next",
            confirm: false,
            icon: "media-skip-forward"
        },
        {
            category: "media",
            label: "Previous Track",
            keyword: "prev",
            command: "playerctl previous",
            confirm: false,
            icon: "media-skip-backward"
        },
        {
            category: "media",
            label: "Turn Volume Up",
            keyword: "volup",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05+ -l 1.0",
            confirm: false,
            icon: "audio-volume-high"
        },
        {
            category: "media",
            label: "Turn Volume Down",
            keyword: "voldown",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05-",
            confirm: false,
            icon: "audio-volume-low"
        },
        {
            category: "media",
            label: "Set Volume to 100%",
            keyword: "vol100",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 1.0 -l 1.0",
            confirm: false,
            icon: "audio-volume-high"
        },
        {
            category: "media",
            label: "Set Volume to 75%",
            keyword: "vol75",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.75",
            confirm: false,
            icon: "audio-volume-medium"
        },
        {
            category: "media",
            label: "Set Volume to 50%",
            keyword: "vol50",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.5",
            confirm: false,
            icon: "audio-volume-medium"
        },
        {
            category: "media",
            label: "Set Volume to 25%",
            keyword: "vol25",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.25",
            confirm: false,
            icon: "audio-volume-low"
        },
        {
            category: "media",
            label: "Set Volume to 0%",
            keyword: "vol0",
            command: "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0",
            confirm: false,
            icon: "audio-volume-muted"
        }
    ]
}
