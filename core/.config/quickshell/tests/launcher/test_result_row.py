"""Render the real result delegate with inert Quickshell icon integration."""
from pathlib import Path
import re
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_control_config, run_qml_tests

ROOT = Path(__file__).resolve().parents[2]


class LauncherResultRowTests(unittest.TestCase):
    def test_result_kinds_and_live_label_updates(self):
        with tempfile.TemporaryDirectory(prefix="launcher-row-") as directory:
            base = Path(directory)
            source = (ROOT / "launcher/LauncherResultRow.qml").read_text()
            source = "\n".join(line for line in source.splitlines()
                               if not line.startswith("import Quickshell"))
            (base / "LauncherResultRow.qml").write_text('import "."\n' + source)
            (base / "Dmenu.js").write_text((ROOT / "launcher/Dmenu.js").read_text())
            copy_control_config(base)
            launcher = (ROOT / "launcher/Launcher.qml").read_text()
            metrics = []
            for name in ("panelInset", "inputHeight", "contentSpacing", "rowHeight", "verticalGap", "dmenuChromeHeight", "availableDmenuRows", "maxVisibleRows", "cardHeight"):
                match = re.search(r"^    readonly property int " + name + r":[^\n]+", launcher, re.M)
                self.assertIsNotNone(match, name)
                metrics.append(match.group())
            centered = re.search(r"^    readonly property bool centered:[^\n]+", launcher, re.M)
            self.assertIsNotNone(centered, "centered")
            metrics.append(centered.group())
            (base / "LayoutMetrics.qml").write_text('''import QtQuick
import "Dmenu.js" as Dmenu
QtObject {
    required property var config
    property var targetScreen: null
    property int visibleRows: 7
''' + "\n".join(metrics) + "\n}\n")
            (base / "qmldir").write_text("singleton Quickshell 1.0 Quickshell.qml\n")
            (base / "Quickshell.qml").write_text(
                'pragma Singleton\nimport QtQuick\nQtObject { function iconPath(name, fallback) { return ""; } }'
            )
            (base / "IconImage.qml").write_text(
                'import QtQuick\nItem { property int implicitSize: 26; property url source: "" }'
            )
            (base / "tst_row.qml").write_text('''import QtQuick
import QtTest
import "."
Item {
    id: host
    ControlConfig { id: fixtureConfig }
    Component {
        id: rowComponent
        LauncherResultRow { config: fixtureConfig; entry: ({type: "application", text: "Test app", icon: ""}); width: 400; height: 36 }
    }
    Component { id: metricsComponent; LayoutMetrics { config: fixtureConfig } }
    TestCase {
        name: "LauncherResultRowView"
        function init() {
            fixtureConfig.launcherPlacement = "top";
        }
        function test_center_placement_ignores_popup_gap_for_rows() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const metrics = createTemporaryObject(metricsComponent, host);
            metrics.targetScreen = {height: 400};
            compare(metrics.centered, false);
            compare(metrics.verticalGap, fixtureConfig.popupGap);
            const topRows = metrics.availableDmenuRows;
            fixtureConfig.launcherPlacement = "center";
            compare(metrics.centered, true);
            compare(metrics.verticalGap, 0);
            verify(metrics.availableDmenuRows > topRows);
            metrics.visibleRows = metrics.availableDmenuRows;
            verify(metrics.cardHeight <= 400);
            verify(metrics.cardHeight + metrics.rowHeight > 400);
        }
        function test_card_spacing_and_dmenu_screen_fit() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const metrics = createTemporaryObject(metricsComponent, host);
            compare(metrics.panelInset, fixtureConfig.panelPadding);
            compare(metrics.rowHeight, 36);
            compare(metrics.inputHeight - metrics.panelInset, metrics.rowHeight);
            compare(metrics.contentSpacing, fixtureConfig.panelPadding);
            compare(metrics.cardHeight, metrics.dmenuChromeHeight + metrics.rowHeight * 7);
            compare(metrics.dmenuChromeHeight, metrics.inputHeight + metrics.contentSpacing + metrics.panelInset);
            metrics.visibleRows = 0;
            compare(metrics.cardHeight, metrics.inputHeight + metrics.panelInset);
            metrics.visibleRows = 7;
            metrics.targetScreen = {height: 400};
            metrics.visibleRows = metrics.availableDmenuRows;
            verify(metrics.cardHeight <= 400 - fixtureConfig.popupGap * 2);
            verify(metrics.cardHeight + metrics.rowHeight > 400 - fixtureConfig.popupGap * 2);
            metrics.targetScreen = {height: 40};
            compare(metrics.availableDmenuRows, 0);
        }
        function test_lines_setting_drives_max_visible_rows_within_screen() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const metrics = createTemporaryObject(metricsComponent, host);
            metrics.targetScreen = {height: 900};
            compare(metrics.maxVisibleRows, 7);
            fixtureConfig.launcherLines = 12;
            compare(metrics.maxVisibleRows, 12);
            metrics.targetScreen = {height: 400};
            verify(metrics.maxVisibleRows <= metrics.availableDmenuRows);
            verify(metrics.maxVisibleRows < 12);
            fixtureConfig.launcherLines = 7;
        }
        function test_result_kinds_data() {
            return ["application", "emoji", "file", "calculator", "dmenu"].map(type => ({tag: type, type: type}));
        }
        function test_result_kinds(data) {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const row = createTemporaryObject(rowComponent, host);
            row.entry = {type: data.type, text: "Synthetic result", icon: "", emoji: "🙂", subtitle: "Detail"};
            const title = findChild(row, "launcherResultTitle");
            const subtitle = findChild(row, "launcherResultSubtitle");
            compare(subtitle, null);
            compare(title.parent.x, fixtureConfig.panelPadding + (data.type === "dmenu" ? 0 : 26 + fixtureConfig.spacingControl));
            compare(title.parent.spacing, 0);
            verify(title.parent.implicitHeight <= row.height);
            verify(title.text.includes("Synthetic result"));
            row.selected = true;
            compare(title.color, fixtureConfig.fg);
            row.selected = false;
            compare(title.color, fixtureConfig.muted);
            compare(title.textFormat, data.type === "dmenu" ? Text.RichText : Text.AutoText);
        }
        function test_pin_mark_only_for_apps() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const row = createTemporaryObject(rowComponent, host);
            const pin = findChild(row, "launcherPinMark");
            row.entry = {type: "action", text: "[action] Sleep", icon: "", pinned: true};
            verify(!pin.visible);
            row.entry = {type: "application", text: "Test app", icon: "", pinned: true};
            verify(pin.visible);
            row.entry = {type: "application", text: "Test app", icon: "", pinned: false};
            verify(!pin.visible);
        }
        function test_number_shortcut_sits_before_pin() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const row = createTemporaryObject(rowComponent, host);
            const pin = findChild(row, "launcherPinMark");
            const tip = findChild(row, "launcherShortcutNumber");
            row.entry = {type: "application", text: "Test app", icon: "", pinned: true};
            row.numberShortcut = 3;
            verify(tip.visible);
            compare(tip.text, "3");
            waitForPolish(row);
            fuzzyCompare(tip.x + tip.width, pin.x - fixtureConfig.spacingControl, 0.5);
            row.entry = {type: "application", text: "Test app", icon: "", pinned: false};
            row.numberShortcut = 1;
            waitForPolish(row);
            verify(!pin.visible);
            fuzzyCompare(tip.x + tip.width, row.width - fixtureConfig.panelPadding, 0.5);
            row.numberShortcut = 0;
            verify(!tip.visible);
        }
    }
}
''')
            run_qml_tests(directory)


class LauncherPromptTests(unittest.TestCase):
    def test_mode_prefix_paints_above_the_search_field(self):
        source = (ROOT / "launcher/Launcher.qml").read_text()
        self.assertRegex(source, r"ShellTextField\s*\{\s*id:\s*searchInput")
        # Later siblings paint on top, so the prefix badge must follow the field.
        self.assertLess(source.index("id: searchInput"), source.index("id: modePrefix"))

    def test_center_margins_ignore_popup_gap(self):
        source = (ROOT / "launcher/Launcher.qml").read_text()
        match = re.search(r"margins\.top: ([^\n]+)", source)
        self.assertIsNotNone(match)
        centered, _, topGap = match.group(1).partition(" : ")
        self.assertIn("root.centered", centered)
        self.assertIn("root.cardHeight", centered)
        self.assertNotIn("popupGap", centered)
        self.assertIn("config.popupGap", topGap)
