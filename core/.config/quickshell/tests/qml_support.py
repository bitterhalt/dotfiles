"""Shared helpers for QML tests run against ephemeral offscreen fixtures."""

import os
from pathlib import Path
import subprocess

from tests.run import qml_runner


ROOT = Path(__file__).resolve().parents[1]


def copy_control_config(directory):
    """Copy the shared fixture config beside a test's other QML files."""
    (Path(directory) / "ControlConfig.qml").write_text(
        (ROOT / "tests/components/ControlConfig.qml").read_text()
    )


CONNECTIONS_MODULES = {
    "bluetooth": ("Bluetooth.qml", "Model.js"),
    "network": ("Network.qml", "Model.js"),
}

CONNECTIONS_COMPONENTS = ("PanelSurface.qml",)


def copy_connections_fixture(directory):
    """Mirror the network and Bluetooth module trees so relative imports resolve.

    Quickshell imports are stripped and replaced with inert local stubs, so no
    test ever talks to BlueZ, NetworkManager or the live shell.
    """
    base = Path(directory)
    app = base / "app"
    components = app / "components"
    components.mkdir(parents=True)
    for name in CONNECTIONS_COMPONENTS:
        (components / name).write_text((ROOT / "components" / name).read_text())
    (components / "ShellToolTip.qml").write_text(
        (ROOT / "tests/fixtures/ShellToolTip.qml").read_text()
    )
    for package, names in CONNECTIONS_MODULES.items():
        target = app / "bar/modules" / package
        target.mkdir(parents=True)
        for name in names:
            source = (ROOT / "bar/modules" / package / name).read_text()
            if name.endswith(".qml"):
                source = "\n".join(line for line in source.splitlines()
                                   if not line.startswith("import Quickshell"))
                source = 'import "."\n' + source
            (target / name).write_text(source)
    # The modules instantiate these popups lazily. Inert doubles keep the
    # indicator tests focused on the bar widget without loading the whole
    # popup tree (and its PopoutPanel / NetworkPage / BluetoothPage deps).
    (app / "bar/modules/bluetooth/BluetoothPopup.qml").write_text(
        "import QtQuick\nItem { property var config; property var popupManager; "
        "property var bluetoothService; property string selectedAddress: \"\" }"
    )
    (app / "bar/modules/network/NetworkPopup.qml").write_text(
        "import QtQuick\nItem { property var config; property var popupManager; property var networkService }"
    )
    bluetooth = app / "bar/modules/bluetooth"
    (bluetooth / "qmldir").write_text("singleton Quickshell 1.0 Quickshell.qml\n")
    (bluetooth / "Quickshell.qml").write_text(
        'pragma Singleton\nimport QtQuick\nQtObject { function iconPath(name) { return ""; } }'
    )
    (bluetooth / "IconImage.qml").write_text(
        'import QtQuick\nItem { property int implicitSize: 18; property url source: "" }'
    )
    network = app / "bar/modules/network"
    (network / "qmldir").write_text("singleton Networking 1.0 Networking.qml\n")
    (network / "Networking.qml").write_text(
        "pragma Singleton\nimport QtQuick\nQtObject { property bool wifiEnabled: true }"
    )
    (network / "WifiSecurityType.qml").write_text(
        "import QtQuick\nQtObject { enum Security { Open, WpaPsk } }"
    )
    copy_control_config(base)
    return base


def run_qml_tests(directory, timeout=20):
    """Run all QML tests in directory, raising with the full log on failure."""
    runner = qml_runner()
    if not runner:
        raise RuntimeError("qmltestrunner not found; install Qt Test or set QMLTESTRUNNER.")
    result = subprocess.run(
        [runner, "-input", str(directory), "-o", "-,txt"],
        env={**os.environ, "QT_QPA_PLATFORM": "offscreen"},
        capture_output=True, text=True, timeout=timeout,
    )
    if result.returncode != 0:
        raise AssertionError(result.stdout + result.stderr)
    return result
