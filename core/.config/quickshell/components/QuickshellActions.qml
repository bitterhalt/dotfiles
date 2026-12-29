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
            command: "qs ipc call settings open",
            confirm: false,
            icon: "settings"
        },
        {
            category: "quickshell",
            label: "Translator",
            keyword: "transl",
            command: "qs ipc call translator open",
            confirm: false,
            icon: "gnome-translate"
        },
        {
            category: "quickshell",
            label: "Updates",
            keyword: "updates",
            command: "qs ipc call updates open",
            confirm: false,
            icon: "settings"
        },
        {
            category: "quickshell",
            label: "Weather",
            keyword: "weathr",
            command: "qs ipc call weather open",
            confirm: false,
            icon: "settings"
        },
        {
            category: "quickshell",
            label: "Clipboard",
            keyword: "clip",
            command: "qs ipc call clipboard open",
            confirm: false,
            icon: "edit-paste"
        },
        {
            category: "quickshell",
            label: "Notifications",
            keyword: "noti",
            command: "qs ipc call notificationCenter open",
            confirm: false,
            icon: "notifications"
        },
        {
            category: "quickshell",
            label: "Audio",
            keyword: "sound",
            command: "qs ipc call audio open",
            confirm: false,
            icon: "sound"
        },
        {
            category: "quickshell",
            label: "Bluetooth",
            keyword: "bt",
            command: "qs ipc call bluetooth open",
            confirm: false,
            icon: "bluetooth"
        },
        {
            category: "quickshell",
            label: "Network",
            keyword: "net",
            command: "qs ipc call network open",
            confirm: false,
            icon: "settings"
        },
        {
            category: "capture",
            label: "Screenshot Fullscreen",
            keyword: "scf",
            command: "wl-shot -f",
            confirm: false,
            icon: "camera"
        },
        {
            category: "capture",
            label: "Screenshot Region",
            keyword: "scr",
            command: "wl-shot -r",
            confirm: false,
            icon: "camera"
        },
        {
            category: "capture",
            label: "Screenshot Delay (5sec)",
            keyword: "sct",
            command: "wl-shot -t",
            confirm: false,
            icon: "camera"
        },
        {
            category: "capture",
            label: "Record Fullscreen",
            keyword: "recf",
            command: "qs ipc call recorder fullscreen",
            confirm: false,
            icon: "video"
        },
        {
            category: "capture",
            label: "Record Region",
            keyword: "recr",
            command: "qs ipc call recorder region",
            confirm: false,
            icon: "video"
        },
        {
            category: "capture",
            label: "Stop Recording",
            keyword: "recs",
            command: "qs ipc call recorder stop",
            confirm: false,
            icon: "stop"
        },
    ]
}
