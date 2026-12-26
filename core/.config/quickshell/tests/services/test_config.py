"""Offline JSON config/adapter tests with in-memory files, never live settings."""

from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_control_config, run_qml_tests


ROOT = Path(__file__).resolve().parents[2]

TEST = r'''
import QtQuick
import QtTest
import "."
import "config/Schema.js" as Schema
import "SettingsPages.js" as SettingsPages
Item {
    id: host
    ControlConfig {
        id: fixtureTheme
        urgent: "#ff5555"
        border: Qt.alpha(selectionBackground, 0.45)
    }
    Component { id: configComponent; Settings { theme: fixtureTheme } }
    Component { id: settingsComponent; SettingsService {} }
    TestCase {
        name: "JsonConfiguration"
        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            TestFiles.configuration = "{}";
        }
        function storage(service) {
            return Array.from(service.data).find(child => child.path !== undefined);
        }
        function test_default_document_round_trips() {
            const defaults = Schema.defaults();
            const parsed = Schema.parse(JSON.stringify(Schema.toDocument(defaults)));
            compare(parsed.warnings.length, 0);
            compare(JSON.stringify(parsed.values), JSON.stringify(defaults));
        }
        function test_missing_keys_and_empty_array() {
            const parsed = Schema.parse('{"notifications":{"historyExcludedApps":[]}}');
            compare(parsed.values.popupAnimations, true);
            compare(parsed.values.fontScale, 1);
            compare(parsed.values.barOpacity, 1);
            compare(parsed.values.osdOpacity, 1);
            compare(parsed.values.notificationHistoryExcludedApps.length, 0);
            compare(parsed.warnings.length, 0);
        }
        function test_invalid_values_use_defaults() {
            const parsed = Schema.parse(JSON.stringify({
                appearance: {fontScale: "large"}, bar: {height: 32.5},
                audio: {maxVolume: -1}, animations: {enabled: "yes"},
                notifications: {historyExcludedApps: [null]}, clock: []
            }));
            compare(parsed.values.fontScale, 1);
            compare(parsed.values.barHeight, 32);
            compare(parsed.values.maxVolume, 1.1);
            compare(parsed.values.popupAnimations, true);
            verify(parsed.warnings.length >= 6);
        }
        function test_cross_field_validation() {
            const parsed = Schema.parse('{"bluetooth":{"batteryWarningPercent":5,"batteryCriticalPercent":90}}');
            compare(parsed.values.bluetoothBatteryCriticalPercent, 5);
            const disabledLow = Schema.parse('{"bluetooth":{"batteryWarningPercent":0}}');
            compare(disabledLow.values.bluetoothBatteryCriticalPercent, 10);
        }
        function test_unknown_keys_warn_instead_of_silently_ignoring_typos() {
            const parsed = Schema.parse('{"appearance":{"fontScael":2},"typo":{}}');
            compare(parsed.values.fontScale, 1);
            compare(parsed.warnings.length, 2);
        }
        function test_launcher_placement_default_and_validation() {
            const parsed = Schema.parse('{"launcher":{"placement":"center"}}');
            compare(parsed.values.launcherPlacement, "center");
            compare(parsed.warnings.length, 0);
            const invalid = Schema.parse('{"launcher":{"placement":"middle"}}');
            compare(invalid.values.launcherPlacement, "top");
            compare(invalid.warnings.length, 1);
            const config = createTemporaryObject(configComponent, host);
            compare(config.launcherPlacement, "top");
            compare(config.setValue("launcherPlacement", "center"), "");
            compare(config.launcherPlacement, "center");
            compare(config.setValue("launcherPlacement", "middle"), "Invalid value");
            compare(config.launcherPlacement, "center");
        }
        function test_set_value_validates_and_persists() {
            const config = createTemporaryObject(configComponent, host);
            const file = storage(config);
            compare(config.setValue("fontScale", 4), "Enter a number from 0.5 to 3");
            compare(config.setValue("bluetoothBatteryWarningPercent", 20), "");
            compare(config.setValue("bluetoothBatteryCriticalPercent", 50), "Critical level must not be above the warning level");
            compare(config.setValue("fontScale", 1.5), "");
            fuzzyCompare(config.fontScale, 1.5, 0.001);
            verify(file.contents.indexOf('"fontScale": 1.5') >= 0);
        }
        function test_opacity_defaults_and_validation() {
            const parsed = Schema.parse('{"appearance":{"barOpacity":0.4}}');
            fuzzyCompare(parsed.values.barOpacity, 0.4, 0.001);
            compare(parsed.values.osdOpacity, 1);
            const invalid = Schema.parse('{"appearance":{"barOpacity":1.5,"osdOpacity":"low"}}');
            compare(invalid.values.barOpacity, 1);
            compare(invalid.values.osdOpacity, 1);
            const config = createTemporaryObject(configComponent, host);
            const file = storage(config);
            const before = file.contents;
            compare(config.setValue("barOpacity", 2), "Enter a number from 0 to 1");
            compare(file.contents, before);
            compare(config.setValue("osdOpacity", 0.85), "");
            fuzzyCompare(config.osdOpacity, 0.85, 0.001);
            verify(file.contents.indexOf('"osdOpacity": 0.85') >= 0);
        }
        function test_set_values_pairs_validate_and_write_once() {
            const config = createTemporaryObject(configComponent, host);
            const file = storage(config);
            compare(config.setValues({barOpacity: 0.7, osdOpacity: 0.7}), "");
            fuzzyCompare(config.barOpacity, 0.7, 0.001);
            fuzzyCompare(config.osdOpacity, 0.7, 0.001);
            verify(file.contents.indexOf('"barOpacity": 0.7') >= 0);
            verify(file.contents.indexOf('"osdOpacity": 0.7') >= 0);
            const before = file.contents;
            compare(config.setValues({barOpacity: 0.6, osdOpacity: 2}), "Enter a number from 0 to 1");
            compare(file.contents, before);
            fuzzyCompare(config.barOpacity, 0.7, 0.001);
            fuzzyCompare(config.osdOpacity, 0.7, 0.001);
        }
        function test_adapter_initial_load_and_reload() {
            TestFiles.configuration = '{"appearance":{"fontScale":1.25},"animations":{"enabled":true}}';
            const config = createTemporaryObject(configComponent, host);
            verify(config.ready);
            compare(config.fontScale, 1.25);
            compare(config.popupAnimations, true);
            const file = storage(config);
            verify(file.path.endsWith("/quickshell-config.json"));
            verify(file.watchChanges);
            verify(file.blockLoading);
            file.contents = '{"animations":{"enabled":false}}';
            file.loaded();
            verify(!config.popupAnimations);
            file.contents = "malformed JSON";
            file.loaded();
            compare(config.popupAnimations, false);
            verify(!config.applying);
            file.loadFailed();
            compare(config.popupAnimations, false);
        }
        function test_audio_and_animation_values_update_through_file_reload() {
            const config = createTemporaryObject(configComponent, host);
            const file = storage(config);
            file.contents = JSON.stringify({audio: {maxVolume: 1.5}, animations: {
                enabled: false
            }});
            file.loaded();
            compare(config.maxVolume, 1.5);
            verify(!config.popupAnimations);
            file.contents = '{"audio":{"maxVolume":1.1},"animations":{"enabled":true}}';
            file.loaded();
            compare(config.maxVolume, 1.1);
            verify(config.popupAnimations);
        }
        function test_json_reload_does_not_change_saved_idle_preferences() {
            const config = createTemporaryObject(configComponent, host);
            const service = createTemporaryObject(settingsComponent, host);
            storage(service).contents = '{"lock":60,"off":120,"suspend":300}';
            storage(service).loaded();
            config.applySettings('{"animations":{"enabled":false}}');
            compare(service.lockTimeout, 60);
            compare(service.offTimeout, 120);
            verify(!service.applying);
        }
        function test_launcher_placement_row_in_settings_pages() {
            const launcher = SettingsPages.sections.find(section => section.id === "launcher");
            verify(launcher !== undefined);
            const row = launcher.rows.find(row => row.name === "launcherPlacement");
            verify(row !== undefined);
            compare(row.kind, "choice");
            compare(row.options.map(option => option.value).join(","), "top,center");
            compare(row.options.map(option => option.label).join(","), "Top,Center");
        }
        function test_launcher_lines_default_validation_and_row() {
            const parsed = Schema.parse('{"launcher":{"lines":12}}');
            compare(parsed.values.launcherLines, 12);
            compare(parsed.warnings.length, 0);
            const invalid = Schema.parse('{"launcher":{"lines":0,"placement":"top"}}');
            compare(invalid.values.launcherLines, 7);
            compare(invalid.warnings.length, 1);
            const config = createTemporaryObject(configComponent, host);
            compare(config.launcherLines, 7);
            compare(config.setValue("launcherLines", 9), "");
            compare(config.launcherLines, 9);
            compare(config.setValue("launcherLines", 31), "Enter a whole number from 1 to 30");
            compare(config.launcherLines, 9);
            const launcher = SettingsPages.sections.find(section => section.id === "launcher");
            const row = launcher.rows.find(row => row.name === "launcherLines");
            verify(row !== undefined);
            compare(row.kind, "integer");
            compare(row.label, "Lines");
        }
        function test_idle_defaults_are_owned_only_by_settings_service() {
            const config = createTemporaryObject(configComponent, host);
            const service = createTemporaryObject(settingsComponent, host);
            storage(service).loadFailed();
            compare(service.lockTimeout, 1200);
            compare(service.offTimeout, 1800);
            compare(service.suspendTimeout, 7200);
            verify(config.idleLockTimeout === undefined);
            compare(service.saveTimeouts(60, 120, 300), "");
            compare(service.lockTimeout, 60);
            compare(service.offTimeout, 120);
        }
    }
}
'''


