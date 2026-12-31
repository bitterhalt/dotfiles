pragma ComponentBehavior: Bound

import "../../components"
import "../../services/config/Schema.js" as Schema
import QtQuick

// One settings row: picks the control from `modelData.kind` and delegates saving
// to the owning menu through saveRequested(). The menu keeps valueOf()/save() so
// staged sections and SettingsService-backed values stay in one place.
SettingRow {
    id: root

    required property var modelData
    property var value: undefined
    signal saveRequested(string name, var nextValue)

    readonly property string kind: modelData.kind
    readonly property bool isText: kind === "text" || kind === "integer" || kind === "number" || kind === "list"
    readonly property var range: Schema.bounds(modelData.name) || [-1e9, 1e9]
    readonly property real minFieldWidth: 28
    readonly property real maxFieldWidth: modelData.wide ? 280 : 160
    // Fit the field to the stored text (plus the text margins) and keep room
    // for editing; rows can still pin an exact width with `fieldWidth`.
    readonly property real fieldWidth: {
        if (modelData.fieldWidth !== undefined)
            return modelData.fieldWidth;
        if (!isText)
            return maxFieldWidth;
        const content = Math.ceil(contentMetrics.advanceWidth) + 20;
        return Math.min(maxFieldWidth, Math.max(minFieldWidth, content));
    }

    label: modelData.label
    stacked: kind === "list"
    controlInset: {
        if (kind === "stepper")
            return 136;
        if (kind === "toggle")
            return 32;
        if (kind === "choice") {
            const count = (modelData.options || []).length;
            return count * 84 + Math.max(0, count - 1) * config.spacingControl;
        }
        return isText && !stacked ? fieldWidth : 0;
    }

    TextMetrics {
        id: contentMetrics

        font.pointSize: config.textSizeMedium
        text: root.formatText(root.kind, root.value)
    }

    function formatText(kind, value) {
        if (kind === "number") {
            const number = Number(value);
            return Number.isFinite(number) ? number.toFixed(root.modelData.decimals || 0) : "";
        }
        if (kind === "list")
            return Array.isArray(value) ? value.join(", ") : "";
        return value === undefined || value === null ? "" : String(value);
    }

    function parseText(kind, text) {
        if (kind === "integer")
            return /^\d+$/.test(text.trim()) ? Number(text) : NaN;
        if (kind === "number") {
            const trimmed = text.trim();
            if (trimmed === "")
                return NaN;
            const number = Number(trimmed);
            return Number.isFinite(number) ? number : NaN;
        }
        if (kind === "list")
            return text.split(",").map(item => item.trim()).filter(item => item !== "");
        return text;
    }

    ShellStepper {
        visible: root.kind === "stepper"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        config: root.config
        value: Number(root.value)
        step: root.modelData.step || 1
        factor: root.modelData.factor || 1
        decimals: root.modelData.decimals || 0
        suffix: root.modelData.suffix || ""
        from: root.modelData.from !== undefined ? root.modelData.from : root.range[0]
        to: root.modelData.to !== undefined ? root.modelData.to : root.range[1]
        onMoved: next => root.saveRequested(root.modelData.name, next)
    }

    ToggleSwitch {
        visible: root.kind === "toggle"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        config: root.config
        keyboard: true
        checked: !!root.value
        onToggled: root.saveRequested(root.modelData.name, !checked)
    }

    Row {
        visible: root.kind === "choice"
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: config.spacingControl

        Repeater {
            model: root.modelData.options || []

            delegate: ShellButton {
                required property var modelData

                config: root.config
                outlined: true
                hoverSurface: true
                width: 84
                selected: root.value === modelData.value
                text: modelData.label
                onClicked: root.saveRequested(root.modelData.name, modelData.value)
            }
        }
    }

    // Short fields sit right of the label; lists get a wide wrapped box.
    ShellTextField {
        id: field

        visible: root.isText
        x: root.stacked ? 0 : parent.width - width
        y: root.stacked ? root.stackedOffset : (parent.height - height) / 2
        width: root.stacked ? parent.width : root.fieldWidth
        height: root.stacked ? root.stackedHeight : 28
        config: root.config
        wrapMode: root.stacked ? TextInput.Wrap : TextInput.NoWrap
        verticalAlignment: root.stacked ? TextInput.AlignTop : TextInput.AlignVCenter
        font.pointSize: config.textSizeMedium
        text: root.formatText(root.kind, root.value)
        // Saved on Enter or blur; the stored value is shown again afterwards,
        // which also restores it after a rejected entry.
        onEditingFinished: {
            root.saveRequested(root.modelData.name, root.parseText(root.kind, text));
            text = Qt.binding(() => root.formatText(root.kind, root.value));
        }
    }
}
