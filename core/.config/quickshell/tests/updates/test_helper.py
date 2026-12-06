"""Offline tests for update detection. Every command and network call is mocked."""

import contextlib
import importlib.util
import io
import json
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

HELPER = Path(__file__).resolve().parents[2] / "updates/updates-helper.py"
helper_spec = importlib.util.spec_from_file_location("updates_helper", HELPER)
updates = importlib.util.module_from_spec(helper_spec)
sys.modules[helper_spec.name] = updates
helper_spec.loader.exec_module(updates)


PACMAN = """\
linux 6.12.1.arch1-1 -> 6.12.2.arch1-1
mesa 1:24.3.1-1 -> 1:24.3.2-1
"""

YAY = """\
yay-bin 12.4.2-1 -> 12.4.3-1 2 days ago
aur/spotify 1:1.2.50.441-1 -> 1:1.2.51.442-1
spotify 1:1.2.50.441-1 -> 1:1.2.51.442-1
"""

APT = """\
Inst libc6 [2.36-9+deb12u3] (2.36-9+deb12u4 Debian:12.5/stable [amd64])
Inst linux-image [6.1.0-18] (6.1.0-21 Debian:12.5/stable [amd64])
Conf libc6 (2.36-9+deb12u4 Debian:12.5/stable [amd64])
"""

DNF = """\
Last metadata expiration check: 0:01:02 ago on Tue 17 Nov 2026.
kernel.x86_64                          6.12.3-200.fc41          updates
python3.11.noarch                      3.11.9-1.fc41            updates
Obsoleting Packages
oldpkg.x86_64                          1.0                      @System
"""


