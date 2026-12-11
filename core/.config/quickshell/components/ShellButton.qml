import QtQuick
import QtQuick.Controls.Basic

Button {
    id: root

    required property var config
    property bool compact: false
    property bool iconOnly: false
    property bool tinted: false
    property bool filled: false
    property bool outlined: false
    property bool destructive: false
    property bool selected: false
    property bool highlightFill: false
    property bool hoverSurface: false
    property bool quiet: false
    readonly property bool keyFocused: activeFocus && focusReason !== Qt.MouseFocusReason
    readonly property bool interacting: enabled && (down || hovered || keyFocused)
    readonly property color surfaceColor: Qt.tint(config.bg, Qt.alpha(config.selectionBackground, 0.10))
    readonly property bool visuallyHighlighted: enabled && (down || hovered || keyFocused || selected || filled)
    property color foregroundColor: {
        if (!enabled)
            return config.muted;
        if (highlightFill)
            return visuallyHighlighted ? config.selectionForeground : quiet ? config.muted : destructive ? config.urgent : config.fg;
        return destructive ? config.urgent : visuallyHighlighted ? config.fg : config.muted;
    }
    property color outlineColor: config.border
    property real cornerRadius: 4

    implicitHeight: Math.max(compact ? 22 : 28, implicitContentHeight + topPadding + bottomPadding)
    implicitWidth: label.implicitWidth + leftPadding + rightPadding
    focusPolicy: Qt.StrongFocus
    hoverEnabled: true
    padding: compact ? 2 : 4
    leftPadding: compact ? 6 : 8
    rightPadding: compact ? 6 : 8
    font.pointSize: compact ? config.textSizeSmall : config.textSizeMedium

    contentItem: Text {
        id: label

        renderType: root.iconOnly ? Text.QtRendering : Text.NativeRendering
        textFormat: Text.PlainText
        text: root.text
        font: root.font
        color: root.foregroundColor
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: root.cornerRadius
        color: root.highlightFill && root.visuallyHighlighted ? root.config.selectionBackground : root.hoverSurface && root.interacting ? root.surfaceColor : root.tinted || root.filled || root.selected ? Qt.alpha(root.config.selectionBackground, 0.12) : "transparent"
        border.width: root.outlined || root.selected || root.keyFocused || (root.highlightFill && root.visuallyHighlighted) || (root.hoverSurface && root.interacting) ? 1 : 0
        border.color: root.keyFocused ? root.config.border : (root.highlightFill && root.visuallyHighlighted) || (root.hoverSurface && root.interacting) ? root.config.selectionBackground : root.selected ? root.config.selectionBackground : root.outlineColor
    }
}
