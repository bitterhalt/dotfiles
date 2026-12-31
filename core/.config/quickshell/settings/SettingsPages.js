.pragma library

// Section metadata for the settings window: header labels, which sections are
// saved with Apply (`custom` / `staged`), and the rows each section draws.
// Values are read and written by SettingsMenu.valueOf()/save().
var sections = [
    {
        id: "appearance",
        label: "Appearance",
        rows: [
            {
                kind: "stepper",
                name: "fontScale",
                label: "Font scale",
                step: 0.1,
                decimals: 1
            },
            {
                kind: "stepper",
                name: "iconScale",
                label: "Icon scale",
                step: 0.1,
                decimals: 1
            },
            {
                kind: "toggle",
                name: "popupAnimations",
                label: "Animations"
            },
            {
                kind: "stepper",
                name: "popupGap",
                label: "Popup gap",
                step: 2,
                suffix: " px"
            },
            {
                kind: "stepper",
                name: "popupRadius",
                label: "Popup radius",
                suffix: " px"
            }
        ]
    },
    {
        id: "audio",
        label: "Audio",
        rows: [
            {
                kind: "stepper",
                name: "maxVolume",
                label: "Max volume",
                step: 0.05,
                factor: 100,
                suffix: "%"
            }
        ]
    },
    {
        id: "bar",
        label: "Bar",
        rows: [
            {
                kind: "choice",
                name: "barVisible",
                label: "Visibility",
                options: [
                    {
                        value: true,
                        label: "Shown"
                    },
                    {
                        value: false,
                        label: "Hidden"
                    }
                ]
            },
            {
                kind: "choice",
                name: "workspaceLayout",
                label: "Workspace layout",
                options: [
                    {
                        value: "dots",
                        label: "Dots"
                    },
                    {
                        value: "minimal",
                        label: "Minimal"
                    }
                ]
            },
            {
                kind: "choice",
                name: "barHeight",
                label: "Height",
                options: [
                    {
                        value: 28,
                        label: "Small"
                    },
                    {
                        value: 32,
                        label: "Medium"
                    },
                    {
                        value: 36,
                        label: "Large"
                    }
                ]
            },
            {
                kind: "toggle",
                name: "showTray",
                label: "Show tray"
            },
            {
                kind: "text",
                name: "clockFormat",
                label: "Clock format"
            },
            {
                kind: "text",
                name: "clockAlternativeFormat",
                label: "Alternative format"
            }
        ]
    },
    {
        id: "weather",
        label: "Weather",
        rows: [
            {
                kind: "toggle",
                name: "weatherUseEnv",
                label: "Use environment values"
            },
            {
                kind: "text",
                name: "weatherLocation",
                label: "Location",
                fieldWidth: 100,
                when: {
                    name: "weatherUseEnv",
                    value: false
                }
            }
        ]
    },
    {
        id: "bluetooth",
        label: "Bluetooth",
        rows: [
            {
                kind: "stepper",
                name: "bluetoothBatteryWarningPercent",
                label: "Battery warning",
                step: 5,
                suffix: "%"
            },
            {
                kind: "stepper",
                name: "bluetoothBatteryCriticalPercent",
                label: "Battery critical",
                step: 5,
                suffix: "%"
            },
            {
                kind: "stepper",
                name: "bluetoothBatteryRearmMargin",
                label: "Re-arm margin",
                step: 5,
                suffix: "%"
            }
        ]
    },
    {
        id: "idle",
        label: "Idle",
        custom: true,
        rows: []
    },
    {
        id: "launcher",
        label: "Launcher",
        rows: [
            {
                kind: "toggle",
                name: "launcherEnabled",
                label: "Launcher enabled"
            },
            {
                kind: "choice",
                name: "launcherPlacement",
                label: "Placement",
                options: [
                    {
                        value: "top",
                        label: "Top"
                    },
                    {
                        value: "center",
                        label: "Center"
                    }
                ]
            },
            {
                kind: "integer",
                name: "launcherLines",
                label: "Lines"
            }
        ]
    },
    {
        id: "notifications",
        label: "Notifications",
        rows: [
            {
                kind: "integer",
                name: "notificationHistoryLimit",
                label: "History limit"
            },
            {
                kind: "list",
                name: "notificationHistoryExcludedApps",
                label: "Excluded apps"
            }
        ]
    },
    {
        id: "theming",
        label: "Theming",
        staged: true,
        rows: [
            {
                kind: "choice",
                name: "hellwalMode",
                label: "Mode",
                options: [
                    {
                        value: "dark",
                        label: "Dark"
                    },
                    {
                        value: "light",
                        label: "Light"
                    }
                ]
            },
            {
                kind: "choice",
                name: "hellwalBackgroundMode",
                label: "Background",
                options: [
                    {
                        value: "dynamic",
                        label: "Auto"
                    },
                    {
                        value: "fixed",
                        label: "Fixed"
                    }
                ]
            },
            {
                kind: "text",
                name: "hellwalBackgroundColor",
                label: "Fixed color",
                when: {
                    name: "hellwalBackgroundMode",
                    value: "fixed"
                }
            },
            {
                kind: "stepper",
                name: "hellwalDarkOffset",
                label: "Dark offset",
                from: 0,
                to: 1,
                step: 0.05,
                decimals: 2
            },
            {
                kind: "stepper",
                name: "hellwalBrightOffset",
                label: "Bright offset",
                from: 0,
                to: 1,
                step: 0.05,
                decimals: 2
            },
            {
                kind: "stepper",
                name: "hellwalGrayScale",
                label: "Grayscale",
                from: 0,
                to: 1,
                step: 0.05,
                decimals: 2
            },
            {
                kind: "stepper",
                name: "barOpacity",
                label: "Bar opacity",
                live: true,
                step: 0.05,
                decimals: 2
            },
            {
                kind: "stepper",
                name: "osdOpacity",
                label: "OSD opacity",
                live: true,
                step: 0.05,
                decimals: 2
            }
        ]
    }
];
