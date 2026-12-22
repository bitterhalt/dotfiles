import "HistoryModel.js" as HistoryModel
import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Services.Notifications

// Toast preview only. Full text and actions belong to notification history.
Rectangle {
    id: root

    required property var config
    property var notification: null
    readonly property int appIconSize: 34
    readonly property bool critical: notification && notification.urgency === NotificationUrgency.Critical
    readonly property color criticalTextColor: config.criticalYellow
    readonly property string iconSource: HistoryModel.appIconSource(root.notification, (name, fallback) => Quickshell.iconPath(name, fallback))
    readonly property bool showIcon: root.iconSource !== "" && (appIcon.status === Image.Loading || appIcon.status === Image.Ready)

    implicitHeight: HistoryModel.toastHeight(config)
    clip: true
    radius: config.popupRadius
    color: config.bg
    border.color: config.selectionBackground
    border.width: 2

    Item {
        id: imageBox

        objectName: "notificationIconBox"
        anchors.right: parent.right
        anchors.rightMargin: root.showIcon ? config.previewPadding : 0
        anchors.verticalCenter: parent.verticalCenter
        width: root.showIcon ? root.appIconSize : 0
        height: root.appIconSize
        visible: root.showIcon

        Image {
            id: appIcon
            objectName: "notificationIcon"

            anchors.fill: parent
            source: root.iconSource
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
        objectName: "notificationContent"

        anchors.left: parent.left
        anchors.leftMargin: config.previewPadding
        anchors.right: imageBox.left
        anchors.rightMargin: config.previewPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: config.spacingControl

        Text {
            objectName: "notificationTitle"
            renderType: Text.NativeRendering
            width: parent.width
            textFormat: Text.PlainText
            color: root.critical ? root.criticalTextColor : config.fg
            font.pointSize: config.textSizeNormal
            font.weight: Font.Medium
            wrapMode: Text.NoWrap
            maximumLineCount: 1
            elide: Text.ElideRight
            text: root.notification ? HistoryModel.singleLine(root.notification.summary) : ""
        }

        Text {
            renderType: Text.NativeRendering
            width: parent.width
            visible: text.length > 0
            color: config.muted
            font.pointSize: config.textSizeMedium
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            text: root.notification ? (root.notification.body || "") : ""
        }
    }
}
