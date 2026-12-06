import QtQuick
import QtTest
import "../../launcher/ModeIcons.js" as ModeIcons

TestCase {
    name: "LauncherModeIcons"

    function test_mode_icons_data() {
        return [
            {
                tag: "apps",
                mode: "apps",
                icon: "󰵆"
            },
            {
                tag: "emoji",
                mode: "emoji",
                icon: ""
            },
            {
                tag: "files",
                mode: "files",
                icon: "󰱼"
            }
        ];
    }

    function test_mode_icons(data) {
        compare(ModeIcons.icon(data.mode), data.icon);
    }

    function test_unknown_mode_has_no_prefix() {
        compare(ModeIcons.icon("dmenu"), "");
        compare(ModeIcons.icon(""), "");
        compare(ModeIcons.icon(null), "");
    }
}
