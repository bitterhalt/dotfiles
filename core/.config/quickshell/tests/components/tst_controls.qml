import QtQuick
import QtTest
import "../../components"
import "../../settings/settings"

Item {
    id: host
    width: 500
    height: 400

    ControlConfig {
        id: config
    }
    readonly property var controlConfig: config
    Component {
        id: iconButtonComponent
        ShellIconButton {
            config: host.controlConfig
            iconText: "󰑐"
            text: "Scan"
            compact: true
        }
    }
    Component {
        id: buttonComponent
        ShellButton {
            config: host.controlConfig
            text: "Apply"
            width: 120
        }
    }
    Component {
        id: highlightButtonComponent
        ShellButton {
            config: host.controlConfig
            text: "Apply"
            highlightFill: true
            width: 120
        }
    }
    Component {
        id: surfaceButtonComponent
        ShellButton {
            config: host.controlConfig
            text: "Apply"
            hoverSurface: true
            width: 120
        }
    }
    Component {
        id: fieldComponent
        ShellTextField {
            config: host.controlConfig
            width: 200
        }
    }
    Component {
        id: rowComponent
        MenuRow {
            config: host.controlConfig
            label: "Forget"
            keyHint: "[f]"
            width: 240
        }
    }
    Component {
        id: surfaceComponent
        PanelSurface {
            config: host.controlConfig
            width: 200
            height: 100
        }
    }
    Component {
        id: borderlessSurfaceComponent
        PanelSurface {
            config: host.controlConfig
            showBorder: false
            width: 200
            height: 100
        }
    }
    Component {
        id: indicatorComponent
        Item {
            width: 100
            height: 40
            SelectionIndicator {
                objectName: "indicator"
                config: host.controlConfig
                selected: true
            }
        }
    }
    Component {
        id: toggleComponent
        ToggleSwitch {
            config: host.controlConfig
        }
    }
    Component {
        id: separatorComponent
        Item {
            width: 100
            height: 50
            PanelSeparator {
                objectName: "separator"
                config: host.controlConfig
                vertical: true
            }
        }
    }
    Component {
        id: stepperComponent
        ShellStepper {
            config: host.controlConfig
            value: 1
            step: 0.1
            from: 0
            to: 2
        }
    }
    Component {
        id: numberControlComponent
        SettingControl {
            config: host.controlConfig
            modelData: ({
                    kind: "number",
                    name: "barOpacity",
                    label: "Bar opacity",
                    decimals: 2
                })
            value: 1
        }
    }
    Component {
        id: linesControlComponent
        SettingControl {
            config: host.controlConfig
            modelData: ({
                    kind: "integer",
                    name: "launcherLines",
                    label: "Lines"
                })
            value: 7
        }
    }
    Component {
        id: clockControlComponent
        SettingControl {
            config: host.controlConfig
            modelData: ({
                    kind: "text",
                    name: "clockFormat",
                    label: "Clock format"
                })
            value: "HH:mm"
        }
    }
    Component {
        id: iconFontControlComponent
        SettingControl {
            config: host.controlConfig
            modelData: ({
                    kind: "text",
                    name: "iconFontFamily",
                    label: "Icon font",
                    wide: true
                })
            value: "Symbols Nerd Font Mono"
        }
    }
    SignalSpy {
        id: clickSpy
        signalName: "clicked"
    }
    SignalSpy {
        id: toggleSpy
        signalName: "toggled"
    }
    SignalSpy {
        id: movedSpy
        signalName: "moved"
    }

    TestCase {
        name: "SharedControls"
        when: windowShown

        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            clickSpy.target = null;
            clickSpy.clear();
            mouseMove(host, 490, 390);
        }

        function test_button_mouse_keyboard_and_disabled() {
            const button = createTemporaryObject(buttonComponent, host);
            clickSpy.target = button;
            mouseMove(button, 10, 10);
            tryCompare(button, "hovered", true);
            compare(button.background.color.a, 0);
            compare(button.contentItem.color, config.fg);
            mouseClick(button, 10, 10);
            compare(clickSpy.count, 1);
            mouseMove(host, 490, 390);
            host.forceActiveFocus();
            button.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(button, "keyFocused", true);
            keyClick(Qt.Key_Space);
            compare(clickSpy.count, 2);
            compare(button.background.border.color, config.border);
            button.enabled = false;
            mouseClick(button, 10, 10);
            compare(clickSpy.count, 2);
            compare(button.contentItem.color, config.muted);
            verify(button.background.color !== config.selectionBackground);
        }
        function test_button_highlight_fill_uses_selection_colors() {
            const button = createTemporaryObject(highlightButtonComponent, host);
            mouseMove(button, 10, 10);
            tryCompare(button, "hovered", true);
            compare(button.background.color, config.selectionBackground);
            compare(button.background.border.color, config.selectionBackground);
            compare(button.contentItem.color, config.selectionForeground);
        }
        function test_button_hover_surface_keeps_normal_text() {
            const button = createTemporaryObject(surfaceButtonComponent, host);
            mouseMove(button, 10, 10);
            tryCompare(button, "hovered", true);
            compare(button.background.color, Qt.alpha(config.selectionBackground, 0.10));
            compare(button.background.border.color, config.selectionBackground);
            compare(button.contentItem.color, config.fg);
        }
        function test_button_hover_surface_keyboard_focus_uses_muted_border() {
            const button = createTemporaryObject(surfaceButtonComponent, host);
            host.forceActiveFocus();
            button.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(button, "keyFocused", true);
            compare(button.background.border.color, config.border);
        }
        function test_icon_uses_explicit_font_and_button_colors() {
            const button = createTemporaryObject(iconButtonComponent, host);
            const icon = findChild(button, "buttonIcon");
            compare(icon.font.family, config.iconFontFamily);
            compare(icon.font.pointSize, config.iconSize);
            const initialHeight = button.height;
            verify(initialHeight >= 20);
            button.iconSize = 18;
            compare(icon.font.pointSize, 18);
            compare(icon.renderType, Text.QtRendering);
            compare(icon.text, "󰑐");
            verify(button.height > initialHeight);
            verify(button.availableHeight >= button.contentItem.implicitHeight);
            button.forceActiveFocus();
            compare(icon.color, config.fg);
            button.enabled = false;
            compare(icon.color, config.muted);
        }

        function test_standard_button_metrics_and_large_font_growth() {
            const button = createTemporaryObject(buttonComponent, host);
            compare(button.height, 28);
            compare(button.topPadding, 4);
            compare(button.leftPadding, 8);
            fuzzyCompare(button.font.pointSize, config.textSizeMedium, 0.01);
            button.font.pointSize = 28;
            verify(button.height > 28);
            verify(button.availableHeight >= button.contentItem.implicitHeight);
        }

        function test_menu_row_selection_state() {
            const row = createTemporaryObject(rowComponent, host);
            compare(row.height, 32);
            compare(row.children[0].color.a, 0);
            row.selected = true;
            compare(row.children[0].color, config.selectionBackground);
            compare(row.children[2].text, "Forget");
            compare(row.children[4].text, "[f]");
        }

        function test_text_field_editing_selection_and_password() {
            const field = createTemporaryObject(fieldComponent, host);
            compare(field.surfaceColor, Qt.alpha(config.selectionBackground, 0.10));
            compare(field.background.color, field.surfaceColor);
            compare(field.selectedTextColor, config.selectionForeground);
            field.forceActiveFocus();
            keyClick(Qt.Key_A);
            compare(field.text, "a");
            compare(field.background.border.color, config.selectionBackground);
            compare(field.selectionColor, config.selectionBackground);
            field.echoMode = TextInput.Password;
            field.text = "synthetic";
            verify(field.displayText !== field.text);
            field.clear();
            compare(field.text, "");
        }

        function test_search_field_keeps_neutral_border_on_focus() {
            const field = createTemporaryObject(fieldComponent, host);
            field.accentOnFocus = false;
            compare(field.background.border.color, config.border);
            field.forceActiveFocus();
            compare(field.background.border.color, config.border);
            compare(field.surfaceColor, Qt.alpha(config.selectionBackground, 0.10));
        }

        function test_toggle_switch_pointer_and_keyboard() {
            const toggle = createTemporaryObject(toggleComponent, host);
            toggleSpy.target = toggle;
            toggleSpy.clear();
            mouseClick(toggle, 10, 10);
            compare(toggleSpy.count, 1);
            verify(toggle.activeFocus);
            keyClick(Qt.Key_Space);
            compare(toggleSpy.count, 2);
            keyClick(Qt.Key_Return);
            compare(toggleSpy.count, 3);
        }

        function test_toggle_switch_focus_ring_is_keyboard_only() {
            const toggle = createTemporaryObject(toggleComponent, host);
            toggle.keyboard = true;
            const ring = findChild(toggle, "toggleFocusRing");
            verify(ring !== null);
            verify(!ring.visible);
            host.forceActiveFocus();
            toggle.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(ring, "visible", true);
            compare(ring.border.color, config.muted);
            mouseClick(toggle, 10, 10);
            verify(toggle.activeFocus);
            verify(!toggle.keyFocused);
            verify(!ring.visible);
        }

        function test_separator_orientation_and_inset() {
            const holder = createTemporaryObject(separatorComponent, host);
            const separator = findChild(holder, "separator");
            compare(separator.width, 1);
            compare(separator.height, 50);
            compare(separator.color, config.border);
            separator.vertical = false;
            separator.horizontalInset = 6;
            compare(separator.x, 6);
            compare(separator.width, 88);
            compare(separator.height, 1);
        }

        function test_stepper_is_one_focus_stop_and_steps() {
            const stepper = createTemporaryObject(stepperComponent, host);
            movedSpy.target = stepper;
            movedSpy.clear();
            compare(tabStopCount(stepper), 1);
            stepper.forceActiveFocus();
            keyClick(Qt.Key_Right);
            compare(movedSpy.count, 1);
            fuzzyCompare(movedSpy.signalArguments[0][0], 1.1, 0.0001);
            stepper.value = 2;
            keyClick(Qt.Key_Right);
            fuzzyCompare(movedSpy.signalArguments[1][0], 2, 0.0001);
            stepper.value = 0;
            keyClick(Qt.Key_Left);
            fuzzyCompare(movedSpy.signalArguments[2][0], 0, 0.0001);
        }

        function test_stepper_focus_ring_is_keyboard_only() {
            const stepper = createTemporaryObject(stepperComponent, host);
            const ring = findChild(stepper, "stepperFocusRing");
            verify(ring !== null);
            verify(!ring.visible);
            host.forceActiveFocus();
            stepper.forceActiveFocus(Qt.TabFocusReason);
            tryCompare(ring, "visible", true);
            compare(ring.border.color, config.muted);
            mouseClick(stepper, stepper.width - 5, stepper.height / 2);
            verify(stepper.activeFocus);
            verify(!stepper.keyFocused);
            verify(!ring.visible);
        }

        function test_number_field_formats_and_parses_decimals() {
            const control = createTemporaryObject(numberControlComponent, host);
            compare(control.formatText("number", 1), "1.00");
            compare(control.formatText("number", 0.85), "0.85");
            compare(control.formatText("number", "bad"), "");
            compare(control.parseText("number", "0.85"), 0.85);
            compare(control.parseText("number", "1"), 1);
            verify(isNaN(control.parseText("number", "")));
            verify(isNaN(control.parseText("number", "abc")));
        }

        function test_number_field_fits_short_values() {
            const normal = createTemporaryObject(numberControlComponent, host);
            verify(normal.fieldWidth >= normal.minFieldWidth);
            verify(normal.fieldWidth < 56);
            compare(normal.controlInset, normal.fieldWidth);
        }

        function test_short_integer_field_stays_compact() {
            const lines = createTemporaryObject(linesControlComponent, host);
            compare(lines.fieldWidth, lines.minFieldWidth);
            verify(lines.fieldWidth <= 32);
            compare(lines.controlInset, lines.fieldWidth);
            lines.value = 30;
            verify(lines.fieldWidth > 28);
            verify(lines.fieldWidth <= 40);
        }

        function test_text_field_width_follows_content() {
            const clock = createTemporaryObject(clockControlComponent, host);
            verify(clock.fieldWidth >= clock.minFieldWidth);
            verify(clock.fieldWidth < 72);
            compare(clock.controlInset, clock.fieldWidth);
            const iconFont = createTemporaryObject(iconFontControlComponent, host);
            verify(iconFont.fieldWidth > clock.fieldWidth);
            verify(iconFont.fieldWidth <= iconFont.maxFieldWidth);
            compare(iconFont.controlInset, iconFont.fieldWidth);
        }

        function tabStopCount(item) {
            let count = item.activeFocusOnTab ? 1 : 0;
            for (const child of item.children || [])
                count += tabStopCount(child);
            return count;
        }

        function test_surface_and_selection_geometry() {
            const surface = createTemporaryObject(surfaceComponent, host);
            compare(surface.color, config.bg);
            compare(surface.radius, config.popupRadius);
            compare(surface.border.color, config.border);
            compare(surface.border.width, 1);
            const borderless = createTemporaryObject(borderlessSurfaceComponent, host);
            compare(borderless.border.width, 0);
            const parent = createTemporaryObject(indicatorComponent, host);
            const indicator = findChild(parent, "indicator");
            compare(indicator.height, 34);
            indicator.verticalInset = 6;
            compare(indicator.height, 28);
            indicator.selected = false;
            verify(!indicator.visible);
        }
    }
}
