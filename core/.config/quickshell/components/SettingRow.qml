import QtQuick

// Label on the left; the control children fill the row and anchor themselves,
// usually to the right edge. `stacked` puts the label on its own line above a
// control that is stackedHeight tall.
Item {
    id: root

    required property var config
    property string label: ""
    property bool muted: false
    property bool stacked: false
    property int stackedHeight: 76
    readonly property int stackedOffset: 32
    // Width reserved for the right-hand control so long labels elide first.
    property real controlInset: 0
    // Rows share the section tab's inner inset, so labels line up with the tab
    // text and controls line up with its chevron.
    property real contentInset: config.spacingControl
    default property alias content: area.data

    width: parent ? parent.width : 0
    implicitHeight: stacked ? stackedOffset + stackedHeight : 32

    Text {
        id: labelItem

        renderType: Text.NativeRendering
        x: root.contentInset
        y: root.stacked ? root.config.spacingTight : (root.height - height) / 2
        width: root.stacked ? root.width - root.contentInset * 2 : Math.max(0, root.width - root.contentInset * 2 - root.controlInset - root.config.spacingControl)
        elide: root.stacked ? Text.ElideNone : Text.ElideRight
        color: root.muted ? root.config.muted : root.config.fg
        font.pointSize: root.config.textSizeMedium
        text: root.label
    }

    Item {
        id: area

        anchors.fill: parent
        anchors.leftMargin: root.contentInset
        anchors.rightMargin: root.contentInset
    }
}
