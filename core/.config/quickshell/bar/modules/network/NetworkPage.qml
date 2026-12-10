pragma ComponentBehavior: Bound

import "../../../components"
import "Model.js" as Model
import QtQuick
import Quickshell.Networking

// Network popup content. The popup owns keyboard focus and forwards key
// presses to handleKey().
Column {
    id: root

    required property var config
    required property var network
    required property var popupManager

    signal closeRequested
    signal focusRequested

    spacing: 8
    property bool passwordMode: false
    property bool actionMode: false
    property bool confirmForget: false
    property string selectedSsid: ""
    property bool selectedEthernet: false
    property string errorText: ""
    property int selectedNetworkIndex: 0
    property int selectedActionIndex: 0
    property bool helpOpen: false
    onSelectedSsidChanged: confirmForget = false
    onActionModeChanged: confirmForget = false
    readonly property bool showNearby: scanState.resultsVisible && network.wifiBrowsingAvailable
    readonly property var wifiRows: Model.selectableRows(network.networkRows, showNearby)
    readonly property var ethernetRow: network.wiredConnected ? ({
            ethernet: true,
            ssid: "",
            connected: true,
            known: false,
            stateChanging: false,
            strength: 0
        }) : null
    readonly property var selectableRows: ethernetRow ? [ethernetRow].concat(wifiRows) : wifiRows
    readonly property bool helpHintVisible: !!network.wifiDevice && Networking.wifiEnabled && !scanState.requested

    ScanState {
        id: scanState
        wifiDevice: root.network.wifiDevice
        allowed: root.network.wifiBrowsingAvailable
    }

    function resetState() {
        const previousSsid = selectedSsid;
        const previousEthernet = selectedEthernet;
        passwordMode = false;
        actionMode = false;
        selectedSsid = "";
        selectedEthernet = false;
        errorText = "";
        helpOpen = false;
        confirmForget = false;
        selectedActionIndex = 0;
        wifiPassword.text = "";
        Qt.callLater(() => {
            const index = root.selectableRows.findIndex(row => previousEthernet ? row.ethernet : (!row.ethernet && row.ssid === previousSsid));
            root.selectRow(index < 0 ? 0 : index);
            root.focusRequested();
        });
    }

    function selectRow(index) {
        if (selectableRows.length === 0) {
            selectedSsid = "";
            selectedEthernet = false;
            selectedNetworkIndex = 0;
            return;
        }
        selectedNetworkIndex = Math.max(0, Math.min(selectableRows.length - 1, index));
        const row = selectableRows[selectedNetworkIndex];
        selectedEthernet = !!row.ethernet;
        selectedSsid = row.ethernet ? "" : row.ssid;
    }

    function openSelectedNetwork() {
        const row = selectableRows[selectedNetworkIndex];
        if (row)
            openRow(row);
    }

    function activateAction(index) {
        selectedActionIndex = index;
        if (index === 2) {
            resetState();
            return;
        }
        if (root.selectedEthernet) {
            if (index === 0 && root.network.wiredDevice && root.network.wiredConnected)
                root.network.wiredDevice.requestDisconnect();
            resetState();
            return;
        }
        const item = actionPage.selectedNetwork;
        if (!item) {
            resetState();
            return;
        }
        if (index === 0) {
            if (item.connected)
                item.disconnect();
            else
                item.connect();
        } else if (index === 1) {
            if (!confirmForget) {
                confirmForget = true;
                actionPage.focusAction(1);
                return;
            }
            item.forget();
        }
        resetState();
    }

    function handleKey(event) {
        if (!passwordMode && !actionMode && scanState.handleKey(event.key, event.modifiers)) {
            helpOpen = false;
            event.accepted = true;
            return true;
        }
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false;
        if (passwordMode) {
            if (event.key === Qt.Key_Escape) {
                resetState();
                event.accepted = true;
                return true;
            }
            return false;
        }
        if (actionMode && !helpOpen) {
            const index = Model.actionShortcut(event.text, root.selectedEthernet || (!!actionPage.selectedNetwork && actionPage.selectedNetwork.connected));
            if (index >= 0 && (!root.selectedEthernet || index !== 1)) {
                // Repeated shortcut presses must not confirm credential removal.
                if (index !== 1 || !confirmForget)
                    activateAction(index);
                event.accepted = true;
                return true;
            }
        }
        if (event.key === Qt.Key_Escape) {
            if (helpOpen)
                helpOpen = false;
            else if (confirmForget)
                confirmForget = false;
            else if (actionMode) {
                resetState();
            } else {
                root.closeRequested();
            }
        } else if (event.key === Qt.Key_Question || event.text === "?") {
            helpOpen = !helpOpen;
        } else if (helpOpen) {
            return false;
        } else if (actionMode && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            const order = root.selectedEthernet ? [2, 0] : [2, 0, 1];
            const position = order.indexOf(selectedActionIndex);
            const direction = event.key === Qt.Key_Left ? -1 : 1;
            focusAction(order[Math.max(0, Math.min(order.length - 1, position + direction))]);
        } else if (!actionMode && (event.key === Qt.Key_Up || event.key === Qt.Key_K)) {
            selectRow(selectedNetworkIndex - 1);
        } else if (!actionMode && (event.key === Qt.Key_Down || event.key === Qt.Key_J)) {
            selectRow(selectedNetworkIndex + 1);
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (actionMode)
                activateAction(selectedActionIndex);
            else
                openSelectedNetwork();
        } else {
            return false;
        }
        event.accepted = true;
        return true;
    }

    function focusAction(index) {
        if (root.selectedEthernet && index === 1)
            index = 0;
        if (index !== 1)
            confirmForget = false;
        selectedActionIndex = index;
        actionPage.focusAction(index);
    }

    function helpEntries() {
        if (!root.actionMode) {
            return [
                {
                    name: "Select network",
                    key: "↑ / ↓   j / k"
                },
                {
                    name: "Connect",
                    key: "Enter"
                },
                {
                    name: "Start / stop scanning",
                    key: "Ctrl+S"
                },
                {
                    name: "Switch tab",
                    key: "Tab"
                },
                {
                    name: "Close",
                    key: "Esc"
                }
            ];
        }
        const connected = root.selectedEthernet || (!!actionPage.selectedNetwork && actionPage.selectedNetwork.connected);
        const entries = [
            {
                name: "Select action",
                key: "← / →"
            },
            {
                name: connected ? "Disconnect" : "Connect",
                key: connected ? "d" : "c"
            }
        ];
        if (!root.selectedEthernet)
            entries.push({
                name: "Forget network",
                key: "f"
            });
        entries.push({
            name: "Back / close",
            key: "Esc"
        });
        return entries;
    }

    function footerStatusText() {
        if (!network.wifiDevice) {
            if (network.wiredConnected)
                return network.wiredLinkSpeedLabel ? "Ethernet · " + network.wiredLinkSpeedLabel : "Ethernet connected";
            return "No Wi-Fi adapter";
        }
        if (!Networking.wifiEnabled)
            return "Wi-Fi off";
        if (scanState.requested)
            return "Scanning…";
        return "";
    }

    function ethernetStatusText() {
        if (!network.wiredDevice)
            return "";
        const name = network.wiredDevice.name || "";
        if (!name)
            return "";
        const speed = network.wiredLinkSpeedLabel;
        return speed ? `${name}  ·  ${speed}` : name;
    }

    function openRow(row) {
        if (row.ethernet) {
            if (!network.wiredConnected)
                return;
            selectedEthernet = true;
            selectedSsid = "";
            selectedActionIndex = 0;
            actionMode = true;
            Qt.callLater(() => actionPage.focusAction(0));
            return;
        }
        var item = network.networkForSsid(row.ssid);
        if (!item || item.stateChanging)
            return;

        errorText = "";
        confirmForget = false;
        selectedEthernet = false;
        if (item.connected || item.known) {
            selectedSsid = row.ssid;
            selectedActionIndex = 0;
            actionMode = true;
            Qt.callLater(() => actionPage.focusAction(0));
            return;
        }
        if (item.security === WifiSecurityType.Open) {
            item.connect();
            return;
        }
        selectedSsid = row.ssid;
        popupManager.hostFocusable = true;
        passwordMode = true;
        Qt.callLater(() => {
            return wifiPassword.focusInput();
        });
    }

    Component.onCompleted: {
        if (selectableRows.length > 0)
            selectRow(0);
    }
    onSelectableRowsChanged: {
        if (!actionMode && !passwordMode) {
            const index = selectedEthernet ? selectableRows.findIndex(row => row.ethernet) : selectableRows.findIndex(row => !row.ethernet && row.ssid === selectedSsid);
            selectRow(index < 0 ? 0 : index);
        }
    }

    // Connected Ethernet/Wi-Fi and nearby access points.
    Column {
        objectName: "networkDeviceList"
        width: parent.width
        spacing: 2
        visible: !root.passwordMode && !root.actionMode && !root.helpOpen

        NetworkRow {
            objectName: "networkEthernetRow"
            width: parent.width
            height: root.network.wiredConnected ? 40 : 0
            visible: root.network.wiredConnected
            config: root.config
            row: root.ethernetRow || ({
                    ssid: "",
                    strength: 0,
                    connected: false
                })
            iconOverride: "󱘖"
            titleOverride: "Ethernet"
            subtitleOverride: root.ethernetStatusText()
            showStrength: false
            secured: false
            selected: root.selectedEthernet
            onFocused: root.selectRow(root.selectableRows.findIndex(row => row.ethernet))
            onActivated: root.openRow(root.ethernetRow)
        }

        NetworkRow {
            width: parent.width
            height: root.network.connectedWifi ? 40 : 0
            visible: height > 0
            config: root.config
            row: root.network.connectedWifi ? ({
                    ssid: root.network.connectedWifi.name,
                    strength: root.network.connectedWifi.signalStrength,
                    connected: true,
                    known: true
                }) : ({
                    ssid: "",
                    strength: 0,
                    connected: true
                })
            secured: root.network.connectedWifi ? root.network.connectedWifi.security !== WifiSecurityType.Open : true
            selected: !root.selectedEthernet && root.network.connectedWifi !== null && root.selectedSsid === root.network.connectedWifi.name
            onFocused: {
                if (root.network.connectedWifi)
                    root.selectRow(root.selectableRows.findIndex(row => !row.ethernet && row.ssid === root.network.connectedWifi.name));
            }
            onActivated: {
                if (root.network.connectedWifi)
                    root.openRow({
                        ssid: root.network.connectedWifi.name
                    });
            }
        }

        Repeater {
            model: root.showNearby ? root.network.networkRows.filter(row => {
                return !row.connected;
            }) : []

            delegate: NetworkRow {
                required property var modelData
                required property int index

                width: parent ? parent.width : 0
                height: 40
                config: root.config
                row: modelData
                secured: modelData.security !== WifiSecurityType.Open
                enabled: !modelData.stateChanging
                selected: modelData.ssid === root.selectedSsid
                onFocused: root.selectRow(root.selectableRows.findIndex(row => !row.ethernet && row.ssid === modelData.ssid))
                onActivated: root.openRow(modelData)
            }
        }

        Text {
            renderType: Text.NativeRendering
            width: parent.width
            visible: !root.network.wifiDevice
            horizontalAlignment: Text.AlignHCenter
            color: root.config.muted
            font.pointSize: root.config.textSizeMedium
            text: "No Wi-Fi device found"
            topPadding: 10
            bottomPadding: 10
        }

        Text {
            renderType: Text.NativeRendering
            width: parent.width
            visible: root.network.wifiDevice && !Networking.wifiEnabled
            horizontalAlignment: Text.AlignHCenter
            color: root.config.muted
            font.pointSize: root.config.textSizeMedium
            text: "Wi-Fi is turned off"
            topPadding: 10
            bottomPadding: 10
        }

        Text {
            renderType: Text.NativeRendering
            width: parent.width
            visible: root.showNearby && root.network.wifiDevice && root.network.networkRows.length === 0
            horizontalAlignment: Text.AlignHCenter
            color: root.config.muted
            font.pointSize: root.config.textSizeMedium
            text: root.network.wifiDevice && root.network.wifiDevice.scannerEnabled ? "Scanning…" : "No networks found"
            topPadding: 10
            bottomPadding: 10
        }

        Text {
            renderType: Text.NativeRendering
            width: parent.width
            visible: !root.showNearby && root.network.connectionKind === "disconnected" && scanState.canScan
            horizontalAlignment: Text.AlignHCenter
            color: root.config.muted
            font.pointSize: root.config.textSizeMedium
            text: "Not connected"
            topPadding: 10
            bottomPadding: 10
        }
    }

    // Connect, forget, and back actions for a selected network.
    NetworkActions {
        id: actionPage
        objectName: "networkActions"

        config: root.config
        selectedNetwork: root.selectedEthernet ? null : root.network.networkForSsid(root.selectedSsid)
        ethernet: root.selectedEthernet
        onSelectedNetworkChanged: root.confirmForget = false
        confirmForget: root.confirmForget
        selectedIndex: root.selectedActionIndex
        onFocused: index => {
            root.selectedActionIndex = index;
            if (index !== 1)
                root.confirmForget = false;
        }
        onActivated: index => root.activateAction(index)
        width: parent.width
        visible: root.actionMode && !root.helpOpen
    }

    Text {
        width: parent.width
        visible: root.actionMode && root.confirmForget && !root.helpOpen
        renderType: Text.NativeRendering
        color: root.config.urgent
        font.pointSize: root.config.textSizeSmall
        wrapMode: Text.WordWrap
        text: "Forget saved network? Enter Confirm · Esc Cancel"
    }

    // Password entry and connection feedback.
    NetworkPasswordForm {
        id: wifiPassword
        config: root.config
        ssid: root.selectedSsid
        errorText: root.errorText
        width: parent.width
        visible: root.passwordMode
        onCancelled: root.resetState()
        onSubmitted: password => {
            const item = root.network.networkForSsid(root.selectedSsid);
            if (!item)
                return;
            root.errorText = "";
            item.connectWithPsk(password);
            root.passwordMode = false;
            wifiPassword.text = "";
            Qt.callLater(() => root.focusRequested());
        }
    }

    // Keyboard help for the scan and popup shortcuts.
    KeyboardHelp {
        objectName: "networkKeyboardHelp"
        width: parent.width
        visible: root.helpOpen && !root.passwordMode
        config: root.config
        entries: root.helpEntries()
    }

    // Bottom connection status and scan controls.
    Item {
        objectName: "networkFooter"
        width: parent.width
        height: Math.max(footerStatus.implicitHeight, scanButton.height) + root.spacing
        visible: !root.passwordMode && !root.actionMode && !root.helpOpen

        PanelSeparator {
            config: root.config
            anchors.top: parent.top
        }

        Text {
            id: footerStatus
            anchors.left: parent.left
            anchors.verticalCenter: scanButton.verticalCenter
            visible: !root.helpHintVisible
            renderType: Text.NativeRendering
            color: root.config.muted
            font.pointSize: root.config.textSizeSmall
            text: root.footerStatusText()
        }

        ShellButton {
            objectName: "networkHelpButton"
            anchors.left: parent.left
            anchors.verticalCenter: scanButton.verticalCenter
            visible: root.helpHintVisible
            config: root.config
            text: "? Help"
            compact: true
            quiet: true
            onClicked: root.helpOpen = !root.helpOpen
        }

        ShellIconButton {
            id: scanButton
            iconText: "󰑐"
            objectName: "networkScanButton"
            config: root.config
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: root.spacing
            compact: true
            iconSize: root.config.iconSize * 0.78
            quiet: true
            enabled: scanState.canScan
            text: scanState.requested ? "Stop" : "Scan"
            onClicked: scanState.toggle()
        }
    }
}
