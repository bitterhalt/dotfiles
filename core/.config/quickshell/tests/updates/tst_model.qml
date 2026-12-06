import QtQuick
import QtTest
import "../../updates/UpdateModel.js" as Model

TestCase {
    name: "UpdateModel"

    readonly property var config: ({
            textSizeMedium: 12,
            textSizeSmall: 10
        })

    function report() {
        return {
            ok: true,
            checked: 1700000000,
            managers: [
                {
                    id: "pacman",
                    label: "Pacman",
                    packages: [
                        {
                            name: "linux",
                            old: "6.12.1",
                            new: "6.12.2"
                        },
                        {
                            name: "mesa",
                            old: "1:24.3.1",
                            new: "1:24.3.2"
                        }
                    ]
                },
                {
                    id: "aur",
                    label: "AUR",
                    packages: [
                        {
                            name: "spotify",
                            old: "1",
                            new: "2"
                        }
                    ]
                },
                {
                    id: "flatpak",
                    label: "Flatpak",
                    packages: []
                }
            ],
            notices: [
                {
                    level: "error",
                    text: "Flatpak: offline"
                },
                {
                    level: "note",
                    text: "Pacman: using sync database"
                }
            ]
        };
    }

    function test_counts() {
        const value = report();
        compare(Model.total(value), 3);
        compare(Model.packages(value).length, 3);
        compare(Model.total({
            managers: []
        }), 0);
        compare(Model.total(null), 0);
        compare(Model.packages({
            managers: [
                {
                    id: "x"
                }
            ]
        }).length, 0);
    }

    function test_error_notice_detection() {
        verify(Model.hasErrorNotice(report()));
        verify(!Model.hasErrorNotice({
            notices: [
                {
                    level: "note",
                    text: "a"
                }
            ]
        }));
        verify(!Model.hasErrorNotice({}));
        verify(!Model.hasErrorNotice(null));
    }

    function test_header_labels() {
        compare(Model.headerLabel(null, true), "Checking for updates…");
        compare(Model.headerLabel(null, false), "Updates");
        compare(Model.headerLabel({
            managers: [
                {
                    id: "pacman",
                    label: "Pacman",
                    packages: [
                        {
                            name: "a"
                        }
                    ]
                }
            ]
        }), "1 Update Available");
        compare(Model.headerLabel(report()), "3 Updates Available");
        compare(Model.headerLabel({
            managers: [],
            notices: [
                {
                    level: "error",
                    text: "a"
                }
            ]
        }), "Could not check all managers");
        compare(Model.headerLabel({
            managers: [],
            notices: []
        }), "System up to date");
    }

    function test_rows_list_packages_without_manager_headers() {
        const rows = Model.rows(report());
        compare(rows.map(row => row.kind), ["package", "package", "package", "notice", "notice"]);
        compare(rows[0].name, "linux");
        compare(rows[0].old, "6.12.1");
        compare(rows[0].new, "6.12.2");
        compare(rows[2].name, "spotify");
        compare(rows[3].level, "error");
        compare(rows[4].level, "note");
        verify(!rows.some(row => row.kind === "section"));
        verify(!rows.some(row => row.name === "Flatpak"));
    }

    function test_rows_normalize_missing_fields() {
        const rows = Model.rows({
            managers: [
                {
                    id: "pipx",
                    packages: [
                        {
                            name: null,
                            old: null
                        },
                        {
                            name: "x",
                            new: 2
                        }
                    ]
                }
            ],
            notices: [
                {
                    text: "Only text"
                }
            ]
        });
        compare(rows[0].name, "");
        compare(rows[0].old, "");
        compare(rows[0].new, "");
        compare(rows[1].name, "x");
        compare(rows[1].new, "2");
        compare(rows[2].level, "note");
        compare(Model.rows(null), []);
        compare(Model.rows({}), []);
    }

    function test_row_and_list_heights() {
        compare(Model.rowHeight(config, "package"), 22);
        compare(Model.rowHeight(config, "notice"), 22);
        compare(Model.rowHeight({
            textSizeMedium: 9,
            textSizeSmall: 8
        }, "package"), 20);
        compare(Model.rowHeight({
            textSizeMedium: 9,
            textSizeSmall: 8
        }, "notice"), 22);
        compare(Model.rowHeight({}, "package"), 22);
        compare(Model.listHeight([
            {
                kind: "package"
            },
            {
                kind: "package"
            }
        ], config, 2), 46);
        compare(Model.listHeight([], config, 2), 0);
        compare(Model.listHeight([
            {
                kind: "package"
            }
        ], config, 0), 22);
    }

    function test_popup_height_budget() {
        compare(Model.popupMaxHeight(1080, 16), 810);
        compare(Model.popupMaxHeight(300, 16), 225);
        compare(Model.popupMaxHeight(200, 16), 220);
        compare(Model.popupMaxHeight(0, 16), 640);

        const layout = {
            panelPadding: 12,
            spacingControl: 8
        };
        compare(Model.listMaxHeight(810, layout, 24, 40), 706);

        const many = [];
        for (let i = 0; i < 500; i++)
            many.push({
                kind: "package"
            });
        compare(Model.listViewportHeight(many, config, 706, 2), 706);
        compare(Model.listViewportHeight(many.slice(0, 4), config, 706, 2), 94);
        compare(Model.listViewportHeight([], config, 706, 2), 48);
    }

    function test_scroll_keys_stay_in_bounds() {
        compare(Model.clampScroll(-10, 1000, 300), 0);
        compare(Model.clampScroll(120, 1000, 300), 120);
        compare(Model.clampScroll(5000, 1000, 300), 700);
        compare(Model.clampScroll(400, 200, 300), 0);
        compare(Model.pageStep(300, 22), 278);
        compare(Model.pageStep(10, 22), 22);
    }
}
