import QtQuick

Item {
    id: root

    required property var config
    required property var entry
    property bool selected: false
    readonly property string label: {
        const snippet = String(root.entry.preview || "").replace(/[\r\n\t]+/g, " ").trim();
        return snippet !== "" ? snippet : (root.entry.isImage ? "Image" : "Text");
    }

    Rectangle {
        anchors.fill: parent
        radius: 5
        color: root.selected ? config.selectionBackground : "transparent"
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        color: root.selected ? config.selectionForeground : config.selectionBackground
        font.family: config.iconFontFamily
        font.pointSize: config.iconSize
        text: root.entry.isImage ? "󰋩" : "󰉢"
    }

    Text {
        objectName: "clipboardHistoryLabel"
        renderType: Text.NativeRendering
        anchors.left: parent.left
        anchors.leftMargin: 42
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        color: root.selected ? config.selectionForeground : config.fg
        font.pointSize: config.textSizeMedium
        elide: Text.ElideRight
        text: root.label
    }
}
