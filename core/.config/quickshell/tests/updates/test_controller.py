"""Check the Updates controller without running the helper or a terminal."""

from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import run_qml_tests


ROOT = Path(__file__).resolve().parents[2] / "updates"

TEST = '''import QtQuick
import QtTest
import "."

Item {
    id: host

    QtObject {
        id: fixtureConfig
        property bool popupAnimations: false
    }

    Component {
        id: controllerComponent
        Updates { config: fixtureConfig; targetScreen: null }
    }

    function processOf(controller) {
        return Array.from(controller.data).find(child => child.command !== undefined);
    }

    function baseReport() {
        return {
            ok: true,
            checked: 1700000000,
            managers: [
                {
                    id: "pacman",
                    label: "Pacman",
                    packages: [{ name: "linux", old: "6.12.1", new: "6.12.2" }]
                },
                {
                    id: "aur",
                    label: "AUR",
                    packages: [{ name: "spotify", old: "1", new: "2" }]
                },
                { id: "flatpak", label: "Flatpak", packages: [] }
            ],
            notices: []
        };
    }

    TestCase {
        name: "UpdatesController"

        function init() {
            Quickshell.reset();
        }

        function test_view_is_prepared_before_the_fade_and_disposed_after_close() {
            const controller = createTemporaryObject(controllerComponent, host);
            const loader = Array.from(controller.data).find(child => child.objectName === "updatesView");
            const motion = Array.from(controller.data).find(child => typeof child.closed === "function");
            verify(loader);
            verify(motion);
            verify(!loader.active);
            verify(!motion.shown);

            controller.open(null);
            verify(controller.viewPrepared);
            verify(loader.active);
            verify(motion.shown);
            verify(loader.item);
            // The popup's own `popupMotion` property must receive the motion
            // object; a name collision makes it undefined and kills the fade.
            compare(loader.item.popupMotion, motion);

            controller.close();
            verify(!motion.shown);
            // The real motion keeps the surface mapped through the fade and
            // signals closed once it is unmapped.
            motion.closed();
            tryVerify(() => !controller.viewPrepared);
            tryVerify(() => !loader.active);
        }

        function test_first_open_checks_packages_and_reuses_report() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const controller = createTemporaryObject(controllerComponent, host);
            verify(controller);

            controller.open(null);
            verify(controller.opened);
            verify(controller.busy);
            compare(controller.menuScreen, null);
            const process = processOf(controller);
            verify(process.running);
            compare(process.command, ["python3", "/synthetic-home/.config/quickshell/updates/updates-helper.py", "check"]);

            process.stdout.text = JSON.stringify(baseReport());
            process.stdout.streamFinished();
            verify(!controller.busy);
            compare(controller.report.managers.length, 3);
            compare(controller.errorText, "");

            // Reopening reuses the cached report; Refresh runs the next check.
            controller.close();
            verify(!controller.opened);
            verify(!process.running);
            controller.open(null);
            verify(!process.running);
            verify(!controller.busy);
            compare(controller.report.managers.length, 3);

            controller.refresh();
            verify(process.running);
            compare(process.command[process.command.length - 1], "check");
            process.stdout.text = JSON.stringify(baseReport());
            process.stdout.streamFinished();
            compare(controller.report.managers.length, 3);
        }

        function test_closing_stops_an_active_check() {
            const controller = createTemporaryObject(controllerComponent, host);
            controller.open(null);
            const process = processOf(controller);
            verify(process.running);
            verify(controller.busy);

            controller.close();
            verify(!process.running);
            verify(!controller.busy);
            verify(!controller.opened);

            // No report was received, so reopening retries the whole check.
            controller.open(null);
            verify(process.running);
            compare(process.command[process.command.length - 1], "check");
        }

        function test_unreadable_report_sets_an_error() {
            const controller = createTemporaryObject(controllerComponent, host);
            controller.open(null);
            const process = processOf(controller);
            process.stdout.text = "not json";
            process.stdout.streamFinished();
            verify(!controller.busy);
            compare(controller.report, null);
            compare(controller.errorText, "Could not read the update report");

            process.stdout.text = JSON.stringify({ ok: false, error: "helper exploded" });
            process.stdout.streamFinished();
            compare(controller.errorText, "helper exploded");
            compare(controller.report, null);
        }

        function test_upgrade_closes_and_launches_the_upgrade_script() {
            const controller = createTemporaryObject(controllerComponent, host);
            controller.upgrade();
            compare(Quickshell.calls.length, 0);

            controller.open(null);
            const process = processOf(controller);
            process.stdout.text = JSON.stringify(baseReport());
            process.stdout.streamFinished();
            controller.upgrade();
            verify(!controller.opened);

            compare(Quickshell.calls.length, 1);
            compare(Quickshell.calls[0], [
                "foot",
                "--app-id",
                "pop-upgrade",
                "-e",
                "bash",
                "/synthetic-home/.config/quickshell/updates/upgrade.sh"
            ]);
        }
    }
}
'''


class UpdatesControllerTests(unittest.TestCase):
    def test_controller_lifecycle(self):
        with tempfile.TemporaryDirectory(prefix="updates-controller-") as directory:
            base = Path(directory)
            source = (ROOT / "Updates.qml").read_text()
            source = "\n".join(line for line in source.splitlines()
                               if not line.startswith("import Quickshell")
                               and line != 'import "../components"')
            (base / "Updates.qml").write_text('import "."\n' + source)
            (base / "UpdateModel.js").write_text((ROOT / "UpdateModel.js").read_text())
            (base / "qmldir").write_text("singleton Quickshell 1.0 Quickshell.qml\n")
            (base / "Quickshell.qml").write_text(
                'pragma Singleton\n'
                'import QtQuick\n'
                'QtObject {\n'
                '    property var calls: []\n'
                '    function reset() { calls = []; }\n'
                '    function env(name) {\n'
                '        if (name === "HOME") return "/synthetic-home";\n'
                '        if (name === "TERMINAL") return "foot";\n'
                '        return "";\n'
                '    }\n'
                '    function execDetached(argv) { calls.push(argv); }\n'
                '}\n'
            )
            doubles = {
                "LazyLoader": '''Loader {
                    default property Component component
                    sourceComponent: active ? component : null
                }''',
                "PopupMotion": '''QtObject {
                    property bool shown: false
                    property bool surfaceVisible: false
                    property bool animationsEnabled: true
                    property int duration: 0
                    property string animationType: ""
                    signal closed()
                }''',
                "PopupIpcHandler": "QtObject { property string target; property var handleAction }",
                "Process": '''QtObject {
                    property bool running: false
                    property var command: []
                    property QtObject stdout
                    property QtObject stderr
                    signal exited(int exitCode)
                }''',
                "StdioCollector": 'QtObject { property string text: ""; signal streamFinished() }',
                "UpdatesPopup": '''QtObject {
                    required property var config
                    required property var targetScreen
                    required property var controller
                    required property var popupMotion
                    signal closeRequested()
                }''',
            }
            for name, body in doubles.items():
                (base / f"{name}.qml").write_text("import QtQuick\n" + body)
            (base / "tst_controller.qml").write_text(TEST)
            run_qml_tests(directory)

    def test_popup_imports_the_module_behind_panel_window(self):
        imports = {
            line.strip()
            for line in (ROOT / "UpdatesPopup.qml").read_text().splitlines()
            if line.startswith("import ")
        }
        # PanelWindow comes from the base module; the Wayland import only
        # supplies the layer-shell attached properties.
        self.assertIn("import Quickshell", imports)
        self.assertIn("import Quickshell.Wayland", imports)


if __name__ == "__main__":
    unittest.main()
