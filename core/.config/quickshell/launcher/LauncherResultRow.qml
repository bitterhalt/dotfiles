import QtQuick
import Quickshell
import Quickshell.Widgets
import "Dmenu.js" as Dmenu

// Rendering only. The launcher owns selection and activation.
Item {
    id: root

    required property var config
    required property var entry
    property bool selected: false
    // 1-based Ctrl+<n> hint; 0 hides it.
    property int numberShortcut: 0

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: root.selected ? root.config.muted : "transparent"
    }

    // Small pin at the right edge of pinned app rows.
    Text {
        id: pinMark

        objectName: "launcherPinMark"
        anchors.right: parent.right
        anchors.rightMargin: root.config.panelPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: root.entry.type === "application" && root.entry.pinned === true
        renderType: Text.NativeRendering
        color: root.selected ? root.config.selectionForeground : root.config.muted
        font.family: root.config.iconFontFamily
        font.pointSize: root.config.iconSize * 0.7
        text: "󰐃"
    }

    // Ctrl+<n> hint sits just inside the pin so the pin keeps the edge.
    Text {
        id: numberTip

        objectName: "launcherShortcutNumber"
        anchors.right: parent.right
        anchors.rightMargin: root.config.panelPadding + (pinMark.visible ? pinMark.implicitWidth + root.config.spacingControl : 0)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.numberShortcut > 0
        color: root.selected ? root.config.selectionForeground : root.config.muted
        font.family: root.config.textFontFamily
        font.pointSize: root.config.textSizeSmall
        renderType: Text.NativeRendering
        text: root.numberShortcut
    }

    IconImage {
        anchors.left: parent.left
        anchors.leftMargin: root.config.panelPadding
        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 22
        visible: source.toString() !== ""
        source: root.entry.icon ? Quickshell.iconPath(root.entry.icon, true) : ""
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: root.config.panelPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: root.entry.type === "calculator" || root.entry.type === "file" || root.entry.type === "emoji"
        renderType: Text.NativeRendering
        color: root.selected ? root.config.selectionForeground : root.config.selectionBackground
        font.family: root.entry.type === "emoji" ? root.config.textFontFamily : root.config.iconFontFamily
        font.pointSize: root.entry.type === "emoji" ? root.config.iconSize * 1.5 : root.config.iconSize
        text: root.entry.type === "emoji" ? root.entry.emoji : root.entry.type === "file" ? "󰈔" : "󰃬"
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: root.entry.type === "dmenu" ? root.config.panelPadding : root.config.panelPadding + 26 + root.config.spacingControl
        anchors.right: parent.right
        // Long names elide before reaching the shortcut hint and pin.
        anchors.rightMargin: root.config.panelPadding + (numberTip.visible ? numberTip.implicitWidth + root.config.spacingControl : 0) + (pinMark.visible ? pinMark.implicitWidth + root.config.spacingControl : 0)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0 // Keep the paired title/status lines compact, like device rows.

        Text {
            objectName: "launcherResultTitle"
            renderType: Text.NativeRendering
            width: parent.width
            color: root.selected ? root.config.selectionForeground : root.config.fg
            font.pointSize: root.config.textSizeMedium
            font.family: root.config.textFontFamily
            elide: Text.ElideRight
            textFormat: root.entry.type === "dmenu" ? Text.RichText : Text.AutoText
            text: root.entry.type === "dmenu" ? Dmenu.richTextWithSymbols(root.entry.text, root.config.iconFontFamily) : root.entry.text
        }
    }
}
