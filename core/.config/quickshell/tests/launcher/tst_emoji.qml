import QtQuick
import QtTest
import "../../launcher/Emoji.js" as Emoji
import "../../launcher/Scorer.js" as Scorer

TestCase {
    name: "LauncherEmoji"

    readonly property var entries: [
        {
            emoji: "❤️‍🔥",
            name: "heart on fire"
        },
        {
            emoji: "🧑‍🚒",
            name: "firefighter"
        },
        {
            emoji: "🎆",
            name: "fireworks"
        },
        {
            emoji: "🔥",
            name: "fire"
        },
        {
            emoji: "🐱",
            name: "cat"
        }
    ]

    function names(rows) {
        return rows.map(entry => entry.name);
    }

    function test_exact_first_and_stable_ties() {
        compare(names(Emoji.search(entries, "fire", 100)), ["fire", "firefighter", "fireworks", "heart on fire"]);
        compare(Emoji.search(entries, "🔥", 100)[0].emoji, "🔥");
    }

    function test_order_independent_words() {
        compare(names(Emoji.search(entries, "fire heart", 100)), ["heart on fire"]);
        compare(names(Emoji.search(entries, "  HEA   FI  ", 100)), ["heart on fire"]);
        compare(Emoji.search(entries, "fire cat", 100).length, 0);
        compare(Emoji.search(entries, "fier", 100).length, 0);
        verify(Scorer.scoreEmoji("fire", "fire") > Scorer.scoreEmoji("firefighter", "fire"));
    }

    function test_sort_before_limit() {
        const many = [];
        for (let i = 0; i < 110; ++i)
            many.push({
                emoji: "x" + i,
                name: "heart on fire " + i
            });
        many.push({
            emoji: "🔥",
            name: "fire"
        });
        const found = Emoji.search(many, "fire", 100);
        compare(found.length, 100);
        compare(found[0].name, "fire");
    }

    function test_empty_browse_recent_first() {
        compare(names(Emoji.browse(entries, [], 100)), names(entries));
        compare(names(Emoji.browse(entries, ["🐱", "🔥"], 100)), ["cat", "fire", "heart on fire", "firefighter", "fireworks"]);
        compare(names(Emoji.browse(entries, ["missing", "🔥", "🔥"], 2)), ["fire", "heart on fire"]);
        compare(Emoji.browse([], ["🔥"], 100).length, 0);
    }

    function test_history_validation_and_bound() {
        compare(Emoji.parseHistory("bad JSON"), []);
        compare(Emoji.parseHistory('{"history":["🔥"]}'), []);
        compare(Emoji.parseHistory('["🔥",null,"",42,"🔥","🐱"]'), ["🔥", "🐱"]);
        const many = [];
        for (let i = 0; i < 30; ++i)
            many.push("emoji" + i);
        compare(Emoji.normalizeHistory(many).length, 20);
        compare(Emoji.normalizeHistory(["🐱"].concat(["🔥", "🐱"])), ["🐱", "🔥"]);
    }

    function test_indexed_app_ranking() {
        const firefox = Scorer.buildApplicationIndex({
            name: "Firefox"
        });
        compare(Scorer.scoreApplicationIndexed(firefox, "firefox", Scorer.tokenize("firefox")), 10000);
        compare(Scorer.scoreApplicationIndexed(firefox, "fire", Scorer.tokenize("fire")), 5000);
    }

    function test_indexed_app_scoring_uses_all_fields() {
        const entries = [
            {
                name: "Firefox",
                genericName: "Web Browser",
                comment: "Browse the web",
                id: "firefox.desktop",
                keywords: ["Internet", "browser"]
            },
            {
                name: "Thunderbird",
                genericName: "Mail Client",
                comment: "Read and write emails",
                id: "thunderbird.desktop",
                keywords: ["email", "mail"]
            },
            {
                name: "GNOME Terminal",
                genericName: "Terminal Emulator",
                comment: "Use the command line",
                id: "org.gnome.Terminal.desktop",
                keywords: []
            },
            {
                name: "Files",
                genericName: "",
                comment: "Access and organize files",
                id: "org.gnome.Nautilus.desktop",
                keywords: ["file manager", "folders"]
            }
        ];
        const cases = [[0, "browser", 400], [0, "internet", 300], [1, "mail", 800], [2, "org.gnome", 350], [3, "folders", 300]];
        for (const [index, query, expected] of cases) {
            const indexed = Scorer.buildApplicationIndex(entries[index]);
            compare(Scorer.scoreApplicationIndexed(indexed, query, Scorer.tokenize(query)), expected, entries[index].name + " / " + query);
        }
    }
}
