local wezterm = require("wezterm")
local M = {}

local FALLBACK_WORKSPACE = "default"

function M.setup(config)
	-- Remember the last active workspace across window close/open.
	-- Stored in the runtime dir, so it resets on logout/reboot together with the mux server.
	local runtime_dir = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
	local last_ws_file = runtime_dir .. "/wezterm-last-workspace"

	local function save_workspace(name)
		local out = io.open(last_ws_file, "w")
		if out then
			out:write(name, "\n")
			out:close()
		end
	end

	local function read_saved_workspace()
		local f = io.open(last_ws_file, "r")
		if not f then
			return nil
		end
		local name = f:read("*l")
		f:close()
		if name and name ~= "" then
			return name
		end
		return nil
	end

	-- Always connect to "default" first. Whether the saved workspace still exists on the
	-- mux server can only be checked after the GUI has attached (see gui-attached below);
	-- at config-evaluation time the window list is empty.
	config.default_workspace = FALLBACK_WORKSPACE

	local last_saved = nil
	local attached = false

	-- After attaching to the mux server: jump to the saved workspace, but only if it
	-- still has windows. Otherwise stay on "default" instead of creating an empty one.
	wezterm.on("gui-attached", function(domain)
		local saved = read_saved_workspace()
		local active = wezterm.mux.get_active_workspace()
		if saved and saved ~= active then
			for _, name in ipairs(wezterm.mux.get_workspace_names()) do
				if name == saved then
					wezterm.mux.set_active_workspace(saved)
					active = saved
					break
				end
			end
		end
		last_saved = active
		attached = true
	end)

	-- Save the active workspace whenever it changes (not before the restore above ran,
	-- otherwise the initial "default" would overwrite the saved name).
	wezterm.on("update-status", function(window, pane)
		if not attached or pane:get_domain_name() ~= "unix" then
			return
		end

		local ws = window:active_workspace()
		if ws ~= last_saved then
			last_saved = ws
			save_workspace(ws)
		end
	end)

	-- Tmux-style persistence
	config.unix_domains = { { name = "unix" } }
	config.default_gui_startup_args = { "connect", "unix" }
end

return M
