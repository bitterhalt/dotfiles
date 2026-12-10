import QtQuick
import QtTest
import "../components"
import "../../bar/modules/network"

Item {
    id: host
    width: 400
    height: 200

    ControlConfig {
        id: fixtureConfig
    }

    Component {
        id: ethernetComponent

        NetworkRow {
            width: 300
            height: 40
            config: fixtureConfig
            row: ({
                    ssid: "",
                    strength: 0,
                    connected: true
                })
            iconOverride: "󰈀"
            titleOverride: "Ethernet"
            subtitleOverride: "enp5s0  ·  1 Gbps"
            showStrength: false
            secured: false
        }
    }

    Component {
        id: wifiComponent

        NetworkRow {
            width: 300
            height: 40
            config: fixtureConfig
            row: ({
                    ssid: "Home",
                    strength: 0.8,
                    connected: true,
                    known: true
                })
            secured: true
        }
    }

    TestCase {
        name: "NetworkRow"
        when: windowShown

        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
        }

        function test_ethernet_overrides_shared_row() {
            const row = createTemporaryObject(ethernetComponent, host);
            verify(row !== null);
            compare(findChild(row, "networkRowIcon").text, "󰈀");
            compare(findChild(row, "networkRowTitle").text, "Ethernet");
            compare(findChild(row, "networkRowStatus").text, "enp5s0  ·  1 Gbps");
            verify(!findChild(row, "networkRowStrength").visible);
        }

        function test_wifi_row_keeps_signal_and_status() {
            const row = createTemporaryObject(wifiComponent, host);
            verify(row !== null);
            compare(findChild(row, "networkRowIcon").text, "󰤨");
            compare(findChild(row, "networkRowTitle").text, "Home");
            compare(findChild(row, "networkRowStatus").text, "Connected  ·  Secured");
            verify(findChild(row, "networkRowStrength").visible);
            compare(findChild(row, "networkRowStrength").text, "80%");
        }
    }
}
