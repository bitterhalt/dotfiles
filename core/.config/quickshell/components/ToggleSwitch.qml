import QtQuick

Item {
    id: control

    required property var config
    property bool checked: false
    // Opt in to Tab focus; clicking always focuses the switch.
    property bool keyboard: false

    signal toggled

    // Plain Items have no focusReason, so a pointer press records its own flag
    // to keep the focus ring for keyboard navigation only.
    property bool pointerFocused: false
    readonly property bool keyFocused: keyboard && activeFocus && !pointerFocused

    implicitWidth: 32
    implicitHeight: 18
    activeFocusOnTab: keyboard
    Keys.onSpacePressed: {
        pointerFocused = false;
        control.toggled();
    }
    Keys.onReturnPressed: {
        pointerFocused = false;
        control.toggled();
    }
    onActiveFocusChanged: {
        if (!activeFocus)
            pointerFocused = false;
    }

    // Keyboard focus ring; matches the ShellButton focus outline.
    Rectangle {
        objectName: "toggleFocusRing"

        anchors.fill: parent
        anchors.margins: -3
        radius: height / 2
        color: "transparent"
        border.width: 1
        border.color: control.config.muted
        visible: control.keyFocused
    }

    // Track and thumb; checked controls the thumb position and track fill.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: control.checked ? control.config.selectionBackground : control.config.border
    }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        y: 2
        x: control.checked ? 16 : 2
        color: control.checked ? control.config.selectionForeground : control.config.muted
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            control.pointerFocused = true;
            control.forceActiveFocus(Qt.MouseFocusReason);
            control.toggled();
        }
    }
}
