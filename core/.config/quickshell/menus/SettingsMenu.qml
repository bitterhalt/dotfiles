pragma ComponentBehavior: Bound

import "../components"
import "SettingsPages.js" as SettingsPages
import "settings"
import QtQuick
import Quickshell
import Quickshell.Wayland

// One settings window: a filter field above a single scrolling list, with each
// section (Audio, Appearance, …) separated by a rule and heading. Sections are
// described by data (`sections`) and drawn by the same delegates. Most apply
// instantly through Settings.setValue() / SettingsService. Two sections are
// saved with Apply instead: Idle (custom timeouts, validated together) and
// Theming (`staged`: color rows edit a draft, because saving regenerates the
// Hellwal colors; rows marked `live`, such as opacity, bypass the draft and
// save immediately).
Item {
    id: root

    required property var config
    required property var idleService
    required property var settingsService
    required property var wallpaperController
    required property var targetScreen
    property var menuScreen: null
    property bool opened: false
    property string errorText: ""
    property string noteText: ""
    property string filterText: ""

    // Edited values of the Theming draft; written by Apply, dropped when the
    // window closes or the filter changes the visible content.
    property var draft: ({})
    property bool themingPending: false
    property bool themingAttempted: false
    property bool idleAttempted: false
    // Section delegates, kept by index so the window can scroll to one.
    property var sectionItems: []
    // The Idle section draws its own controls; Apply needs to reach it.
    property var idlePage: null

    readonly property var sections: SettingsPages.sections
    readonly property int visibleSectionCount: {
        let count = 0;
        for (const section of sections) {
            if (sectionMatches(section))
                count++;
        }
        return count;
    }
    // Cap the list at most of the screen so the status line stays in view.
    readonly property real screenHeight: {
        const screen = menuScreen || targetScreen;
        return screen ? screen.height : 800;
    }
    readonly property real listHeight: {
        const cap = Math.max(240, screenHeight * 0.8 - filterBar.height - footerItem.height);
        const minimum = filterText !== "" ? 120 : 0;
        return Math.min(Math.max(listContent.implicitHeight, minimum), cap);
    }

    function open(screen, sectionId) {
        menuScreen = screen || targetScreen;
        errorText = "";
        noteText = "";
        idleAttempted = false;
        filterField.text = "";
        filterText = "";
        beginDraft();
        const index = sections.findIndex(entry => entry.id === sectionId);
        opened = true;
        Qt.callLater(() => {
            if (index >= 0)
                scrollToSection(index);
            else
                list.contentY = 0;
            card.forceActiveFocus();
        });
    }

    function close() {
        opened = false;
        themingPending = false;
        themingAttempted = false;
        idleAttempted = false;
        noteText = "";
    }

    function toggle(screen) {
        opened ? close() : open(screen);
    }

    function handleAction(action) {
        if (action === "open")
            open(targetScreen);
        else if (action === "close")
            close();
        else
            toggle(targetScreen);
    }

    function clearFilter() {
        filterField.text = "";
        filterText = "";
        list.contentY = 0;
    }

    // Section lookup by setting name, used by valueOf()/save() now that there
    // is no per-page row list.
    function sectionFor(name) {
        for (const section of sections) {
            if (section.rows.some(row => row.name === name))
                return section;
        }
        return undefined;
    }

    function rowFor(name) {
        const section = sectionFor(name);
        return section ? section.rows.find(row => row.name === name) : undefined;
    }

    function matches(text) {
        const query = filterText.trim().toLowerCase();
        return query === "" || String(text).toLowerCase().indexOf(query) >= 0;
    }

    function headerMatches(section) {
        if (matches(section.label) || matches(section.id))
            return true;
        return section.keywords !== undefined && section.keywords.some(term => matches(term));
    }

    // A section stays visible when its header or any of its rows match.
    function sectionMatches(section) {
        if (filterText.trim() === "" || headerMatches(section))
            return true;
        return section.rows.some(row => matches(row.label) || matches(row.name));
    }

    // Rows keep their conditional visibility, and narrow to matching rows unless
    // the whole section matched by name.
    function rowVisible(row, section) {
        const condition = !row.when || valueOf(row.when.name) === row.when.value;
        if (!condition)
            return false;
        if (filterText.trim() === "" || headerMatches(section))
            return true;
        return matches(row.label) || matches(row.name);
    }

    function clampScroll(y) {
        return Math.max(0, Math.min(Math.max(0, list.contentHeight - list.height), y));
    }

    function scrollToSection(index) {
        const item = sectionItems[index];
        if (item)
            list.contentY = clampScroll(item.y - config.panelPadding);
    }

    // Ctrl+J / Ctrl+K move to the next or previous visible section.
    function jumpSection(forward) {
        const visible = [];
        for (let index = 0; index < sections.length; index++) {
            if (sectionMatches(sections[index]))
                visible.push(index);
        }
        if (visible.length === 0)
            return;
        const anchor = list.contentY + config.panelPadding + 2;
        let target;
        if (forward) {
            target = visible.find(index => sectionItems[index] && sectionItems[index].y > anchor);
            if (target === undefined)
                target = visible[0];
        } else {
            let previous;
            for (const index of visible) {
                if (sectionItems[index] && sectionItems[index].y < anchor - 2)
                    previous = index;
                else
                    break;
            }
            target = previous !== undefined ? previous : visible[visible.length - 1];
        }
        scrollToSection(target);
        const item = sectionItems[target];
        if (item) {
            const next = item.nextItemInFocusChain(true);
            if (next)
                next.forceActiveFocus(Qt.TabFocusReason);
        }
    }

    // Keep the focused control inside the visible part of the scrolling list.
    function ensureFocusVisible() {
        const item = card.Window.window.activeFocusItem;
        if (!item)
            return;
        const point = item.mapToItem(list.contentItem, 0, 0);
        if (point.y < 0 || point.y > list.contentHeight)
            return;
        const bottom = point.y + item.height;
        if (point.y < list.contentY)
            list.contentY = clampScroll(point.y - config.panelPadding);
        else if (bottom > list.contentY + list.height)
            list.contentY = clampScroll(bottom - list.height + config.panelPadding);
    }

    // Rows marked live skip the staged draft and save immediately.
    function isLive(name) {
        const row = rowFor(name);
        return row !== undefined && row.live === true;
    }

    function isStaged(name) {
        const section = sectionFor(name);
        return section !== undefined && section.staged === true;
    }

    // Staged rows read and write the draft unless a row is live; workspace
    // layout and bar visibility live in SettingsService, everything else in
    // Settings.
    function valueOf(name) {
        if (isStaged(name) && !isLive(name))
            return draft[name];
        if (name === "workspaceLayout")
            return settingsService.workspaceLayout;
        if (name === "barVisible")
            return settingsService.barVisible;
        return config.values[name];
    }

    function save(name, value) {
        if (isStaged(name) && !isLive(name)) {
            errorText = "";
            draft = Object.assign({}, draft, {
                [name]: value
            });
            return true;
        }
        // Rows with `also` write several settings from one control, such as the
        // combined bar/OSD opacity, in a single validated file write.
        const row = rowFor(name);
        const companions = row && Array.isArray(row.also) ? row.also : [];
        if (companions.length > 0) {
            const pairs = {
                [name]: value
            };
            for (const companion of companions)
                pairs[companion] = value;
            errorText = config.setValues(pairs);
            return errorText === "";
        }
        if (name === "workspaceLayout")
            errorText = settingsService.saveWorkspaceLayout(value);
        else if (name === "barVisible")
            errorText = settingsService.saveBarVisible(value);
        else
            errorText = config.setValue(name, value);
        return errorText === "";
    }

    // Apply buttons and Ctrl+Enter.
    function applyTheming() {
        if (wallpaperController.busy)
            return;
        themingAttempted = false;
        errorText = settingsService.saveHellwalSettings(draft.hellwalMode, Number(draft.hellwalDarkOffset), Number(draft.hellwalBrightOffset), draft.hellwalBackgroundMode, draft.hellwalBackgroundColor, Number(draft.hellwalGrayScale));
        noteText = "";
        themingPending = errorText === "";
        if (themingPending) {
            themingAttempted = true;
            wallpaperController.refreshHellwal();
        }
    }

    function applyIdle() {
        if (!idlePage)
            return;
        idleAttempted = true;
        errorText = idlePage.apply();
        noteText = idlePage.noteText;
    }

    function applyAll() {
        applyIdle();
        if (errorText === "")
            applyTheming();
    }

    function beginDraft() {
        themingPending = false;
        themingAttempted = false;
        draft = {
            hellwalMode: settingsService.hellwalMode,
            hellwalDarkOffset: settingsService.hellwalDarkOffset,
            hellwalBrightOffset: settingsService.hellwalBrightOffset,
            hellwalGrayScale: settingsService.hellwalGrayScale,
            hellwalBackgroundMode: settingsService.hellwalBackgroundMode,
            hellwalBackgroundColor: settingsService.hellwalBackgroundColor
        };
    }

    function statusIsError() {
        if (errorText !== "")
            return true;
        if (themingAttempted && wallpaperController.errorText !== "")
            return true;
        return idleAttempted && idleService.errorText !== "";
    }

    // Real status takes precedence; otherwise stay quiet.
    function statusText() {
        if (errorText !== "")
            return errorText;
        if (themingAttempted) {
            if (wallpaperController.busy)
                return "Generating colors…";
            if (wallpaperController.errorText !== "")
                return wallpaperController.errorText;
        }
        if (idleAttempted && idleService.errorText !== "")
            return idleService.errorText;
        return noteText;
    }

    // Tab order and Up/Down follow the same focus chain.
    function focusStep(forward) {
        const item = card.Window.window.activeFocusItem;
        const next = item ? item.nextItemInFocusChain(forward) : null;
        if (next)
            next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason);
    }

    Component.onCompleted: beginDraft()

    // Report the end of a Theming apply once the Hellwal run has finished.
    Connections {
        target: root.wallpaperController

        function onBusyChanged() {
            if (root.wallpaperController.busy || !root.themingPending)
                return;
            root.themingPending = false;
            root.noteText = root.wallpaperController.errorText === "" ? "Colors updated" : "";
        }
    }

    PopupIpcHandler {
        target: "settings"
        handleAction: action => root.handleAction(action)
    }

    PanelWindow {
        id: menuWindow

        screen: root.menuScreen || root.targetScreen
        visible: popupMotion.surfaceVisible
        implicitWidth: card.implicitWidth
        implicitHeight: card.implicitHeight
        anchors.top: true
        anchors.left: true
        margins.top: root.config.popupGap
        margins.left: screen ? Math.max(0, Math.round((screen.width - width) / 2)) : 0
        color: "transparent"
        exclusiveZone: 0
        focusable: root.opened
        WlrLayershell.namespace: "slim-barpopup"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        PopupMotion {
            id: popupMotion

            duration: 150
            surfaceHeight: menuWindow.height
            shown: root.opened
            animationsEnabled: root.config.popupAnimations
            animationType: "fade"
        }

        PopoutPanel {
            id: card

            enabled: root.opened
            opacity: popupMotion.contentOpacity
            transform: Translate {
                y: popupMotion.contentOffset
            }
            config: root.config
            contentWidth: 560
            padding: 0
            spacing: 0
            focus: true

            // Up/Down move through the whole list; typing jumps into the filter.
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                    root.focusStep(event.key === Qt.Key_Down);
                    event.accepted = true;
                } else if ((event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) === 0 && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
                    filterField.forceActiveFocus();
                    filterField.text = filterField.text + event.text;
                    filterField.cursorPosition = filterField.text.length;
                    event.accepted = true;
                }
            }

            Shortcut {
                sequence: "Escape"
                onActivated: {
                    if (root.filterText !== "")
                        root.clearFilter();
                    else
                        root.close();
                }
            }

            Shortcut {
                sequence: "Ctrl+F"
                enabled: root.opened
                onActivated: filterField.forceActiveFocus()
            }

            Shortcut {
                sequences: ["Ctrl+Return", "Ctrl+Enter"]
                enabled: root.opened
                onActivated: root.applyAll()
            }

            // Section jumps that also work while a text field has focus.
            Shortcut {
                sequences: ["Ctrl+J", "Ctrl+Down"]
                onActivated: root.jumpSection(true)
            }

            Shortcut {
                sequences: ["Ctrl+K", "Ctrl+Up"]
                onActivated: root.jumpSection(false)
            }

            Item {
                id: bodyArea

                width: parent.width
                height: filterBar.height + list.height

                Item {
                    id: filterBar

                    anchors.top: parent.top
                    width: parent.width
                    height: filterField.implicitHeight + root.config.panelPadding * 2

                    ShellTextField {
                        id: filterField

                        anchors.top: parent.top
                        anchors.topMargin: root.config.panelPadding
                        anchors.left: parent.left
                        anchors.leftMargin: root.config.panelPadding
                        anchors.right: parent.right
                        anchors.rightMargin: root.config.panelPadding
                        config: root.config
                        placeholderText: "Filter settings…"
                        font.pointSize: root.config.textSizeMedium
                        onTextChanged: {
                            root.filterText = text;
                            list.contentY = 0;
                        }
                        Keys.onDownPressed: root.focusStep(true)
                    }
                }

                Flickable {
                    id: list

                    anchors.top: filterBar.bottom
                    width: parent.width
                    height: root.listHeight
                    contentWidth: width
                    contentHeight: listContent.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: listContent

                        width: list.width
                        padding: root.config.panelPadding
                        spacing: root.config.previewPadding

                        Repeater {
                            model: root.sections

                            delegate: Column {
                                id: sectionColumn

                                required property var modelData
                                required property int index

                                width: listContent.width - listContent.leftPadding - listContent.rightPadding
                                spacing: root.config.spacingTight
                                visible: root.sectionMatches(sectionColumn.modelData)
                                Component.onCompleted: root.sectionItems[sectionColumn.index] = sectionColumn
                                Component.onDestruction: root.sectionItems[sectionColumn.index] = null

                                SettingsSectionHeader {
                                    width: parent.width
                                    config: root.config
                                    label: sectionColumn.modelData.label
                                }

                                Repeater {
                                    model: sectionColumn.modelData.rows

                                    delegate: SettingControl {
                                        config: root.config
                                        value: root.valueOf(modelData.name)
                                        visible: root.rowVisible(modelData, sectionColumn.modelData)
                                        onSaveRequested: (name, next) => root.save(name, next)
                                    }
                                }

                                IdleSettingsPage {
                                    id: idleSectionPage

                                    config: root.config
                                    idleService: root.idleService
                                    settingsService: root.settingsService
                                    menuScreen: root.menuScreen
                                    active: sectionColumn.modelData.id === "idle"
                                    onApplyRequested: root.applyIdle()
                                    Component.onCompleted: {
                                        if (sectionColumn.modelData.id === "idle")
                                            root.idlePage = idleSectionPage;
                                    }
                                }

                                SettingRow {
                                    visible: sectionColumn.modelData.custom === true || sectionColumn.modelData.staged === true
                                    config: root.config
                                    controlInset: 64

                                    ShellButton {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        config: root.config
                                        outlined: true
                                        hoverSurface: true
                                        enabled: !(sectionColumn.modelData.staged === true && root.wallpaperController.busy)
                                        text: "Apply"
                                        onClicked: sectionColumn.modelData.id === "idle" ? root.applyIdle() : root.applyTheming()
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    renderType: Text.NativeRendering
                    anchors.fill: list
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    visible: root.visibleSectionCount === 0
                    color: root.config.muted
                    font.pointSize: root.config.textSizeMedium
                    text: "No settings match"
                }
            }

            SettingsFooter {
                id: footerItem

                config: root.config
                statusText: root.statusText()
                statusIsError: root.statusIsError()
            }

            // Follow focus so arrow/Tab movement scrolls the list.
            Connections {
                target: card.Window.window
                function onActiveFocusItemChanged() {
                    root.ensureFocusVisible();
                }
            }
        }
    }

    PopupCatcher {
        targetScreen: menuWindow.screen
        visible: menuWindow.visible
        onDismissed: root.close()
    }
}
