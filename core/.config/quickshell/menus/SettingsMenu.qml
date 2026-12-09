pragma ComponentBehavior: Bound

import "../components"
import "SettingsPages.js" as SettingsPages
import "settings"
import QtQml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// One settings window: a single scrolling list. Each section starts with a
// tab-like bar that opens and closes it; every section starts closed. A closed
// bar shows its number (1-9 opens it), Ctrl+A opens or closes them all.
// Sections are described by data (`sections`) and drawn by the same delegates.
// Most apply instantly through Settings.setValue() / SettingsService. Two
// sections are saved with Apply instead: Idle (custom timeouts, validated
// together) and Theming (`staged`: color rows edit a draft, because saving
// regenerates the Hellwal colors; rows marked `live`, such as opacity, bypass
// the draft and save immediately).

Item {
    id: root

    required property var config
    required property var idleService
    required property var settingsService
    required property var targetScreen
    property var menuScreen: null
    property bool opened: false
    property string errorText: ""
    property string noteText: ""
    // Section ids the person has opened; kept while the shell runs.
    property var expandedSections: ({})

    // Edited values of the Theming draft; written by Apply and reset on open.
    property var draft: ({})
    property bool themingPending: false
    property bool themingAttempted: false
    property string themingError: ""
    property bool idleAttempted: false
    readonly property bool themingBusy: hellwalProcess.running
    readonly property string helperPath: Quickshell.env("HOME") + "/.config/quickshell/wallpaper/wallpaper-helper.py"
    // Section delegates, kept by index so the window can scroll to one.
    property var sectionItems: []
    // The Idle section draws its own controls; Apply needs to reach it.
    property var idlePage: null

    readonly property var sections: SettingsPages.sections
    // Cap the list at most of the screen so the status line stays in view.
    readonly property real screenHeight: {
        const screen = menuScreen || targetScreen;
        return screen ? screen.height : 800;
    }
    readonly property real listHeight: {
        const cap = Math.max(240, screenHeight * 0.8 - footerItem.height);
        return Math.min(listContent.implicitHeight, cap);
    }

    function open(screen, sectionId) {
        menuScreen = screen || targetScreen;
        errorText = "";
        noteText = "";
        idleAttempted = false;
        beginDraft();
        const index = sections.findIndex(entry => entry.id === sectionId);
        if (index >= 0)
            setExpanded(sectionId, true);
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

    // Every section starts closed until the person opens it.
    function isExpanded(section) {
        return expandedSections[section.id] === true;
    }

    // Number keys: open or close one section, scrolling to it when it opens.
    function toggleSectionAt(index) {
        const section = sections[index];
        if (!section)
            return;
        const open = !isExpanded(section);
        setExpanded(section.id, open);
        if (open)
            Qt.callLater(() => scrollToSection(index));
    }

    // Ctrl+A: open every section, or close them all when they are all open.
    function toggleAll() {
        const open = !sections.every(section => isExpanded(section));
        const next = {};
        for (const section of sections)
            next[section.id] = open;
        expandedSections = next;
    }

    function setExpanded(id, open) {
        expandedSections = Object.assign({}, expandedSections, {
            [id]: open
        });
    }

    // Section lookup by setting name, used by valueOf()/save() across the
    // flat list.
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

    // Rows keep their conditional visibility.
    function rowVisible(row) {
        return !row.when || valueOf(row.when.name) === row.when.value;
    }

    function clampScroll(y) {
        return Math.max(0, Math.min(Math.max(0, list.contentHeight - list.height), y));
    }

    function scrollToSection(index) {
        const item = sectionItems[index];
        if (item)
            list.contentY = clampScroll(item.y - config.panelPadding);
    }

    // Ctrl+J / Ctrl+K move to the next or previous section.
    function jumpSection(forward) {
        const visible = sections.map((section, index) => index);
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
        if (themingBusy)
            return;
        themingAttempted = false;
        themingError = "";
        errorText = settingsService.saveHellwalSettings(draft.hellwalMode, Number(draft.hellwalDarkOffset), Number(draft.hellwalBrightOffset), draft.hellwalBackgroundMode, draft.hellwalBackgroundColor, Number(draft.hellwalGrayScale));
        noteText = "";
        themingPending = errorText === "";
        if (themingPending) {
            themingAttempted = true;
            refreshHellwal();
        }
    }

    function refreshHellwal() {
        const command = ["python3", helperPath, "refresh", "--mode", settingsService.hellwalMode, "--dark-offset", String(settingsService.hellwalDarkOffset), "--bright-offset", String(settingsService.hellwalBrightOffset), "--gray-scale", String(settingsService.hellwalGrayScale)];
        if (settingsService.hellwalBackgroundMode === "fixed")
            command.push("--static-background", settingsService.hellwalBackgroundColor);
        hellwalProcess.command = command;
        hellwalProcess.running = true;
    }

    function handleHellwalReply(text) {
        if (text.trim() === "")
            return;
        try {
            const reply = JSON.parse(text);
            if (!reply.ok)
                themingError = reply.error || "Could not update colors";
        } catch (error) {
            themingError = "Could not read the color helper response";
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
        if (themingAttempted && themingError !== "")
            return true;
        return idleAttempted && idleService.errorText !== "";
    }

    // Real status takes precedence; otherwise stay quiet.
    function statusText() {
        if (errorText !== "")
            return errorText;
        if (themingAttempted) {
            if (themingBusy)
                return "Generating colors…";
            if (themingError !== "")
                return themingError;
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

    Process {
        id: hellwalProcess

        stdout: StdioCollector {
            onStreamFinished: root.handleHellwalReply(text)
        }
        stderr: StdioCollector {
            id: hellwalStderr
        }
        onExited: exitCode => {
            if (exitCode !== 0 && root.themingError === "")
                root.themingError = hellwalStderr.text.trim() || "Could not update colors";
            if (!root.themingPending)
                return;
            root.themingPending = false;
            root.noteText = root.themingError === "" ? "Colors updated" : "";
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
            contentWidth: 460
            padding: 0
            spacing: 0
            focus: true

            // Up/Down move through the whole list.
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
                    root.focusStep(event.key === Qt.Key_Down);
                    event.accepted = true;
                }
            }

            Shortcut {
                sequence: "Escape"
                onActivated: root.close()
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

            Shortcut {
                sequence: "Ctrl+A"
                enabled: root.opened
                onActivated: root.toggleAll()
            }

            // Plain digits open the numbered section. Text fields claim digits
            // themselves, so typing a number never lands here.
            Instantiator {
                model: Math.min(root.sections.length, 9)

                delegate: Shortcut {
                    required property int index

                    sequence: String(index + 1)
                    enabled: root.opened
                    onActivated: root.toggleSectionAt(index)
                }
            }

            Item {
                id: bodyArea

                width: parent.width
                height: list.height

                Flickable {
                    id: list

                    anchors.top: parent.top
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
                        spacing: root.config.spacingControl

                        Repeater {
                            model: root.sections

                            delegate: Column {
                                id: sectionColumn

                                required property var modelData
                                required property int index

                                readonly property bool open: root.isExpanded(sectionColumn.modelData)

                                width: listContent.width - listContent.leftPadding - listContent.rightPadding
                                spacing: root.config.spacingTight
                                Component.onCompleted: root.sectionItems[sectionColumn.index] = sectionColumn
                                Component.onDestruction: root.sectionItems[sectionColumn.index] = null

                                SettingsSectionTab {
                                    width: parent.width
                                    config: root.config
                                    text: sectionColumn.modelData.label
                                    shaded: sectionColumn.index % 2 === 1
                                    expanded: sectionColumn.open
                                    number: sectionColumn.index < 9 ? sectionColumn.index + 1 : 0
                                    onToggled: root.setExpanded(sectionColumn.modelData.id, !sectionColumn.open)
                                }

                                Column {
                                    width: parent.width
                                    spacing: root.config.spacingTight
                                    visible: sectionColumn.open

                                    Repeater {
                                        model: sectionColumn.modelData.rows

                                        delegate: SettingControl {
                                            config: root.config
                                            value: root.valueOf(modelData.name)
                                            visible: root.rowVisible(modelData)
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
                                            enabled: !(sectionColumn.modelData.staged === true && root.themingBusy)
                                            text: "Apply"
                                            onClicked: sectionColumn.modelData.id === "idle" ? root.applyIdle() : root.applyTheming()
                                        }
                                    }
                                }
                            }
                        }
                    }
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
