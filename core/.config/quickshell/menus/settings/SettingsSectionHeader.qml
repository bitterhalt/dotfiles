import QtQuick

// Section divider in the settings list: a centered label between two hairlines,
// so each area reads like "──── Audio ────".
Item {
    id: root

    required property var config
    property string label: ""

    implicitHeight: labelItem.implicitHeight

    Rectangle {
        anchors.left: parent.left
        anchors.right: labelItem.left
        anchors.rightMargin: root.config.spacingControl
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: root.config.border
    }

    Text {
        id: labelItem

        renderType: Text.NativeRendering
        anchors.centerIn: parent
        color: root.config.muted
        font.pointSize: root.config.textSizeMedium
        font.weight: Font.Medium
        text: root.label
    }

    Rectangle {
        anchors.left: labelItem.right
        anchors.leftMargin: root.config.spacingControl
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: root.config.border
    }
}
