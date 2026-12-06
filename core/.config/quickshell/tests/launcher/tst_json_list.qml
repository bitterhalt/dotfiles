import QtQuick
import QtTest
import "../../launcher/JsonList.js" as JsonList

TestCase {
    name: "LauncherJsonList"

    function test_parse_accepts_only_arrays() {
        compare(JsonList.parse('["a","b"]'), ["a", "b"]);
        compare(JsonList.parse("not json"), []);
        compare(JsonList.parse('{"a":1}'), []);
    }

    function test_normalize_keeps_unique_strings() {
        compare(JsonList.normalize(["a", "", 3, "a", "b", null]), ["a", "b"]);
    }

    function test_normalize_applies_limit() {
        compare(JsonList.normalize(["a", "b", "c"], 2), ["a", "b"]);
        compare(JsonList.normalize(["a", "b", "c"]).length, 3);
    }
}
