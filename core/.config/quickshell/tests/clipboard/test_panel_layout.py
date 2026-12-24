"""Render the real clipboard panel with inert processes and offscreen windows."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_control_config, run_qml_tests

ROOT = Path(__file__).resolve().parents[2]


class ClipboardLayoutTests(unittest.TestCase):
    def test_panel_spacing_and_border_insets(self):
        with tempfile.TemporaryDirectory(prefix="clipboard-layout-") as directory:
            base = Path(directory)
            source = (ROOT / "clipboard/ClipboardPanel.qml").read_text()
            source = "\n".join(line for line in source.splitlines()
                               if not line.startswith("import Quickshell")
                               and line != 'import "../components"'
                               and not line.strip().startswith("WlrLayershell."))
            (base / "ClipboardPanel.qml").write_text('import "."\n' + source)
            for name in ("ClipboardPreview.qml", "ClipboardHistoryRow.qml"):
                (base / name).write_text((ROOT / "clipboard" / name).read_text())
            (base / "PanelSeparator.qml").write_text((ROOT / "components/PanelSeparator.qml").read_text())
            (base / "PopupMotion.qml").write_text((ROOT / "components/PopupMotion.qml").read_text())
            (base / "ShellTextField.qml").write_text((ROOT / "components/ShellTextField.qml").read_text())
            copy_control_config(base)
            (base / "qmldir").write_text("singleton Quickshell 1.0 Quickshell.qml\n")
            doubles = {
                "Quickshell": '''pragma Singleton
import QtQuick
QtObject {
    property int processId: 42
    property var detached: []
    function env(name) { return "/synthetic-runtime"; }
    function execDetached(command) { detached = detached.concat([command]); }
}''',
                "PanelWindow": '''import QtQuick
Window {
    property bool focusable: true
    property real exclusiveZone: 0
    property PanelAnchors anchors: PanelAnchors {}
    width: 1000
    height: 700
}''',
                "PanelAnchors": '''import QtQuick
QtObject {
    property bool top: false
    property bool bottom: false
    property bool left: false
    property bool right: false
}''',
                "Process": '''import QtQuick
Item {
    property var command: []
    property bool running: false
    property QtObject stdout: null
    signal exited(int exitCode, int exitStatus)
    function signal(number) {}
}''',
                "StdioCollector": '''import QtQuick
QtObject {
    property string text: ""
    signal streamFinished
}''',
            }
            for name, contents in doubles.items():
                (base / f"{name}.qml").write_text(contents)
            (base / "tst_layout.qml").write_text('''import QtQuick
import QtTest
import "."
Item {
    id: host
    ControlConfig { id: fixtureConfig }
    Component { id: panelComponent; ClipboardPanel { config: fixtureConfig; targetScreen: null } }
    TestCase {
        name: "ClipboardPanelSpacing"
        when: windowShown
        function test_header_footer_list_and_preview_insets() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const window = createTemporaryObject(panelComponent, host);
            window.opened = true;
            waitForPolish(window);
            const surface = findChild(window.contentItem, "clipboardSurface");
            const search = findChild(surface, "clipboardSearchInput");
            const header = findChild(surface, "clipboardHeader");
            const footer = findChild(surface, "clipboardFooter");
            const entries = findChild(surface, "clipboardEntries");
            const history = findChild(surface, "clipboardHistory");
            const body = findChild(surface, "clipboardBody");
            const preview = findChild(surface, "clipboardPreviewCard");
            const separator = findChild(surface, "clipboardFooterSeparator");
            compare(history.width, preview.width);
            compare(history.width * 2 + body.spacing, body.width);
            compare(header.x + search.x, fixtureConfig.panelPadding);
            compare(surface.width - header.x - search.x - search.width, fixtureConfig.panelPadding);
            compare(header.y + search.y, fixtureConfig.panelPadding);
            compare(entries.x, 0);
            compare(body.x, fixtureConfig.panelPadding);
            compare(preview.x - history.width, fixtureConfig.spacingControl);
            compare(body.y + body.height + fixtureConfig.spacingControl, footer.y);
            compare(separator.x, fixtureConfig.panelPadding);
            compare(separator.width, footer.width - fixtureConfig.panelPadding * 2);
            compare(entries.spacing, fixtureConfig.spacingTight);
            compare(footer.x, 0);
            compare(surface.height - footer.y - footer.height, 0);
            verify(footer.height > fixtureConfig.panelPadding * 2);
        }
        function test_reopen_clears_the_prompt() {
            const window = createTemporaryObject(panelComponent, host);
            window.open();
            waitForPolish(window);
            const surface = findChild(window.contentItem, "clipboardSurface");
            const input = findChild(surface, "clipboardSearchInput");
            verify(input !== null);
            compare(input.surfaceColor, Qt.alpha(fixtureConfig.selectionBackground, 0.10));
            compare(input.background.color, input.surfaceColor);
            compare(input.background.border.color, fixtureConfig.border);
            input.forceActiveFocus();
            compare(input.background.border.color, fixtureConfig.border);
            input.text = "image";
            compare(window.query, "image");
            window.close();
            window.open();
            compare(input.text, "");
            compare(window.query, "");
        }
        function test_copy_is_detached_before_the_panel_closes() {
            Quickshell.detached = [];
            const window = createTemporaryObject(panelComponent, host);
            window.opened = true;
            waitForPolish(window);
            window.entries = [{
                id: "7",
                raw: "7\\tcopied text",
                mime: "text",
                preview: "copied text",
                isImage: false
            }];
            window.selectedIndex = 0;
            window.copySelected();
            compare(Quickshell.detached.length, 1);
            verify(Quickshell.detached[0].join(" ").includes("wl-copy"));
            verify(!window.opened);
        }
        function test_search_keys_navigate_selection() {
            const window = createTemporaryObject(panelComponent, host);
            window.opened = true;
            waitForPolish(window);
            const surface = findChild(window.contentItem, "clipboardSurface");
            const input = findChild(surface, "clipboardSearchInput");
            window.entries = [
                {id: "1", raw: "1\\ta", mime: "text", preview: "a", isImage: false},
                {id: "2", raw: "2\\tb", mime: "text", preview: "b", isImage: false}
            ];
            window.selectedIndex = 0;
            input.forceActiveFocus();
            keyClick(Qt.Key_Down);
            compare(window.selectedIndex, 1);
            keyClick(Qt.Key_Up);
            compare(window.selectedIndex, 0);
        }
        function test_search_enter_copies_and_closes() {
            Quickshell.detached = [];
            const window = createTemporaryObject(panelComponent, host);
            window.opened = true;
            waitForPolish(window);
            const surface = findChild(window.contentItem, "clipboardSurface");
            const input = findChild(surface, "clipboardSearchInput");
            window.entries = [{id: "1", raw: "1\\ta", mime: "text", preview: "a", isImage: false}];
            window.selectedIndex = 0;
            input.forceActiveFocus();
            keyClick(Qt.Key_Return);
            compare(Quickshell.detached.length, 1);
            verify(Quickshell.detached[0].join(" ").includes("wl-copy"));
            verify(!window.opened);
        }
    }
}
''')
            run_qml_tests(directory)
