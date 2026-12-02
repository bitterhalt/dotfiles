import QtQuick

// Status line under the settings list. It only takes space when there is an
// error or a save confirmation to show, and has no separator of its own.
Item {
    id: root

    required property var config
    property string statusText: ""
    property bool statusIsError: false

    readonly property bool showing: statusText !== ""

    width: parent ? parent.width : 0
    height: showing ? status.implicitHeight + config.spacingControl + config.panelPadding : 0

    Text {
        id: status

        renderType: Text.NativeRendering
        anchors.left: parent.left
        anchors.leftMargin: root.config.panelPadding
        anchors.right: parent.right
        anchors.rightMargin: root.config.panelPadding
        anchors.top: parent.top
        anchors.topMargin: root.config.spacingControl
        elide: Text.ElideRight
        color: root.statusIsError ? root.config.urgent : root.config.muted
        font.pointSize: root.config.textSizeSmall
        text: root.statusText
    }
}
