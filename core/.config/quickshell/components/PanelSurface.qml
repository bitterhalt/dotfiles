import QtQuick

// Appearance only: callers own layout, input, window mapping and motion.
Rectangle {
    required property var config
    // Scales the surface fill and border alpha without fading child content.
    property real surfaceOpacity: 1
    // Set false when the window manager draws the frame instead.
    property bool showBorder: true

    color: Qt.alpha(config.bg, config.bg.a * surfaceOpacity)
    border.color: showBorder ? Qt.alpha(config.border, config.border.a * surfaceOpacity) : "transparent"
    border.width: showBorder ? 1 : 0
    radius: config.popupRadius
}
