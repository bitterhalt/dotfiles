import QtQuick
import QtQuick.Controls.Basic

TextField {
    id: root

    required property var config
    // Solid card fill derived from the panel background and the current accent.
    property color surfaceColor: Qt.tint(config.bg, Qt.alpha(config.selectionBackground, 0.10))
    property color outlineColor: config.border
    property real cornerRadius: 4
    // Search prompts keep a neutral border even when focused; settings fields
    // switch to the accent color to show which one is active.
    property bool accentOnFocus: true
    // Fixed height for prompt rows that size against surrounding chrome.
    property real fieldHeight: 0

    implicitHeight: fieldHeight > 0 ? fieldHeight : 32
    renderType: Text.NativeRendering
    color: config.fg
    placeholderTextColor: config.muted
    selectionColor: config.selectionBackground
    selectedTextColor: config.selectionForeground
    font.pointSize: config.textSizeNormal
    selectByMouse: true

    background: Rectangle {
        color: root.surfaceColor
        radius: root.cornerRadius
        border.width: 1
        border.color: root.accentOnFocus && root.activeFocus ? root.config.selectionBackground : root.outlineColor
    }
}
