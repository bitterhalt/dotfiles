import QtQuick
import QtTest
import "../../components"

Item {
    id: host

    width: 240
    height: 200

    ControlConfig {
        id: config
    }

    Flickable {
        id: view

        objectName: "view"
        anchors.fill: parent
        contentWidth: width
        contentHeight: 1000
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds

        Item {
            width: view.width
            height: 1000
        }
    }

    ScrollIndicator {
        objectName: "indicator"
        config: config
        flickable: view
        anchors.top: view.top
        anchors.bottom: view.bottom
        anchors.right: view.right
        anchors.rightMargin: 4
    }

    TestCase {
        name: "ScrollIndicator"
        when: windowShown

        property var indicator: null
        property var thumb: null

        function init() {
            failOnWarning(/TypeError|Binding loop|ReferenceError|Unable to assign/);
            view.contentHeight = 1000;
            view.contentY = 0;
            indicator = findChild(host, "indicator");
            thumb = findChild(indicator, "scrollThumb");
            verify(indicator);
            verify(thumb);
            waitForPolish(host.Window.window);
        }

        function test_thumb_tracks_position() {
            verify(indicator.visible);
            compare(indicator.width, 3);
            compare(indicator.height, view.height);
            compare(thumb.height, 40);
            fuzzyCompare(thumb.y, 0, 0.01);

            view.contentY = 300;
            waitForPolish(host.Window.window);
            fuzzyCompare(thumb.y, 60, 0.01);

            view.contentY = 800;
            waitForPolish(host.Window.window);
            fuzzyCompare(thumb.y, 160, 0.01);
            compare(thumb.color, Qt.alpha(config.muted, 0.35));
        }

        function test_hidden_when_content_fits() {
            view.contentHeight = 150;
            waitForPolish(host.Window.window);
            verify(!indicator.visible);

            view.contentHeight = 201;
            waitForPolish(host.Window.window);
            verify(indicator.visible);
            verify(thumb.height >= 24);
        }
    }
}
