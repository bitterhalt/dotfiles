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
            label: "Run Hellwal",
            keyword: "hw",
            command: "hellwal -i ~/.local/share/wall/wallpaper.png --comfort-mode --dark-offset 0.20",
            confirm: false
        },
        {
            category: "cmd",
            label: "mpv (resume)",
            keyword: "mpvr",
            command: "mpv --player-operation-mode=pseudo-gui --script-opts-append=resume=yes",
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
            confirm: false
        },
        // SETTINGS
        {
            category: "settings",
            label: "Niri Settings",
            keyword: "niri",
            command: "$TERMINAL sh -c 'cd ~/.config/niri/ && nvim *'",
            confirm: false
        },
        {
            category: "settings",
            label: "Nvim Setting",
            keyword: "nvim",
            command: "$TERMINAL sh -c 'cd ~/.config/nvim && vopen .'",
            confirm: false
        },
        {
            category: "settings",
            label: "Hellwal Settings",
            keyword: "hellwal",
            command: "$TERMINAL -e nvim ~/.config/hellwal/templates/*",
            confirm: false
        },
        {
            category: "settings",
            label: "Quickshell Settings",
            keyword: "quickshell",
            command: "$TERMINAL sh -c 'cd ~/.config/quickshell && vopen .'",
            confirm: false
        },
        {
            category: "settings",
            label: "Foot setting",
            keyword: "terminal",
            command: "$TERMINAL sh -c 'cd ~/.config/foot && nvim *'",
            confirm: false
        },
        {
            category: "settings",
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
            confirm: false
        },
        {
            category: "connect",
            label: "Bluetooth On",
            keyword: "bt-on",
            command: "bluetoothctl power on",
            confirm: false
        },
        {
            category: "connect",
            label: "Bluetooth Settings",
            keyword: "bt",
            command: "$TERMINAL --class bluetui -e bluetui",
            confirm: false
        },
        {
            category: "connect",
            label: "Wifi Settings",
            keyword: "wifi",
            command: "$TERMINAL --class impala -e impala",
            confirm: false
        },
        {
            category: "connect",
            label: "Network Manager",
            keyword: "net",
            command: "$TERMINAL -e nmtui",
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
            label: "Update System",
            keyword: "sup",
            command: "$TERMINAL --class pop-upgrade -e sup",
            confirm: false
        },
        {
            category: "sys",
            label: "System maintenance",
            keyword: "clean",
            command: "$TERMINAL -e system-mainenance",
            confirm: false
        },
    ]
}
