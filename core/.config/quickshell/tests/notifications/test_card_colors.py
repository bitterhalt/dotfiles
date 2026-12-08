"""Exercise critical toast colors without the Quickshell notification plugin."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tests.qml_support import copy_control_config, run_qml_tests

ROOT = Path(__file__).resolve().parents[2]


class NotificationCardTests(unittest.TestCase):
    def test_critical_toast_keeps_normal_colors_but_yellow_title_and_icon(self):
        with tempfile.TemporaryDirectory(prefix="shell-notification-card-") as directory:
            base = Path(directory)
            source = (ROOT / "notifications/NotificationCard.qml").read_text()
            source = source.replace('import "../components/CriticalColors.js"', 'import "CriticalColors.js"')
            source = source.replace("import Quickshell.Services.Notifications\n", "")
            source = source.replace("import Quickshell\n", "")
            source = source.replace("NotificationUrgency.Critical", "2")
            source = source.replace("Quickshell.iconPath(name, fallback)", "fallback")
            (base / "NotificationCard.qml").write_text(source)
            (base / "HistoryModel.js").write_text((ROOT / "notifications/HistoryModel.js").read_text())
            (base / "CriticalColors.js").write_text((ROOT / "components/CriticalColors.js").read_text())
            copy_control_config(base)
            (base / "tst_notification_card.qml").write_text('''import QtQuick
import QtTest
import "."
Item {
    id: host
    width: 380
    height: 400
    ControlConfig {
        id: config
        bg: "#111111"
        fg: "white"
        muted: "#888888"
        urgent: "red"
        selectionBackground: "#b8865e"
        border: Qt.alpha(selectionBackground, 0.45)
        selectionForeground: "#18120d"
    }
    Component {
        id: cardComponent
        NotificationCard {}
    }
    TestCase {
        name: "NotificationCardColors"
        when: windowShown
        property var card: null
        function notification(urgency) {
            return {
                urgency: urgency,
                appName: "Test",
                summary: "Summary",
                body: "Body",
                actions: [],
                image: "",
                appIcon: ""
            };
        }
        function findText(item, value) {
            if (item.text === value)
                return item;
            for (const child of item.children || []) {
                const match = findText(child, value);
                if (match)
                    return match;
            }
            return null;
        }
        function cleanup() {
            if (card)
                card.destroy();
            wait(0);
            card = null;
        }
        function test_critical_title_and_icon_only() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            card = createTemporaryObject(cardComponent, host, {
                width: 380,
                config: config,
                notification: notification(2)
            });
            verify(card);
            verify(card.critical);
            waitForPolish(host.Window.window);
            compare(card.border.color, config.border);
            compare(findText(card, "Summary").color, card.criticalTextColor);
            compare(findText(card, "Body").color, config.muted);
            const icon = findChild(card, "notificationFallbackIcon");
            verify(icon.visible);
            compare(icon.text, "󰀧");
            compare(icon.color, card.criticalTextColor);
        }
        function test_normal_uses_theme_colors() {
            card = createTemporaryObject(cardComponent, host, {
                width: 380,
                config: config,
                notification: notification(1)
            });
            verify(card);
            verify(!card.critical);
            waitForPolish(host.Window.window);
            compare(card.border.color, config.border);
            compare(findText(card, "Summary").color, config.fg);
            compare(findText(card, "Body").color, config.muted);
            const icon = findChild(card, "notificationFallbackIcon");
            verify(icon.visible);
            compare(icon.text, "󰂚");
            compare(icon.color, config.muted);
        }
        function test_content_fits_at_large_font_scales() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const longBody = {
                urgency: 1,
                appName: "Test",
                summary: "A summary that stays on one line",
                body: "This body is long enough to wrap onto the second line so the worst-case toast height is exercised at every scale.",
                actions: [],
                image: "",
                appIcon: ""
            };
            for (const scale of [0.5, 1, 1.5, 2, 3]) {
                config.fontSize = 10 * scale;
                card = createTemporaryObject(cardComponent, host, {
                    width: 380,
                    config: config,
                    notification: longBody
                });
                verify(card);
                waitForPolish(host.Window.window);
                const content = findChild(card, "notificationContent");
                verify(content !== null);
                verify(content.implicitHeight > 0);
                verify(content.implicitHeight <= card.height, "content " + content.implicitHeight + " exceeds toast " + card.height + " at scale " + scale);
                card.destroy();
                card = null;
                wait(0);
            }
            config.fontSize = 10;
        }
        function test_long_title_stays_on_one_line() {
            failOnWarning(/TypeError|ReferenceError|Binding loop|Unable to assign/);
            const longTitle = {
                urgency: 1,
                appName: "Test",
                summary: "GitHub Copilot is evolving fast. Join GitHub Copilot for free.\\nSecond line that must be flattened.",
                body: "Get an inside look at the latest VS Code and GitHub Copilot.",
                actions: [],
                image: "",
                appIcon: ""
            };
            card = createTemporaryObject(cardComponent, host, {
                width: 380,
                config: config,
                notification: longTitle
            });
            verify(card);
            waitForPolish(host.Window.window);
            const title = findChild(card, "notificationTitle");
            verify(title !== null);
            compare(title.lineCount, 1);
            verify(!title.text.includes("\\n"));
            const content = findChild(card, "notificationContent");
            verify(content.implicitHeight <= card.height);
            const titleBottom = card.mapFromItem(title, 0, title.height).y;
            verify(titleBottom <= card.height);
        }
    }
}
''')
            run_qml_tests(directory)


if __name__ == "__main__":
    unittest.main()
