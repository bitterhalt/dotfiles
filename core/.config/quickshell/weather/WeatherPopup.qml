import QtQuick
import QtQuick.Layouts
import "../components"

FocusScope {
    id: root

    required property var config
    required property var weatherData

    // Weather keeps its own proportions, independently of text sizing.
    property real mainIconSize: config.iconSize * 3
    property real mainTemperatureSize: config.fontSize * 2.8
    property real forecastIconSize: config.iconSize * 1.3
    property real detailIconSize: config.iconSize
    property real moonIconSize: config.iconSize * 0.8

    signal closeRequested

    // Forecast visibility survives popup recreation; popups are destroyed on close.
    property bool forecastExpanded: false

    // Detail rows live in a two-column uniform grid inside the content
    // margins. Derive their value cap from the fixed popup width: reading any
    // layout-managed width back into a layout child makes Qt abort with
    // "Detected recursive rearrange".
    readonly property int contentMargin: 16
    readonly property int detailColumnSpacing: 14
    readonly property real detailValueMaxWidth: (width - contentMargin * 2 - detailColumnSpacing) / 2 * 0.62

    implicitWidth: 360
    implicitHeight: content.implicitHeight + 32
    width: implicitWidth
    height: implicitHeight
    focus: true
    Component.onCompleted: Qt.callLater(() => {
        return forceActiveFocus();
    })
    Keys.onPressed: event => {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;

        if (event.key === Qt.Key_F5) {
            if (!weatherData.refreshing && !event.isAutoRepeat)
                weatherData.refresh(true);

            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            root.closeRequested();
            event.accepted = true;
        }
    }

    PanelSurface {
        anchors.fill: parent
        config: root.config
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.contentMargin
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Icon {
                text: "󰍎"
                color: config.selectionBackground
            }

            Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: root.weatherData.result.place || "Weather"
                font.weight: Font.DemiBold
                font.family: config.textFontFamily
                font.pointSize: config.textSizeNormal
                elide: Text.ElideRight
            }

            ShellButton {
                objectName: "weatherRefreshHint"
                text: root.weatherData.refreshing ? "Refreshing…" : "F5 Refresh"
                config: root.config
                compact: true
                quiet: true
                focusPolicy: Qt.NoFocus
                font.family: config.textFontFamily
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            Rectangle {
                Layout.preferredWidth: 78
                Layout.preferredHeight: 78
                radius: config.popupRadius
                color: Qt.alpha(config.selectionBackground, 0.1)

                Text {
                    objectName: "weatherConditionIcon"
                    anchors.centerIn: parent
                    text: root.weatherData.result.icon || "✨"
                    font.pointSize: root.mainIconSize
                    font.family: config.textFontFamily
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 0

                Label {
                    objectName: "weatherTemperature"
                    Layout.fillWidth: true
                    text: root.weatherData.result.available ? root.weatherData.result.temperature + "°C" : "N/A"
                    font.pointSize: root.mainTemperatureSize
                    font.family: config.textFontFamily
                    font.weight: Font.Bold
                }

                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    color: config.muted
                    font.pointSize: config.textSizeSmall
                    text: root.weatherData.result.available ? root.weatherData.result.condition + " · Feels like " + root.weatherData.result.feels + "°" : root.weatherData.refreshing ? "Loading weather…" : "Weather unavailable"
                }
            }
        }

        Separator {}

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            uniformCellWidths: true
            columnSpacing: root.detailColumnSpacing
            rowSpacing: 6

            Detail {
                icon: "󰖌"
                label: "Humidity"
                value: root.weatherData.result.humidity + "%"
            }

            Detail {
                icon: "󰖝"
                label: "Wind"
                value: root.weatherData.result.wind + " km/h " + root.weatherData.result.windDirection
            }

            Detail {
                icon: "󰈈"
                label: "Visibility"
                value: root.weatherData.result.visibility + " km"
            }

            Detail {
                icon: "󰖙"
                label: "UV index"
                value: String(root.weatherData.result.uv)
            }

            Detail {
                icon: "󰖜"
                label: "Sunrise"
                value: root.weatherData.result.sunrise || ""
            }

            Detail {
                icon: "󰖛"
                label: "Sunset"
                value: root.weatherData.result.sunset || ""
            }

            RowLayout {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.preferredHeight: 20
                spacing: 5

                Icon {
                    objectName: "weatherMoonIcon"
                    visible: !!root.weatherData.result.moon
                    text: root.weatherData.result.moon ? root.weatherData.result.moon.icon : ""
                    font.family: config.textFontFamily
                    font.pointSize: root.moonIconSize * 1.30
                }

                Label {
                    text: "Moon"
                    color: config.muted
                    font.pointSize: config.textSizeSmall
                }

                Label {
                    objectName: "weatherMoonName"
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.pointSize: config.textSizeSmall
                    text: root.weatherData.result.moon ? root.weatherData.result.moon.name : "Moon information unavailable"
                }

                Label {
                    objectName: "weatherMoonIllumination"
                    Layout.preferredWidth: 34
                    Layout.rightMargin: 6
                    horizontalAlignment: Text.AlignRight
                    font.pointSize: config.textSizeSmall
                    text: root.weatherData.result.moon ? root.weatherData.result.moon.illumination + "%" : ""
                }
            }
        }

        ExpanderHeader {
            objectName: "weatherForecastToggle"
            config: root.config
            text: "7-DAY FORECAST"
            expanded: root.forecastExpanded
            onToggled: root.forecastExpanded = !root.forecastExpanded
        }

        Repeater {
            model: root.forecastExpanded ? (root.weatherData.result.forecast || []) : []

            delegate: Rectangle {
                id: forecastRow

                required property var modelData
                required property int index

                objectName: "weatherForecast-" + index
                Layout.fillWidth: true
                implicitHeight: 28
                radius: config.popupRadius
                color: Qt.alpha(config.selectionBackground, index % 2 === 0 ? 0.1 : 0.05)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 10

                    Label {
                        Layout.preferredWidth: 34
                        text: forecastRow.modelData.day
                        font.weight: Font.DemiBold
                        font.pointSize: config.textSizeMedium
                    }

                    Label {
                        objectName: "weatherForecastIcon-" + forecastRow.index
                        Layout.preferredWidth: 28
                        text: forecastRow.modelData.icon
                        font.pointSize: root.forecastIconSize
                        font.family: config.textFontFamily
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Label {
                        Layout.fillWidth: true
                        text: forecastRow.modelData.high + "° / " + forecastRow.modelData.low + "°"
                    }

                    Icon {
                        text: "󰖗"
                        color: config.muted
                    }

                    Label {
                        Layout.preferredWidth: 34
                        horizontalAlignment: Text.AlignRight
                        text: forecastRow.modelData.rain + "%"
                        color: config.muted
                    }
                }
            }
        }
    }

    component Label: Text {
        renderType: Text.NativeRendering
        textFormat: Text.PlainText
        color: config.fg
        font.family: config.textFontFamily
        font.pointSize: config.textSizeMedium
    }

    component Icon: Label {
        objectName: "weatherDetailIcon"
        font.family: config.iconFontFamily
        font.pointSize: root.detailIconSize
    }

    component Detail: RowLayout {
        id: detail

        required property string icon
        required property string label
        required property string value

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 5

        Icon {
            text: detail.icon
            color: config.selectionBackground
        }

        Label {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: detail.label
            color: config.muted
            elide: Text.ElideRight
            font.pointSize: config.textSizeSmall
        }

        Item {
            // 62% of one uniform grid cell.
            Layout.maximumWidth: root.detailValueMaxWidth
            implicitWidth: valueLabel.implicitWidth + 12
            implicitHeight: 20

            Label {
                id: valueLabel

                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                text: root.weatherData.result.available ? detail.value : "—"
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideRight
                font.pointSize: config.textSizeSmall
            }
        }
    }

    component Separator: Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: config.border
    }
}
