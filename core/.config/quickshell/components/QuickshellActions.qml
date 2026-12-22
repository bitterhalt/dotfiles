import QtQuick

// Built-in actions for the shell's own graphical commands. Kept separate from
// the user's launcher/UserActions.qml so other menus and widgets can reuse them.
QtObject {
    readonly property var actions: [
        {
            category: "power",
            label: "Reboot",
            keyword: "boot",
            command: "qs ipc call power reboot",
            confirm: true,
            icon: "system-reboot"
        },
        {
            category: "power",
            label: "Shut down",
            keyword: "off",
            command: "qs ipc call power shutdown",
            confirm: true,
            icon: "system-shutdown"
        },
        {
            category: "power",
            label: "zZz",
            keyword: "sleep",
            command: "qs ipc call power suspend",
            confirm: false,
            icon: "system-suspend"
        },
        {
            category: "power",
            label: "Exit",
            keyword: "out",
            command: "qs ipc call power exit",
            confirm: true,
            icon: "system-log-out"
        },
        {
            category: "power",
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
            category: "screenshot",
            label: "Screenshot Fullscreen",
            keyword: "scf",
            command: "wl-shot -f",
            confirm: false,
            icon: "camera"
        },
        {
            category: "screenshot",
            label: "Screenshot Region",
            keyword: "scr",
            command: "wl-shot -r",
            confirm: false,
            icon: "camera"
        },
        {
            category: "screenshot",
            label: "Screenshot Delay (5sec)",
            keyword: "sct",
            command: "wl-shot -t",
            confirm: false,
            icon: "camera"
        },
        {
            category: "record",
            label: "Record Fullscreen",
            keyword: "recf",
            command: "qs ipc call recorder fullscreen",
            confirm: false,
            icon: "record"
        },
        {
            category: "record",
            label: "Record Region",
            keyword: "recr",
            command: "qs ipc call recorder region",
            confirm: false,
            icon: "region"
        },
        {
            category: "record",
            label: "Stop Recording",
            keyword: "recs",
            command: "qs ipc call recorder stop",
            confirm: false,
            icon: "stop"
        }
    ]
}
