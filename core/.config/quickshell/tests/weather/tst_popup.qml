import QtQuick
import QtTest
import "../components"
import "../../weather"

Item {
    id: host
    width: 500
    height: 900
    ControlConfig {
        id: fixtureConfig
        fg: "white"
        muted: "gray"
        bg: "#151515"
        border: "#776655"
        selectionBackground: "#bb9955"
    }
    QtObject {
        id: weather
        property var result: ({
                available: false,
                forecast: []
            })
        property bool refreshing: false
        property bool forecastExpanded: false
        property int calls: 0
        function refresh(force) {
            calls++;
            refreshing = true;
        }
    }
    Component {
        id: popupComponent
        WeatherPopup {
            config: fixtureConfig
            weatherData: weather
            forecastExpanded: weather.forecastExpanded
            onForecastExpandedChanged: weather.forecastExpanded = forecastExpanded
        }
    }
    TestCase {
        name: "WeatherPopup"
        when: windowShown
        property var popup: null
        property int closes: 0
        function init() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign|recursive rearrange/);
            fixtureConfig.fontSize = 10;
            fixtureConfig.iconSize = 10;
            weather.refreshing = false;
            weather.forecastExpanded = false;
            weather.calls = 0;
            weather.result = {
                available: false,
                forecast: []
            };
            closes = 0;
            popup = createTemporaryObject(popupComponent, host);
            verify(popup !== null);
            popup.closeRequested.connect(() => closes++);
            tryVerify(() => popup.activeFocus);
        }
        function test_refresh_and_busy_feedback() {
            const hint = findChild(popup, "weatherRefreshHint");
            compare(hint.text, "F5 Refresh");
            keyClick(Qt.Key_F5);
            compare(weather.calls, 1);
            compare(hint.text, "Refreshing…");
            keyClick(Qt.Key_F5);
            compare(weather.calls, 1);
        }
        function test_escape_and_modifiers() {
            keyClick(Qt.Key_F5, Qt.ControlModifier);
            compare(weather.calls, 0);
            keyClick(Qt.Key_Escape);
            compare(closes, 1);
        }
        function test_refresh_hint_click_does_not_refresh() {
            const hint = findChild(popup, "weatherRefreshHint");
            mouseClick(hint, hint.width / 2, hint.height / 2);
            compare(weather.calls, 0);
        }
        function test_refresh_hint_uses_button_hover_feedback() {
            const hint = findChild(popup, "weatherRefreshHint");
            compare(hint.contentItem.color, fixtureConfig.muted);
            mouseMove(hint, hint.width / 2, hint.height / 2);
            tryCompare(hint, "hovered", true);
            compare(hint.contentItem.color, fixtureConfig.fg);
        }
        function test_icon_and_text_sizes_are_independent() {
            weather.forecastExpanded = true;
            weather.result = {
                available: true,
                temperature: 12,
                moon: {
                    icon: "🌕",
                    name: "Full Moon",
                    illumination: 100
                },
                forecast: [
                    {
                        day: "Mon",
                        icon: "☀",
                        high: 12,
                        low: 5,
                        rain: 20
                    }
                ]
            };
            waitForPolish(host.Window.window);
            const main = findChild(popup, "weatherConditionIcon");
            const temperature = findChild(popup, "weatherTemperature");
            const detail = findChild(popup, "weatherDetailIcon");
            const moon = findChild(popup, "weatherMoonIcon");
            const moonName = findChild(popup, "weatherMoonName");
            const moonIllumination = findChild(popup, "weatherMoonIllumination");
            const forecast = findChild(popup, "weatherForecastIcon-0");
            fixtureConfig.iconSize = 12;
            fuzzyCompare(main.font.pointSize, 36, 0.01);
            fuzzyCompare(detail.font.pointSize, 12, 0.01);
            fuzzyCompare(moon.font.pointSize, 12.48, 0.01);
            compare(moonName.text, "Full Moon");
            compare(moonName.horizontalAlignment, Text.AlignHCenter);
            compare(moonIllumination.text, "100%");
            compare(moonIllumination.horizontalAlignment, Text.AlignRight);
            fuzzyCompare(forecast.font.pointSize, 15.6, 0.01);
            fuzzyCompare(temperature.font.pointSize, 28, 0.01);
            fixtureConfig.fontSize = 12;
            fuzzyCompare(temperature.font.pointSize, 33.6, 0.01);
            fuzzyCompare(main.font.pointSize, 36, 0.01);
            compare(main.font.family, fixtureConfig.textFontFamily);
            compare(temperature.font.family, fixtureConfig.textFontFamily);
            compare(detail.font.family, fixtureConfig.iconFontFamily);
            popup.mainIconSize = 40;
            fuzzyCompare(main.font.pointSize, 40, 0.01);
            popup.mainTemperatureSize = 42;
            fuzzyCompare(temperature.font.pointSize, 42, 0.01);
            fuzzyCompare(detail.font.pointSize, 12, 0.01);
        }
        function test_detail_layout_survives_value_changes() {
            // Regression: capping the value width from the detail row's own
            // width fed layout output back into its input, so Qt logged
            // "Detected recursive rearrange" and aborted the layout pass.
            weather.result = {
                available: true,
                place: "Example",
                icon: "☀",
                temperature: 12,
                condition: "Clear sky",
                feels: 10,
                humidity: 100,
                wind: 1234,
                windDirection: "NNWSSE",
                visibility: 12345,
                uv: 12,
                sunrise: "07:00",
                sunset: "17:00",
                forecast: []
            };
            wait(50);
            // The warning only appears when the details are populated before
            // the layout first runs, so create a second popup for the churn.
            const probe = createTemporaryObject(popupComponent, host);
            verify(probe !== null);
            wait(50);
            for (let i = 0; i < 30; ++i) {
                weather.result = Object.assign({}, weather.result, {
                    wind: 1234 + i,
                    visibility: 12345 + i
                });
                fixtureConfig.fontSize = 8 + (i % 6);
                fixtureConfig.iconSize = 8 + (i % 5);
                wait(10);
            }
            verify(popup.width > 0);
        }
        function test_forecast_starts_collapsed_and_toggles() {
            weather.result = {
                available: true,
                forecast: Array.from({
                    length: 7
                }, () => ({
                            day: "Mon",
                            icon: "☀",
                            high: 12,
                            low: 5,
                            rain: 20
                        }))
            };
            wait(50);
            const toggle = findChild(popup, "weatherForecastToggle");
            const chevron = findChild(popup, "weatherForecastToggleChevron");
            const label = findChild(popup, "weatherForecastToggleLabel");
            verify(toggle !== null);
            verify(chevron !== null);
            verify(label !== null);
            compare(chevron.text, "󰅀");
            verify(findChild(popup, "weatherForecast-0") === null);
            const compactHeight = popup.height;
            mouseMove(host, 1, 1);
            wait(50);
            compare(label.color, fixtureConfig.muted);
            mouseMove(toggle, toggle.width / 2, toggle.height / 2);
            wait(50);
            compare(label.color, fixtureConfig.selectionForeground);
            mouseClick(toggle, toggle.width / 2, toggle.height / 2);
            wait(50);
            compare(chevron.text, "󰅃");
            verify(popup.height > compactHeight);
            verify(findChild(popup, "weatherForecast-0") !== null);
            verify(findChild(popup, "weatherForecast-6") !== null);
            mouseClick(toggle, toggle.width / 2, toggle.height / 2);
            waitForPolish(popup);
            compare(chevron.text, "󰅀");
            verify(findChild(popup, "weatherForecast-0") === null);
        }
        function test_complete_forecast_fits_surface() {
            weather.forecastExpanded = true;
            weather.result = {
                available: true,
                place: "Example",
                icon: "☀",
                temperature: 12,
                condition: "Clear sky",
                feels: 10,
                humidity: 60,
                wind: 15,
                windDirection: "NW",
                visibility: 10,
                uv: 1,
                sunrise: "07:00",
                sunset: "17:00",
                moon: {
                    icon: "🌕",
                    name: "Full Moon",
                    illumination: 100
                },
                forecast: Array.from({
                    length: 7
                }, () => ({
                            day: "Mon",
                            icon: "☀",
                            high: 12,
                            low: 5,
                            rain: 20
                        }))
            };
            wait(50);
            verify(popup.height > 300);
            verify(popup.height < host.height);
            const firstRow = findChild(popup, "weatherForecast-0");
            const lastRow = findChild(popup, "weatherForecast-6");
            verify(firstRow !== null);
            verify(lastRow !== null);
            compare(firstRow.width, popup.width - 32);
            verify(lastRow.mapToItem(popup, 0, lastRow.height).y <= popup.height);
        }
    }
}
