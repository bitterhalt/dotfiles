import QtQuick
import QtTest
import "../../bar/modules/network/Model.js" as Model

TestCase {
    name: "NetworkModel"

    function test_action_shortcuts_follow_connection_state() {
        compare(Model.actionShortcut("c", false), 0);
        compare(Model.actionShortcut("C", false), 0);
        compare(Model.actionShortcut("d", true), 0);
        compare(Model.actionShortcut("D", true), 0);
        compare(Model.actionShortcut("c", true), -1);
        compare(Model.actionShortcut("d", false), -1);
        compare(Model.actionShortcut("f", true), 1);
        compare(Model.actionShortcut("F", false), 1);
        compare(Model.actionShortcut("", true), -1);
        compare(Model.actionShortcut("x", false), -1);
    }

    function test_only_visible_networks_are_selectable() {
        const rows = [
            {
                ssid: "Home",
                connected: true
            },
            {
                ssid: "Nearby",
                connected: false
            }
        ];
        compare(Model.selectableRows(rows, false), [rows[0]]);
        compare(Model.selectableRows(rows, true), rows);
        compare(Model.selectableRows([rows[1]], false), []);
    }

    function test_wifi_scan_policy() {
        compare(Model.shouldScanWifi(true, true), true);
        compare(Model.shouldScanWifi(true, false), false);
        compare(Model.shouldScanWifi(false, true), false);
        compare(Model.shouldScanWifi(false, false), false);
    }

    function test_link_speed_labels() {
        compare(Model.linkSpeedLabel(0), "");
        compare(Model.linkSpeedLabel(undefined), "");
        compare(Model.linkSpeedLabel(NaN), "");
        compare(Model.linkSpeedLabel(10), "10 Mbps");
        compare(Model.linkSpeedLabel(100), "100 Mbps");
        compare(Model.linkSpeedLabel(1000), "1 Gbps");
        compare(Model.linkSpeedLabel(2500), "2.5 Gbps");
    }

    function test_strength_icon_thresholds() {
        compare(Model.strengthIcon(1.0), "󰤨");
        compare(Model.strengthIcon(0.75), "󰤨");
        compare(Model.strengthIcon(0.74), "󰤥");
        compare(Model.strengthIcon(0.5), "󰤥");
        compare(Model.strengthIcon(0.49), "󰤢");
        compare(Model.strengthIcon(0.25), "󰤢");
        compare(Model.strengthIcon(0.24), "󰤟");
        compare(Model.strengthIcon(0), "󰤟");
    }

    function test_connected_access_point_wins_over_stronger_duplicate() {
        const connected = {
            name: "Home",
            connected: true,
            known: true,
            signalStrength: 0.2
        };
        const stronger = {
            name: "Home",
            connected: false,
            known: true,
            signalStrength: 0.9
        };
        for (const networks of [[connected, stronger], [stronger, connected]]) {
            const rows = Model.rows(networks);
            compare(rows.length, 1);
            compare(rows[0].connected, true);
            compare(rows[0].strength, 0.2);
            compare(Model.networkForSsid(networks, "Home"), connected);
        }
    }

    function test_display_and_action_use_same_strongest_access_point() {
        const weaker = {
            name: "Cafe",
            signalStrength: 0.3,
            security: 1
        };
        const stronger = {
            name: "Cafe",
            signalStrength: 0.8,
            security: 2
        };
        compare(Model.rows([weaker, stronger])[0].security, 2);
        compare(Model.networkForSsid([weaker, stronger], "Cafe"), stronger);
        compare(Model.networkForSsid([null, weaker], "Missing"), null);
    }

    function test_sort_and_skip_empty_ssids() {
        const rows = Model.rows([null,
            {
                name: ""
            },
            {
                name: "Available",
                signalStrength: 0.9
            },
            {
                name: "Saved",
                known: true,
                signalStrength: 0.2
            },
            {
                name: "Connected",
                connected: true,
                signalStrength: 0.1
            }
        ]);
        compare(rows.map(row => row.ssid), ["Connected", "Saved", "Available"]);
    }

    function test_ssids_are_not_object_property_names() {
        const rows = Model.rows([
            {
                name: "__proto__",
                signalStrength: 0.5
            },
            {
                name: "constructor",
                signalStrength: 0.4
            }
        ]);
        compare(rows.length, 2);
        compare(rows[0].ssid, "__proto__");
        compare(rows[1].ssid, "constructor");
    }
}