class UpdateHelperTests(unittest.TestCase):
    def test_os_release_detection(self):
        self.assertTrue(updates.is_arch('ID=arch\n'))
        self.assertTrue(updates.is_arch('ID=endeavouros\nID_LIKE=arch\n'))
        self.assertTrue(updates.is_arch('ID=manjaro\nID_LIKE="arch"\n'))
        self.assertFalse(updates.is_arch('ID=debian\nID_LIKE=debian\n'))
        self.assertFalse(updates.is_arch(""))

    def test_version_update_parser(self):
        self.assertEqual(
            updates.parse_version_updates(PACMAN),
            [
                {"name": "linux", "old": "6.12.1.arch1-1", "new": "6.12.2.arch1-1"},
                {"name": "mesa", "old": "1:24.3.1-1", "new": "1:24.3.2-1"},
            ],
        )
        self.assertEqual(
            updates.parse_version_updates(YAY),
            [
                {"name": "yay-bin", "old": "12.4.2-1", "new": "12.4.3-1"},
                {"name": "spotify", "old": "1:1.2.50.441-1", "new": "1:1.2.51.442-1"},
            ],
        )

    def test_apt_parser_ignores_configure_lines(self):
        self.assertEqual(
            updates.parse_apt(APT),
            [
                {"name": "libc6", "old": "2.36-9+deb12u3", "new": "2.36-9+deb12u4"},
                {"name": "linux-image", "old": "6.1.0-18", "new": "6.1.0-21"},
            ],
        )

    def test_dnf_parser_strips_arch_and_skips_obsoletes(self):
        self.assertEqual(
            updates.parse_dnf(DNF),
            [
                {"name": "kernel", "old": "", "new": "6.12.3-200.fc41"},
                {"name": "python3.11", "old": "", "new": "3.11.9-1.fc41"},
            ],
        )

    def test_flatpak_and_snap_merge_installed_versions(self):
        flatpak = updates.parse_flatpak_updates(
            "org.mozilla.firefox\t121.0\norg.gnome.Builder\t46.1\n",
            "org.mozilla.firefox\t120.0\norg.gnome.Builder\t46.0\n",
        )
        self.assertEqual(
            flatpak,
            [
                {"name": "org.mozilla.firefox", "old": "120.0", "new": "121.0"},
                {"name": "org.gnome.Builder", "old": "46.0", "new": "46.1"},
            ],
        )

        snap = updates.parse_snap_updates(
            "Name Version Rev Size Publisher Notes\n"
            "firefox 121.0 123 100MB mozilla -\n"
            "core22 20240101 456 80MB canonical -\n",
            "Name Version Rev Tracking Publisher Notes\n"
            "firefox 120.0 120 latest/stable mozilla -\n"
            "core22 20231201 400 latest/stable canonical -\n",
        )
        self.assertEqual(
            snap,
            [
                {"name": "firefox", "old": "120.0", "new": "121.0"},
                {"name": "core22", "old": "20231201", "new": "20240101"},
            ],
        )

    def test_pipx_json_and_human_formats(self):
        envelope = {
            "data": {
                "packages": [
                    {
                        "package": "yt-dlp",
                        "version": "2024.1",
                        "latest_version": "2024.2",
                    },
                    {
                        "package": "pinned",
                        "version": "1",
                        "latest_version": "2",
                        "pinned": True,
                    },
                    {
                        "package": "injected",
                        "version": "1",
                        "latest_version": "2",
                        "injected": True,
                    },
                ]
            }
        }
        self.assertEqual(
            updates.parse_pipx(json.dumps(envelope)),
            [{"name": "yt-dlp", "old": "2024.1", "new": "2024.2"}],
        )
        self.assertEqual(
            updates.parse_pipx(
                "yt-dlp: 2024.1 -> 2024.2\n"
                "pinned [pinned]: 1 -> 2\n"
                "injected (injected in app): 1 -> 2\n"
            ),
            [{"name": "yt-dlp", "old": "2024.1", "new": "2024.2"}],
        )

    def fake_which(self, installed):
        def which(name):
            return "/usr/bin/" + name if name in installed else None

        return which

    def test_aur_helper_preference_and_manager_jobs(self):
        installed = {"yay", "paru", "pacman", "flatpak", "pipx"}
        with patch.object(updates.shutil, "which", side_effect=self.fake_which(installed)):
            self.assertEqual(updates.find_aur_helper(), "yay")
            jobs = updates.manager_jobs(True, "yay")
            self.assertEqual([job[0] for job in jobs], ["pacman", "aur", "flatpak", "pipx"])

        with patch.object(updates.shutil, "which", side_effect=self.fake_which({"pacman", "flatpak"})):
            self.assertEqual(updates.find_aur_helper(), "")
            jobs = updates.manager_jobs(True, "")
            self.assertEqual([job[0] for job in jobs], ["pacman", "flatpak"])
            self.assertEqual(
                [job[0] for job in updates.manager_jobs(False, "")],
                ["flatpak"],
            )

    def test_check_reports_managers_and_failures(self):
        jobs = [
            ("pacman", "Pacman", lambda: ([{"name": "linux", "old": "1", "new": "2"}], "")),
            ("aur", "AUR", lambda: ([{"name": "spotify", "old": "1", "new": "2"}], "")),
            ("flatpak", "Flatpak", lambda: (_ for _ in ()).throw(RuntimeError("offline"))),
            ("pipx", "pipx", lambda: ([], "")),
        ]
        with patch.object(updates, "read_os_release", return_value="ID=arch"), \
                patch.object(updates, "find_aur_helper", return_value="yay"), \
                patch.object(updates, "manager_jobs", return_value=jobs):
            report = updates.check(parallel=False)

        self.assertTrue(report["ok"])
        self.assertNotIn("arch", report)
        self.assertNotIn("news", report)
        self.assertEqual([manager["id"] for manager in report["managers"]],
                         ["pacman", "aur", "flatpak", "pipx"])
        self.assertTrue(any("Flatpak" in notice["text"] and notice["level"] == "error"
                            for notice in report["notices"]))

    def test_upgrade_script_is_valid_bash(self):
        script = HELPER.parent / "upgrade.sh"
        result = subprocess.run(["bash", "-n", str(script)],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        text = script.read_text()
        for manager in ("yay", "paru", "pacman", "apt-get", "dnf", "snap", "flatpak", "pipx"):
            self.assertIn(manager, text)
        self.assertNotIn("--noconfirm", text)

    def test_main_check_prints_json(self):
        report = {"ok": True, "managers": [], "notices": []}
        output = io.StringIO()
        with patch.object(updates, "check", return_value=report), \
                contextlib.redirect_stdout(output):
            self.assertEqual(updates.main(["check"]), 0)
        self.assertEqual(json.loads(output.getvalue()), report)


if __name__ == "__main__":
    unittest.main()
