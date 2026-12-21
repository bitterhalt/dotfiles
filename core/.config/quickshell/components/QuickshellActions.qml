import QtQuick

// Built-in actions for the shell's own graphical commands. Kept separate from
// the user's launcher/UserActions.qml so other menus and widgets can reuse them.
QtObject {
    readonly property var actions: [
        {
            category: "pwr",
            label: "Reboot",
            keyword: "boot",
            command: "qs ipc call power reboot",
            confirm: true,
            icon: "system-reboot"
        },
        {
            category: "pwr",
            label: "Shut down",
            keyword: "off",
            command: "qs ipc call power shutdown",
            confirm: true,
            icon: "system-shutdown"
        },
        {
            category: "pwr",
            label: "zZz",
            keyword: "sleep",
            command: "qs ipc call power suspend",
            confirm: false,
            icon: "system-suspend"
        },
        {
            category: "pwr",
            label: "Exit",
            keyword: "out",
            command: "qs ipc call power exit",
            confirm: true,
            icon: "system-log-out"
        },
        {
            category: "pwr",
            label: "Lock Screen",
            keyword: "lock",
            command: "qs ipc call lock lock",
            confirm: false,
            icon: "system-lock-screen"
        },
        {
            category: "quickshell",
            label: "Settings (GUI)",
            keyword: "settings",
            command: "qs ipc call settings toggle",
            confirm: false,
            icon: "settings"
        },
        {
            category: "quickshell",
            label: "Updates",
            keyword: "updates",
            command: "qs ipc call updates toggle",
            confirm: false,
            icon: "settings"
        },
        {
            category: "quickshell",
            label: "Record Fullscreen",
            keyword: "rec",
            command: "qs ipc call recorder fullscreen",
            confirm: false,
            icon: "record"
        },
        {
            category: "quickshell",
            label: "Record Region",
            keyword: "recregion",
            command: "qs ipc call recorder region",
            confirm: false,
            icon: "region"
        },
        {
            category: "quickshell",
            label: "Stop Recording",
            keyword: "recstop",
            command: "qs ipc call recorder stop",
            confirm: false,
            icon: "stop"
        }
    ]
}
