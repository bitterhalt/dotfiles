import QtQuick
import QtQuick.Layouts

// Clickable section header with rules on both sides and a chevron after the
// title. Hover and keyboard focus mirror the tab highlight: a filled
// selectionBackground pill with selectionForeground text. Callers own the
// expanded state and toggle it in response to `toggled`.
MouseArea {
    id: root

    required property var config
    required property string text
    required property bool expanded

    signal toggled

    Layout.fillWidth: true
    Layout.preferredHeight: headerRow.implicitHeight
    activeFocusOnTab: true
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    onClicked: root.toggled()
    Keys.onReturnPressed: event => {
        root.toggled();
        event.accepted = true;
    }
    Keys.onSpacePressed: event => {
        root.toggled();
        event.accepted = true;
    }

    readonly property bool highlighted: root.containsMouse || root.activeFocus

    RowLayout {
        id: headerRow

        anchors.fill: parent
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: root.config.border
        }

        Item {
            Layout.preferredWidth: label.implicitWidth + chevron.implicitWidth + 8
            Layout.preferredHeight: Math.max(label.implicitHeight, chevron.implicitHeight) + 8

            Rectangle {
                anchors.fill: parent
                radius: root.config.popupRadius
                color: root.highlighted ? root.config.selectionBackground : "transparent"
            }

            RowLayout {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    id: label

                    objectName: root.objectName ? root.objectName + "Label" : ""
                    renderType: Text.NativeRendering
                    text: root.text
                    color: root.highlighted ? root.config.selectionForeground : root.config.muted
                    font.weight: Font.DemiBold
                    font.family: root.config.textFontFamily
                    font.pointSize: root.config.textSizeSmall
                }

                Text {
                    id: chevron

                    objectName: root.objectName ? root.objectName + "Chevron" : ""
                    renderType: Text.NativeRendering
                    text: root.expanded ? "󰅃" : "󰅀"
                    color: root.highlighted ? root.config.selectionForeground : root.config.muted
                    font.family: root.config.iconFontFamily
                    font.pointSize: root.config.textSizeMedium
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: root.config.border
        }
    }
}
