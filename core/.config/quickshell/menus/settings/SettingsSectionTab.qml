import QtQuick

// Section heading drawn like a weather forecast row: a rounded, softly tinted
// bar with the label on the left. The right edge shows the key that opens the
// section while it is closed (like the launcher's number hints) and an arrow
// once it is open. Hover and keyboard focus use the tab highlight
// (selectionBackground with selectionForeground text). Callers own the expanded
// state and flip it in response to `toggled`.
Rectangle {
    id: root

    required property var config
    required property string text
    // Alternates the tint between neighbouring bars, like the forecast rows.
    property bool shaded: false
    property bool expanded: true
    // Key that opens this section; 0 shows the closed arrow instead.
    property int number: 0
    readonly property bool highlighted: hover.containsMouse || activeFocus

    signal toggled

    implicitHeight: Math.max(28, label.implicitHeight + 8)
    radius: config.popupRadius
    color: highlighted ? config.selectionBackground : Qt.alpha(config.selectionBackground, shaded ? 0.05 : 0.1)
    activeFocusOnTab: true
    Keys.onReturnPressed: event => {
        root.toggled();
        event.accepted = true;
    }
    Keys.onSpacePressed: event => {
        root.toggled();
        event.accepted = true;
    }

    Text {
        id: label

        renderType: Text.NativeRendering
        anchors.left: parent.left
        anchors.leftMargin: root.config.spacingControl
        anchors.verticalCenter: parent.verticalCenter
        color: root.highlighted ? root.config.selectionForeground : root.config.fg
        font.family: root.config.textFontFamily
        font.pointSize: root.config.textSizeMedium
        font.weight: Font.DemiBold
        text: root.text
    }

    Text {
        objectName: "settingsSectionNumber"
        renderType: Text.NativeRendering
        anchors.right: parent.right
        anchors.rightMargin: root.config.spacingControl
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.expanded && root.number > 0
        color: root.highlighted ? root.config.selectionForeground : root.config.muted
        font.family: root.config.textFontFamily
        font.pointSize: root.config.textSizeSmall
        text: root.number
    }

    Text {
        renderType: Text.NativeRendering
        anchors.right: parent.right
        anchors.rightMargin: root.config.spacingControl
        anchors.verticalCenter: parent.verticalCenter
        visible: root.expanded || root.number === 0
        color: root.highlighted ? root.config.selectionForeground : root.config.muted
        font.family: root.config.iconFontFamily
        font.pointSize: root.config.textSizeMedium
        text: root.expanded ? "󰅃" : "󰅀"
    }

    MouseArea {
        id: hover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