class ConfigTests(unittest.TestCase):
    def test_json_adapter(self):
        with tempfile.TemporaryDirectory(prefix="shell-config-") as directory:
            base = Path(directory)
            for name in ("Settings.qml", "SettingsService.qml"):
                source = (ROOT / "services" / name).read_text()
                source = "\n".join(line for line in source.splitlines()
                                   if not line.startswith("import Quickshell"))
                (base / name).write_text('import "."\n' + source)
            for folder, name in (("config", "Schema.js"), ("config", "Value.js"), ("idle", "Duration.js")):
                (base / folder).mkdir(exist_ok=True)
                (base / folder / name).write_text((ROOT / "services" / folder / name).read_text())
            (base / "qmldir").write_text(
                "singleton Quickshell 1.0 Quickshell.qml\n"
                "singleton TestFiles 1.0 TestFiles.qml\n"
            )
            (base / "Quickshell.qml").write_text(
                'pragma Singleton\nimport QtQuick\nQtObject { function env(name) { return "/synthetic-home"; } }\n'
            )
            (base / "TestFiles.qml").write_text(
                'pragma Singleton\nimport QtQuick\nQtObject {\n'
                'property string configuration: "{}"\n'
                '}\n'
            )
            (base / "FileView.qml").write_text('''import QtQuick
import "."
QtObject {
    property string path
    property bool watchChanges: false
    property bool blockLoading: false
    property bool printErrors: false
    property bool atomicWrites: false
    property string contents: path.endsWith("/quickshell-config.json") ? TestFiles.configuration : ""
    function text() { return contents; }
    function setText(value) { contents = value; }
    function reload() { loaded(); }
    signal loaded()
    signal fileChanged()
    signal loadFailed()
}
''')
            (base / "SettingsPages.js").write_text((ROOT / "settings/SettingsPages.js").read_text())
            copy_control_config(base)
            (base / "tst_config.qml").write_text(TEST)
            run_qml_tests(directory)
