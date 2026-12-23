import QtQuick
import "../../../components"

Item {
    id: root

    required property var config
    required property var barWindow

    visible: false

    property string statusText: ""
    property bool toastShown: false

    function show(message): void {
        statusText = message;
        toastShown = true;
        toastTimer.restart();
    }

    BarToast {
        config: root.config
        targetScreen: root.barWindow.screen
        shown: root.toastShown
        surfaceWidth: 160
        iconText: "󱐋"
        title: "Idle timer"
        subtitle: root.statusText
    }

    Timer {
        id: toastTimer

        interval: 5000
        repeat: false
        onTriggered: root.toastShown = false
    }
}
