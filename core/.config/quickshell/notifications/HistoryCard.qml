pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import "../components"
import "HistoryModel.js" as HistoryModel

Rectangle {
    id: root

    required property var config
    required property var notification
    property bool selected: false
    property bool critical: false
    property bool expanded: false
    readonly property color criticalTextColor: config.criticalYellow
    readonly property bool highlighted: selected || hover.hovered
    readonly property int expandedBodyLineLimit: 8
    readonly property int edgePadding: 16
    readonly property int appIconSize: 34
    readonly property int iconGap: 12
    readonly property bool expandableBody: bodyText.truncated || bodyText.text.length > 80 || actionEntries.length > 0 || expanded
    property string timeLabel: ""
    property string appIconSource: ""
    property var actionEntries: []
    readonly property bool showIcon: root.appIconSource !== "" && (thumbnail.status === Image.Loading || thumbnail.status === Image.Ready)

    signal picked
    signal expandRequested
    signal actionRequested(var entry)

    readonly property real collapsedHeight: HistoryModel.collapsedCardHeight(config)
    implicitHeight: Math.ceil(Math.max(collapsedHeight, content.implicitHeight + 20))
    radius: config.popupRadius
    clip: true
    color: Qt.alpha(config.selectionBackground, 0.10)
    border.width: 0

    SelectionIndicator {
        objectName: "historySelectionIndicator"
        config: root.config
        selected: root.selected
        anchors.leftMargin: root.border.width
        verticalInset: 4
    }

    HoverHandler {
        id: hover
        objectName: "historyHoverHandler"
    }
    TapHandler {
        onTapped: {
            const wasSelected = root.selected;
            root.picked();
            const tappedBeforeActions = !root.expanded || point.position.y < content.y + actions.y;
            if (root.expandableBody && (!wasSelected || root.actionEntries.length === 0 || tappedBeforeActions))
                root.expandRequested();
        }
    }

    // Real notification icon on the right; no placeholder when one is missing.
    Item {
        id: imageBox
        objectName: "historyIconBox"

        anchors.right: parent.right
        anchors.rightMargin: root.showIcon ? root.edgePadding : 0
        anchors.verticalCenter: parent.verticalCenter
        width: root.showIcon ? root.appIconSize : 0
        height: root.appIconSize
        visible: root.showIcon

        Image {
            id: thumbnail
            objectName: "historyAppIcon"
            anchors.fill: parent
            source: root.appIconSource
            sourceSize.width: Math.ceil(root.appIconSize * Screen.devicePixelRatio * 2)
            sourceSize.height: Math.ceil(root.appIconSize * Screen.devicePixelRatio * 2)
            fillMode: Image.PreserveAspectFit
            smooth: true
            asynchronous: true
            visible: status === Image.Ready
        }
    }

    Column {
        id: content
        objectName: "historyCardContent"
        x: root.edgePadding
        y: 10
        width: Math.max(0, parent.width - x - (root.showIcon ? root.appIconSize + root.iconGap + root.edgePadding : root.edgePadding))
        spacing: config.spacingTight

        // Summary and timestamp share the first line, followed by the message body.
        Item {
            width: parent.width
            height: Math.max(title.implicitHeight, timestamp.implicitHeight, 18)

            // Measure the raw title outside the Text item so the available
            // width never depends on the elided Text's own layout state.
            TextMetrics {
                id: titleMetrics
                font: title.font
                text: title.text
            }

            Text {
                id: title
                objectName: "historyTitle"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(titleMetrics.boundingRect.width, Math.max(0, parent.width - timestamp.implicitWidth - (expandHint.visible ? expandHint.implicitWidth + 14 : 8)))
                renderType: Text.NativeRendering
                textFormat: Text.PlainText
                text: root.notification ? HistoryModel.singleLine(root.notification.summary) || "Notification" : ""
                color: root.critical ? root.criticalTextColor : config.fg
                font.pointSize: config.textSizeNormal
                font.weight: Font.Medium
                wrapMode: Text.NoWrap
                maximumLineCount: 1
                elide: Text.ElideRight
            }

            Text {
                id: timestamp
                anchors.left: title.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                renderType: Text.NativeRendering
                text: root.timeLabel
                color: root.highlighted ? config.fg : config.muted
                font.pointSize: config.textSizeSmall
            }

            Text {
                id: expandHint
                objectName: "historyExpandHint"
                anchors.left: timestamp.right
                anchors.leftMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                visible: root.expandableBody
                color: root.highlighted ? config.selectionBackground : config.muted
                font.family: config.iconFontFamily
                font.pointSize: config.iconSize * 0.95
                text: root.expanded ? "󰅃" : "󰅀"
            }
        }

        Text {
            id: bodyText
            objectName: "historyBodyText"
            width: parent.width
            visible: text.length > 0
            renderType: Text.NativeRendering
            textFormat: Text.PlainText
            text: root.notification ? root.notification.body || "" : ""
            color: root.highlighted ? config.fg : config.muted
            font.pointSize: config.textSizeMedium
            wrapMode: Text.Wrap
            maximumLineCount: root.expanded ? root.expandedBodyLineLimit : 1
            elide: root.expanded ? Text.ElideNone : Text.ElideRight
        }

        Item {
            width: parent.width
            height: Math.max(1, config.textSizeMedium * 1.35)
            visible: !root.expanded && bodyText.text.length === 0
        }

        // Actions are revealed with the expanded message, not on selection.
        Flow {
            id: actions
            width: parent.width
            spacing: 6
            visible: root.expanded
            Repeater {
                model: root.selected && root.expanded ? root.actionEntries : []
                delegate: Rectangle {
                    id: actionButton
                    required property var modelData
                    objectName: "historyAction-" + modelData.key
                    width: Math.min(actions.width, caption.implicitWidth + 16)
                    height: 26
                    radius: 4
                    color: actionMouse.containsMouse ? config.selectionBackground : Qt.alpha(config.selectionBackground, 0.12)
                    Text {
                        id: caption
                        anchors.centerIn: parent
                        width: Math.max(0, parent.width - 16)
                        renderType: Text.NativeRendering
                        textFormat: Text.PlainText
                        text: (actionButton.modelData.key ? "[" + actionButton.modelData.key + "] " : "") + actionButton.modelData.label
                        color: actionMouse.containsMouse ? config.selectionForeground : config.fg
                        font.pointSize: config.textSizeMedium
                        elide: Text.ElideRight
                    }
                    MouseArea {
                        id: actionMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.actionRequested(actionButton.modelData)
                    }
                }
            }
        }
    }
}
