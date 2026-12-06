"""Exercise the network bar icon offscreen with a fake network service."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_connections_fixture, run_qml_tests

TEST = '''import QtQuick
import QtTest
import "."
import "app/bar/modules/network"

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
        id: service
        property string icon: "󰤨"
        property string connectionKind: "wifi"
    }
    QtObject {
        id: fixtureBarWindow
        property int height: 30
        property var screen: null
    }
    QtObject {
        id: fixtureUi
        property var targetScreen: null
        signal networkActionRequested(string action)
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
        Network {
            config: fixtureConfig
            barWindow: fixtureBarWindow
            networkService: service
            popupManager: fixturePopupManager
            uiService: fixtureUi
        }
    }
    TestCase {
        name: "NetworkIndicator"
        when: windowShown
        property var bar: null
        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            fixturePopupManager.lastAction = "";
            service.icon = "󰤨";
            service.connectionKind = "wifi";
            fixtureUi.targetScreen = null;
            bar = createTemporaryObject(indicatorComponent, host);
        }
        function test_icon_reflects_service_state() {
            compare(bar.width, 24);
            compare(bar.height, 30);
            const icon = findChild(bar, "networkIcon");
            verify(icon !== null);
            compare(icon.text, "󰤨");
            compare(icon.color, fixtureConfig.fg);
            service.connectionKind = "disconnected";
            compare(icon.color, fixtureConfig.muted);
        }
        function test_click_toggles_popup() {
            const icon = findChild(bar, "networkIcon");
            mouseClick(icon, icon.width / 2, icon.height / 2);
            compare(fixturePopupManager.lastAction, "toggle:network");
        }
        function test_ui_actions_route_to_popup_manager() {
            fixtureUi.networkActionRequested("open");
            compare(fixturePopupManager.lastAction, "open:network");
            fixtureUi.networkActionRequested("toggle");
            compare(fixturePopupManager.lastAction, "toggle:network");
            fixtureUi.networkActionRequested("close");
            compare(fixturePopupManager.lastAction, "close:network");
        }
        function test_other_screen_action_closes_popup() {
            fixtureUi.targetScreen = "other";
            fixtureUi.networkActionRequested("toggle");
            compare(fixturePopupManager.lastAction, "close:network");
        }
    }
}
'''


class NetworkIndicatorTests(unittest.TestCase):
    def test_network_indicator(self):
        with tempfile.TemporaryDirectory(prefix="network-indicator-") as directory:
            base = copy_connections_fixture(directory)
            (base / "tst_indicator.qml").write_text(TEST)
            run_qml_tests(directory)
