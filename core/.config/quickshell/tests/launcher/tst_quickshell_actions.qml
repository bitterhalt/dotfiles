import QtQuick
import QtTest
import "../../components"

TestCase {
    name: "QuickshellActions"

    QuickshellActions {
        id: builtin
    }

    function test_entries_are_quickshell_actions() {
        const actions = builtin.actions;
        compare(actions.length, 11);
        for (let i = 0; i < actions.length; ++i) {
            const action = actions[i];
            compare(action.category, "quickshell");
            compare(action.icon, "settings");
            verify(action.label.trim() !== "");
            verify(action.keyword.trim() !== "");
            verify(action.command.startsWith("qs ipc call "));
            compare(typeof action.confirm, "boolean");
        }
    }

    function test_expected_commands() {
        const commands = new Map();
        for (const action of builtin.actions)
            commands.set(action.keyword, action.command);

        compare(commands.size, builtin.actions.length);
        compare(commands.get("reboot"), "qs ipc call power reboot");
        compare(commands.get("shutdown"), "qs ipc call power shutdown");
        compare(commands.get("sleep"), "qs ipc call power suspend");
        compare(commands.get("logout"), "qs ipc call power exit");
        compare(commands.get("lock"), "qs ipc call lock lock");
        compare(commands.get("wallpaper"), "qs ipc call wallpaper open");
        compare(commands.get("settings"), "qs ipc call settings toggle");
        compare(commands.get("updates"), "qs ipc call updates toggle");
        compare(commands.get("rec"), "qs ipc call recorder fullscreen");
        compare(commands.get("recregion"), "qs ipc call recorder region");
        compare(commands.get("recstop"), "qs ipc call recorder stop");
    }

    function test_destructive_power_actions_confirm() {
        const byKeyword = new Map();
        for (const action of builtin.actions)
            byKeyword.set(action.keyword, action);

        for (const keyword of ["reboot", "shutdown", "sleep", "logout"])
            verify(byKeyword.get(keyword).confirm === true);
        verify(byKeyword.get("lock").confirm === false);
        verify(byKeyword.get("wallpaper").confirm === false);
        verify(byKeyword.get("rec").confirm === false);
    }
}
