"""Exercise the launcher's command-action confirmation path from the real source."""
from pathlib import Path
import re
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import run_qml_tests

ROOT = Path(__file__).resolve().parents[2]


class LauncherActionTests(unittest.TestCase):
    def test_user_actions_component(self):
        self.assertFalse((ROOT / "launcher/actions").exists())
        self.assertFalse((ROOT / "launcher/actions.json").exists())
        self.assertFalse((ROOT / "launcher/LauncherActionsSchema.js").exists())

        source = (ROOT / "launcher/UserActions.qml").read_text()
        self.assertIn("readonly property var actions", source)
        # One entry per personal action, each with the full field set. Derive
        # the count from the entries so adding actions does not break the test.
        entry_count = source.count("category:")
        self.assertGreater(entry_count, 0)
        for field in ("category:", "label:", "keyword:", "command:", "confirm:"):
            self.assertEqual(source.count(field), entry_count, field)
        self.assertEqual(set(re.findall(r'category:\s*"([^"]+)"', source)),
                         {"cmd", "settings", "sys"})
        self.assertNotIn("qs ipc call", source)
        self.assertIn(
            'command: "$TERMINAL -e nvim ~/.config/quickshell/launcher/UserActions.qml"',
            source)

        loader = (ROOT / "launcher/LauncherActions.qml").read_text()
        self.assertIn("UserActions {", loader)
        self.assertIn("user.actions.map", loader)
        self.assertNotIn("FileView", loader)
        self.assertNotIn("Schema.parse", loader)

    def test_builtin_quickshell_actions(self):
        source = (ROOT / "components/QuickshellActions.qml").read_text()
        self.assertEqual(source.count('category: "quickshell"'), 11)
        self.assertEqual(source.count('icon: "settings"'), 11)
        for keyword in ("reboot", "shutdown", "sleep", "logout", "lock",
                        "wallpaper", "settings", "updates", "rec",
                        "recregion", "recstop"):
            self.assertIn(f'keyword: "{keyword}"', source)
        for command in ("qs ipc call power reboot",
                        "qs ipc call power shutdown",
                        "qs ipc call power suspend",
                        "qs ipc call power exit",
                        "qs ipc call lock lock",
                        "qs ipc call wallpaper open",
                        "qs ipc call settings toggle",
                        "qs ipc call updates toggle",
                        "qs ipc call recorder fullscreen",
                        "qs ipc call recorder region",
                        "qs ipc call recorder stop"):
            self.assertIn(f'command: "{command}"', source)

        loader = (ROOT / "launcher/LauncherActions.qml").read_text()
        self.assertIn("readonly property var actions: builtin.actions.concat(userActions)",
                      loader)
        self.assertIn("id: user", loader)
        self.assertIn("user.actions.map", loader)

    def test_action_results_and_confirmation(self):
        source = (ROOT / "launcher/Launcher.qml").read_text()
        methods = []
        for name in ("activateSelected", "activateIndex"):
            match = re.search(r"^    function " + name + r"\([^\n]*\{.*?^    }", source, re.M | re.S)
            self.assertIsNotNone(match, name)
            methods.append(match.group())
        self.assertRegex(source, r'actionIcon: "utilities-terminal"')
        self.assertRegex(source, r"icon: action\.icon \|\| root\.actionIcon")
        self.assertRegex(source, r'type: "action"')
        self.assertIn('"[action] " + action.label', source)
        self.assertRegex(source, r"LauncherActions\s*\{")
        self.assertRegex(source, r'startsWith\(":"\)')
        self.assertRegex(source, r"actionTextNeedle === \"\" \? actions")
        self.assertRegex(source, r"action\.category")
        self.assertNotIn("actionPins", source)
        self.assertNotIn("pinnedActions", source)
        self.assertRegex(source, r'if \(item\.type !== "application"\)\s*\n\s*return;')
        with tempfile.TemporaryDirectory(prefix="launcher-actions-") as directory:
            base = Path(directory)
            (base / "Controller.qml").write_text('''import QtQuick
Item {
    id: root
    required property var config
    property var pendingAction: null
    property var results: []
    property int selectedIndex: 0
    property int closes: 0
    function finalizeClose() { root.closes++; }
''' + "\n".join(methods) + "\n}\n")
            (base / "tst_actions.qml").write_text('''import QtQuick
import QtTest
import "."
Item {
    id: host
    QtObject {
        id: commandConfig
        property var runs: []
        function run(command) { runs = runs.concat([command]); }
    }
    Component { id: controllerComponent; Controller { config: commandConfig } }
    TestCase {
        name: "LauncherActions"
        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop/);
            commandConfig.runs = [];
        }
        function test_confirm_then_run_and_cancel() {
            const controller = createTemporaryObject(controllerComponent, host);
            controller.results = [{type: "action", entry: {label: "Sleep", command: "systemctl suspend", confirm: true}}];
            controller.activateSelected();
            verify(controller.pendingAction !== null);
            compare(commandConfig.runs.length, 0);
            compare(controller.closes, 0);

            controller.results = [{type: "action", confirmAction: false}];
            controller.activateSelected();
            verify(controller.pendingAction === null);
            compare(commandConfig.runs.length, 0);
            compare(controller.closes, 0);

            controller.results = [{type: "action", entry: {label: "Sleep", command: "systemctl suspend", confirm: true}}];
            controller.activateSelected();
            controller.results = [{type: "action", confirmAction: true}];
            controller.activateSelected();
            compare(commandConfig.runs, ["systemctl suspend"]);
            compare(controller.closes, 1);
        }
        function test_non_dangerous_action_runs_immediately() {
            const controller = createTemporaryObject(controllerComponent, host);
            controller.results = [{type: "action", entry: {label: "Notify", command: "notify-send hi", confirm: false}}];
            controller.activateSelected();
            verify(controller.pendingAction === null);
            compare(commandConfig.runs, ["notify-send hi"]);
            compare(controller.closes, 1);
        }
    }
}
''')
            run_qml_tests(directory)
