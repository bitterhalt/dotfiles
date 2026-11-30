import QtQuick

// Appearance only: callers own layout, input, window mapping and motion.
Rectangle {
    required property var config
    // Scales the surface fill and border alpha without fading child content.
    property real surfaceOpacity: 1

    color: Qt.alpha(config.bg, config.bg.a * surfaceOpacity)
    border.color: Qt.alpha(config.border, config.border.a * surfaceOpacity)
    border.width: 1
    radius: config.popupRadius
}
