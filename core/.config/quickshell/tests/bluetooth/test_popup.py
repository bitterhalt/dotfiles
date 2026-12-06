"""Exercise the Bluetooth bar icon offscreen with inert services."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_connections_fixture, run_qml_tests

TEST = '''import QtQuick
import QtTest
import "."
import "app/bar/modules/bluetooth"
import "app/bar/modules/bluetooth/Model.js" as Model

Item {
    id: host
    width: 500
    height: 600
    QtObject {
        id: fixtureConfig
        property color fg: "white"
        property color muted: "gray"
        property string iconFontFamily: "sans"
        property real iconSize: 12
    }
    QtObject {
        id: adapter
        property bool enabled: true
    }
    QtObject {
        id: service
        property var adapter: adapter
        property var devices: [
            {name: "G435 Headset", connected: true, batteryAvailable: true, battery: 45},
            {name: "G603 Mouse", connected: true, batteryAvailable: false, battery: 0},
            {name: "Nearby", connected: false, batteryAvailable: false, battery: 0}
        ]
        property var deviceRows: Model.rows(devices)
        property int connectedCount: deviceRows.filter(row => row.connected).length
    }
    QtObject {
        id: fixtureBarWindow
        property int height: 30
        property var screen: null
    }
    QtObject {
        id: fixtureUi
        property var targetScreen: null
        signal bluetoothActionRequested(string action)
    }
    QtObject {
        id: fixturePopupManager
        property string lastAction: ""
        function toggleHost(key) { lastAction = "toggle:" + key; }
        function openHost(key) { lastAction = "open:" + key; }
        function closeHost(key) { lastAction = "close:" + key; }
    }
    Component {
        id: indicatorComponent
        Bluetooth {
            config: fixtureConfig
            barWindow: fixtureBarWindow
            bluetoothService: service
            popupManager: fixturePopupManager
            uiService: fixtureUi
        }
    }
    TestCase {
        name: "BluetoothIndicator"
        when: windowShown
        property var bar: null
        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            fixturePopupManager.lastAction = "";
            adapter.enabled = true;
            service.adapter = adapter;
            service.devices = [
                {name: "G435 Headset", connected: true, batteryAvailable: true, battery: 45},
                {name: "G603 Mouse", connected: true, batteryAvailable: false, battery: 0},
                {name: "Nearby", connected: false, batteryAvailable: false, battery: 0}
            ];
            bar = createTemporaryObject(indicatorComponent, host);
        }
        function test_connected_count_and_icon_state() {
            compare(bar.hasBluetooth, true);
            compare(bar.connectedCount, 2);
            const icon = findChild(bar, "bluetoothIcon");
            verify(icon !== null);
            verify(icon.visible);
            compare(icon.text, "󰂯");
            compare(icon.color, fixtureConfig.fg);
        }
        function test_off_adapter_uses_muted_icon() {
            adapter.enabled = false;
            const icon = findChild(bar, "bluetoothIcon");
            compare(icon.text, "󰂲");
            compare(icon.color, fixtureConfig.muted);
        }
        function test_left_click_toggles_popup_and_right_click_toggles_adapter() {
            const icon = findChild(bar, "bluetoothIcon");
            mouseClick(icon, icon.width / 2, icon.height / 2);
            compare(fixturePopupManager.lastAction, "toggle:bluetooth");
            mouseClick(icon, icon.width / 2, icon.height / 2, Qt.RightButton);
            compare(adapter.enabled, false);
        }
        function test_ui_action_opens_popup_on_matching_screen() {
            fixtureUi.bluetoothActionRequested("open");
            compare(fixturePopupManager.lastAction, "open:bluetooth");
            fixtureUi.targetScreen = "other";
            fixtureUi.bluetoothActionRequested("toggle");
            compare(fixturePopupManager.lastAction, "close:bluetooth");
        }
        function test_no_adapter_hides_icon() {
            service.adapter = null;
            compare(bar.hasBluetooth, false);
            compare(bar.width, 0);
            verify(!findChild(bar, "bluetoothIcon").visible);
        }
    }
}
'''


class BluetoothIndicatorTests(unittest.TestCase):
    def test_bluetooth_indicator(self):
        with tempfile.TemporaryDirectory(prefix="bluetooth-indicator-") as directory:
            base = copy_connections_fixture(directory)
            (base / "tst_indicator.qml").write_text(TEST)
            run_qml_tests(directory)
