-- If LuaRocks is installed, make sure that packages installed through it are
-- found (e.g. lgi). If LuaRocks is not installed, do nothing.
pcall(require, "luarocks.loader")

-- Standard awesome library
local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
-- Widget and layout library
local wibox = require("wibox")
-- Theme handling library
local beautiful = require("beautiful")
-- Notification library
local naughty = require("naughty")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")
-- Enable hotkeys help widget for VIM and other apps
-- when client with a matching name is opened:
require("awful.hotkeys_popup.keys")

-- Load Debian menu entries
local debian = require("debian.menu")
local has_fdo, freedesktop = pcall(require, "freedesktop")

-- {{{ Error handling
-- Check if awesome encountered an error during startup and fell back to
-- another config (This code will only ever execute for the fallback config)
if awesome.startup_errors then
	naughty.notify({
		preset = naughty.config.presets.critical,
		title = "Oops, there were errors during startup!",
		text = awesome.startup_errors,
	})
end

-- Handle runtime errors after startup
do
	local in_error = false
	awesome.connect_signal("debug::error", function(err)
		-- Make sure we don't go into an endless error loop
		if in_error then
			return
		end
		in_error = true

		naughty.notify({
			preset = naughty.config.presets.critical,
			title = "Oops, an error happened!",
			text = tostring(err),
		})
		in_error = false
	end)
end
-- }}}

-- START MY FUNTIONS --
local function move_focused_client_left_half()
	local c = client.focus
	if not c then
		return
	end
	local wa = c.screen.workarea
	c.floating = true
	c.maximized = false
	c.fullscreen = false
	c:geometry({
		x = wa.x,
		y = wa.y,
		width = math.floor(wa.width / 2),
		height = wa.height,
	})
	c:raise()
end

local function move_focused_client_right_half()
	local c = client.focus
	if not c then
		return
	end
	local wa = c.screen.workarea
	local half_width = math.floor(wa.width / 2)
	c.floating = true
	c.maximized = false
	c.fullscreen = false
	c:geometry({
		x = wa.x + half_width,
		y = wa.y,
		width = half_width,
		height = wa.height,
	})
	c:raise()
end
-- END MY FUNTIONS --

-- {{{ Variable definitions
-- Themes define colours, icons, font and wallpapers.
beautiful.init(gears.filesystem.get_themes_dir() .. "default/theme.lua")

-- This is used later as the default terminal and editor to run.
terminal = "x-terminal-emulator"
editor = os.getenv("EDITOR") or "editor"
editor_cmd = terminal .. " -e " .. editor

-- Default modkey.
-- Usually, Mod4 is the key with a logo between Control and Alt.
-- If you do not like this or do not have such a key,
-- I suggest you to remap Mod4 to another key using xmodmap or other tools.
-- However, you can use another modifier like Mod1, but it may interact with others.
modkey = "Mod4"

-- Table of layouts to cover with awful.layout.inc, order matters.
awful.layout.layouts = {
	awful.layout.suit.floating,
	awful.layout.suit.tile,
	awful.layout.suit.tile.left,
	awful.layout.suit.tile.bottom,
	awful.layout.suit.tile.top,
	awful.layout.suit.fair,
	awful.layout.suit.fair.horizontal,
	awful.layout.suit.spiral,
	awful.layout.suit.spiral.dwindle,
	awful.layout.suit.max,
	awful.layout.suit.max.fullscreen,
	awful.layout.suit.magnifier,
	awful.layout.suit.corner.nw,
	-- awful.layout.suit.corner.ne,nside rc.lua, look
	-- awful.layout.suit.corner.sw,
	-- awful.layout.suit.corner.se,
}
-- }}}

-- {{{ Menu
local profile_status = { "powerprofilesctl", "get" }
local profiles = {
	{ "Power Saver", "power-saver" },
	{ "Balanced", "balanced" },
	{ "Performance", "performance" },
}

local function battery_command(operation, ...)
	return {
		"busctl", "--system", "--auto-start=no", operation,
		"org.freedesktop.UPower", "/org/freedesktop/UPower/devices/battery_BAT0",
		"org.freedesktop.UPower.Device", ...,
	}
end

local charge_status = battery_command("get-property", "ChargeThresholdSupported", "ChargeThresholdEnabled")
-- busctl prints one boolean per line: support, then the current setting.
local charge_care = "b true\nb true"
local charge_full = "b true\nb false"

local function run_power_command(command, callback)
	local pid = awful.spawn.easy_async(command, function(stdout, _, _, exit_code)
		callback(exit_code == 0 and stdout:match("^%s*(.-)%s*$") or nil)
	end)
	if type(pid) == "string" then
		callback(nil)
	end
end

local function power_choice(label, command, read_status, expected, current)
	return { label .. (current == expected and " (active)" or ""), function()
		run_power_command(command, function(result)
			if result == nil then
				naughty.notify({ title = "Power", text = "Could not apply: " .. label })
				return
			end
			run_power_command(read_status, function(status)
				local message = status == expected and label or "The change could not be confirmed."
				naughty.notify({ title = "Power", text = message })
			end)
		end)
	end }
end

local function show_power_menu()
	local coords = mouse.coords()
	run_power_command(profile_status, function(profile)
		run_power_command(charge_status, function(charge)
			local items = {}
			if profile then
				local choices = {}
				for _, option in ipairs(profiles) do
					local label, value = option[1], option[2]
					choices[#choices + 1] = power_choice(
						label, { "powerprofilesctl", "set", value }, profile_status, value, profile
					)
				end
				items[#items + 1] = { "Power Profile", choices }
			else
				items[#items + 1] = { "Power Profile Unavailable" }
			end

			if charge == charge_care or charge == charge_full then
				items[#items + 1] = { "Battery Charging", {
					power_choice("Battery Care (~80%)", battery_command("call", "EnableChargeThreshold", "b", "true"),
						charge_status, charge_care, charge),
					power_choice("Full Charge (100%)", battery_command("call", "EnableChargeThreshold", "b", "false"),
						charge_status, charge_full, charge),
				} }
			else
				items[#items + 1] = { "Battery Charging Unavailable" }
			end

			awful.menu({ items = items, theme = { width = 240 } }):show({ coords = coords })
		end)
	end)
end

-- Create a launcher widget and a main menu
myawesomemenu = {
	{
		"hotkeys",
		function()
			hotkeys_popup.show_help(nil, awful.screen.focused())
		end,
	},
	{ "manual", terminal .. " -e man awesome" },
	{ "edit config", editor_cmd .. " " .. awesome.conffile },
	{ "restart", awesome.restart },
	{
		"quit",
		function()
			awesome.quit()
		end,
	},
}

local menu_awesome = { "awesome", myawesomemenu, beautiful.awesome_icon }
local menu_power = { "Power", show_power_menu }
local menu_terminal = { "open terminal", terminal }

if has_fdo then
	mymainmenu = freedesktop.menu.build({
		before = { menu_awesome },
		after = { menu_power, menu_terminal },
	})
else
	mymainmenu = awful.menu({
		items = {
			menu_awesome,
			{ "Debian", debian.menu.Debian_menu.Debian },
			menu_power,
			menu_terminal,
		},
	})
end

mylauncher = awful.widget.launcher({ image = beautiful.awesome_icon, menu = mymainmenu })

-- Menubar configuration
menubar.utils.terminal = terminal -- Set the terminal for applications that require it
-- }}}

-- Keyboard map indicator and switcher
mykeyboardlayout = awful.widget.keyboardlayout()

-- {{{ Wibar
-- Right side of the bar, from left to right. Remove a name to hide its widget.
local right_bar_order = { "touch_keyboard", "keyboard_layout", "tray", "power", "battery", "clock", "window_layout" }

-- Create a textclock widget
mytextclock = wibox.widget.textclock()

local function watch_power_properties(service, path, interface, update)
	local lgi = require("lgi")
	local Gio = lgi.Gio
	local proxy = Gio.DBusProxy.new_for_bus_sync(Gio.BusType.SYSTEM, Gio.DBusProxyFlags.DO_NOT_AUTO_START,
		nil, service, path, interface, nil)
	if not proxy then
		return
	end

	local handler = proxy.on_g_properties_changed:connect(update)
	awesome.connect_signal("exit", function()
		lgi.GObject.signal_handler_disconnect(proxy, handler)
	end)
	update(proxy)
end

local function make_power_profile_indicator()
	local widget = wibox.widget.textbox("  Power: Unavailable  ")
	local service = "org.freedesktop.UPower.PowerProfiles"
	watch_power_properties(service, "/org/freedesktop/UPower/PowerProfiles", service, function(proxy)
		local active = proxy:get_cached_property("ActiveProfile")
		local profile = active and active.value
		for _, option in ipairs(profiles) do
			if option[2] == profile then
				if profile == "performance" then
					widget:set_markup('  <span foreground="#ffb454"><b>Power: Performance</b></span>  ')
				else
					widget:set_text("  Power: " .. option[1] .. "  ")
				end
				return
			end
		end
		widget:set_text("  Power: Unavailable  ")
	end)
	return widget
end

local function make_battery_indicator()
	local widget = wibox.widget.textbox("  Battery: Unavailable  ")
	watch_power_properties("org.freedesktop.UPower", "/org/freedesktop/UPower/devices/DisplayDevice",
		"org.freedesktop.UPower.Device", function(proxy)
		local present = proxy:get_cached_property("IsPresent")
		local percentage = proxy:get_cached_property("Percentage")
		if not (present and present.value and percentage) then
			widget:set_text("  Battery: Unavailable  ")
			return
		end
		local state = proxy:get_cached_property("State")
		-- UPower State 1 means the battery is charging.
		local suffix = state and state.value == 1 and " (Charging)" or ""
		widget:set_text(string.format("  Battery: %.0f%%%s  ", percentage.value, suffix))
	end)
	return widget
end

local power_profile_indicator = make_power_profile_indicator()
local battery_indicator = make_battery_indicator()

-- Create a wibox for each screen and add it
local taglist_buttons = gears.table.join(
	awful.button({}, 1, function(t)
		t:view_only()
	end),
	awful.button({ modkey }, 1, function(t)
		if client.focus then
			client.focus:move_to_tag(t)
		end
	end),
	awful.button({}, 3, awful.tag.viewtoggle),
	awful.button({ modkey }, 3, function(t)
		if client.focus then
			client.focus:toggle_tag(t)
		end
	end),
	awful.button({}, 4, function(t)
		awful.tag.viewnext(t.screen)
	end),
	awful.button({}, 5, function(t)
		awful.tag.viewprev(t.screen)
	end)
)

local tasklist_buttons = gears.table.join(
	awful.button({}, 1, function(c)
		if c == client.focus then
			c.minimized = true
		else
			c:emit_signal("request::activate", "tasklist", { raise = true })
		end
	end),
	awful.button({}, 3, function()
		awful.menu.client_list({ theme = { width = 250 } })
	end),
	awful.button({}, 4, function()
		awful.client.focus.byidx(1)
	end),
	awful.button({}, 5, function()
		awful.client.focus.byidx(-1)
	end)
)

local function set_wallpaper(s)
	-- Wallpaper
	if beautiful.wallpaper then
		local wallpaper = beautiful.wallpaper
		-- If wallpaper is a function, call it with the screen
		if type(wallpaper) == "function" then
			wallpaper = wallpaper(s)
		end
		gears.wallpaper.maximized(wallpaper, s, true)
	end
end

local function make_touch_keyboard_button()
	local button = wibox.widget.textbox("  ⌨  Keyboard  ")
	button:buttons(gears.table.join(awful.button({}, 1, function()
		awful.spawn.easy_async({
			"gdbus", "call", "--session", "--timeout", "2", "--dest", "org.freedesktop.DBus",
			"--object-path", "/org/freedesktop/DBus", "--method", "org.freedesktop.DBus.NameHasOwner", "org.onboard.Onboard",
		}, function(stdout, _, _, exit_code)
			if exit_code ~= 0 then
				naughty.notify({ title = "Keyboard", text = "Could not toggle Onboard." })
				return
			end
			-- Calling ToggleVisible on a new D-Bus instance can hide its first window.
			local action = stdout:match("^%(true,%)") and "ToggleVisible" or "Show"
			awful.spawn.easy_async({
				"gdbus", "call", "--session", "--timeout", "3", "--dest", "org.onboard.Onboard",
				"--object-path", "/org/onboard/Onboard/Keyboard", "--method", "org.onboard.Onboard.Keyboard." .. action,
			}, function(_, stderr, _, status)
				if status == 0 then
					return
				end
				if stderr:find("org.freedesktop.DBus.Error.ServiceUnknown", 1, true) then
					awful.spawn("onboard", false)
				else
					naughty.notify({ title = "Keyboard", text = "Could not toggle Onboard." })
				end
			end)
		end)
	end)))
	return button
end

-- Re-set wallpaper when a screen's geometry changes (e.g. different resolution)
screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
	-- Wallpaper
	set_wallpaper(s)

	-- Each screen has its own tag table.
	awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9" }, s, awful.layout.layouts[1])

	-- Create a promptbox for each screen
	s.mypromptbox = awful.widget.prompt()
	-- Create an imagebox widget which will contain an icon indicating which layout we're using.
	-- We need one layoutbox per screen.
	s.mylayoutbox = awful.widget.layoutbox(s)
	s.mylayoutbox:buttons(gears.table.join(
		awful.button({}, 1, function()
			awful.layout.inc(1)
		end),
		awful.button({}, 3, function()
			awful.layout.inc(-1)
		end),
		awful.button({}, 4, function()
			awful.layout.inc(1)
		end),
		awful.button({}, 5, function()
			awful.layout.inc(-1)
		end)
	))
	-- Create a taglist widget
	s.mytaglist = awful.widget.taglist({
		screen = s,
		filter = awful.widget.taglist.filter.all,
		buttons = taglist_buttons,
	})

	-- Create a tasklist widget
	s.mytasklist = awful.widget.tasklist({
		screen = s,
		filter = awful.widget.tasklist.filter.currenttags,
		buttons = tasklist_buttons,
	})

	-- Create the wibox
	s.mywibox = awful.wibar({ position = "top", screen = s })
	local widgets = {
		keyboard_layout = mykeyboardlayout,
		tray = wibox.widget.systray(),
		power = power_profile_indicator,
		battery = battery_indicator,
		clock = mytextclock,
		window_layout = s.mylayoutbox,
	}
	if gears.filesystem.file_executable("/usr/bin/onboard") then
		widgets.touch_keyboard = make_touch_keyboard_button()
	end
	local right_widgets = wibox.layout.fixed.horizontal()
	for _, name in ipairs(right_bar_order) do
		if widgets[name] then
			right_widgets:add(widgets[name])
		end
	end

	-- Add widgets to the wibox
	s.mywibox:setup({
		layout = wibox.layout.align.horizontal,
		{ -- Left widgets
			layout = wibox.layout.fixed.horizontal,
			mylauncher,
			s.mytaglist,
			s.mypromptbox,
		},
		s.mytasklist, -- Middle widget
		right_widgets,
	})
end)
-- }}}

-- {{{ Mouse bindings
root.buttons(gears.table.join(
	awful.button({}, 3, function()
		mymainmenu:toggle()
	end),
	awful.button({}, 4, awful.tag.viewnext),
	awful.button({}, 5, awful.tag.viewprev)
))
-- }}}

-- {{{ Key bindings
local media_notification_id

local function show_media_status(title, text)
	local notification = naughty.notify({
		title = title,
		text = text,
		timeout = 2,
		replaces_id = media_notification_id,
	})
	if notification then
		media_notification_id = notification.id
	end
end

local function change_brightness(step)
	awful.spawn.easy_async({ "brightnessctl", "-c", "backlight", "-m", "set", step }, function(stdout, _, _, exit_code)
		if exit_code ~= 0 then
			return
		end

		-- The fourth field of brightnessctl's machine-readable output is the percentage.
		local percent = stdout:match("^[^,]+,[^,]+,[^,]+,(%d+%%),")
		if percent then
			show_media_status("Brightness", percent)
		end
	end)
end

local audio_output = "@DEFAULT_AUDIO_SINK@"
local audio_input = "@DEFAULT_AUDIO_SOURCE@"

local function change_audio(device, title, command)
	awful.spawn.easy_async(command, function(_, _, _, exit_code)
		if exit_code ~= 0 then
			show_media_status(title, "Could not change audio settings.")
			return
		end

		awful.spawn.easy_async({ "env", "LC_ALL=C", "wpctl", "get-volume", device }, function(stdout, _, _, status)
			local level = tonumber(stdout:match("^Volume:%s*([%d.]+)"))
			if status ~= 0 or not level then
				show_media_status(title, "Could not read audio status.")
				return
			end
			local state = stdout:find("[MUTED]", 1, true) and "muted" or "unmuted"
			local percent = math.floor(level * 100 + 0.5)
			show_media_status(title, string.format("%d%% (%s)", percent, state))
		end)
	end)
end

local function configure_displays()
	awful.spawn({ "arandr" }, false)
end

local locker_config_dir = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
local locker_config = io.open(locker_config_dir .. "/awesome/screen-locker", "r")
local touch_unlock = false
if locker_config then
	touch_unlock = locker_config:read("*l") == "xfce"
	locker_config:close()
end
touch_unlock = touch_unlock and gears.filesystem.file_executable("/usr/bin/xfce4-screensaver")
	and gears.filesystem.file_executable("/usr/bin/onboard")

local function suspend_from_power_button()
	-- Let logind handle the key unless the GDM greeter has reserved it.
	run_power_command({ "systemd-inhibit", "--list", "--no-legend", "--no-pager" }, function(inhibitors)
		local greeter_handles_key = false
		local locker_ready = false
		for line in (inhibitors or ""):gmatch("[^\n]+") do
			local who, user, process, what = line:match("^(%S+)%s+%d+%s+(%S+)%s+%d+%s+(%S+)%s+(%S+)")
			if who == "gdm-greeter" and process == "gsd-media-keys"
				and line:match("%sblock%s*$") and (":" .. what .. ":"):find(":handle-power-key:", 1, true) then
				greeter_handles_key = true
			elseif (who == "xss-lock" or (touch_unlock and who == "xfce4-screensaver"))
				and user == os.getenv("USER") and what == "sleep" and line:match("%sdelay%s*$") then
				locker_ready = true
			end
		end
		if not greeter_handles_key then
			return
		end
		if not locker_ready then
			show_media_status("Power", "Suspend not requested: screen locker is not ready.")
			return
		end

		local policy = {
			"busctl", "--system", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
			"org.freedesktop.login1.Manager", "HandlePowerKey",
		}
		run_power_command(policy, function(action)
			if action ~= 's "suspend"' then
				show_media_status("Power", "Suspend not requested: power button policy is not set to suspend.")
				return
			end
			run_power_command({ "systemctl", "--check-inhibitors=yes", "suspend" }, function(result)
				if result == nil then
					show_media_status("Power", "Suspend request failed.")
				end
			end)
		end)
	end)
end

globalkeys = gears.table.join(
	awful.key({ modkey }, "s", hotkeys_popup.show_help, { description = "show help", group = "awesome" }),
	awful.key({ modkey }, "Left", awful.tag.viewprev, { description = "view previous", group = "tag" }),
	awful.key({ modkey }, "Right", awful.tag.viewnext, { description = "view next", group = "tag" }),
	awful.key({ modkey }, "Escape", awful.tag.history.restore, { description = "go back", group = "tag" }),

	awful.key({}, "XF86PowerOff", nil, suspend_from_power_button, { description = "suspend if GDM handles the power key", group = "system" }),

	-- Display brightness
	awful.key({}, "XF86MonBrightnessDown", function()
		change_brightness("5%-")
	end, { description = "decrease screen brightness", group = "screen" }),
	awful.key({}, "XF86MonBrightnessUp", function()
		change_brightness("5%+")
	end, { description = "increase screen brightness", group = "screen" }),
	awful.key({}, "XF86Display", configure_displays, { description = "configure displays", group = "screen" }),
	-- Some keyboards send Super + P for the display hotkey instead of XF86Display.
	awful.key({ modkey }, "p", configure_displays, { description = "configure displays", group = "screen" }),

	-- Audio and microphone
	awful.key({}, "XF86AudioMute", function()
		change_audio(audio_output, "Volume", { "wpctl", "set-mute", audio_output, "toggle" })
	end, { description = "toggle audio mute", group = "audio" }),
	awful.key({}, "XF86AudioLowerVolume", function()
		change_audio(audio_output, "Volume", { "wpctl", "set-volume", audio_output, "5%-" })
	end, { description = "decrease volume", group = "audio" }),
	awful.key({}, "XF86AudioRaiseVolume", function()
		change_audio(audio_output, "Volume", { "wpctl", "set-volume", "--limit", "1.0", audio_output, "5%+" })
	end, { description = "increase volume", group = "audio" }),
	awful.key({}, "XF86AudioMicMute", function()
		change_audio(audio_input, "Microphone", { "wpctl", "set-mute", audio_input, "toggle" })
	end, { description = "toggle microphone mute", group = "audio" }),

	awful.key({ modkey }, "j", function()
		awful.client.focus.byidx(1)
	end, { description = "focus next by index", group = "client" }),
	awful.key({ modkey }, "k", function()
		awful.client.focus.byidx(-1)
	end, { description = "focus previous by index", group = "client" }),
	awful.key({ modkey }, "w", function()
		mymainmenu:show()
	end, { description = "show main menu", group = "awesome" }),

	-- Layout manipulation
	awful.key({ modkey, "Shift" }, "j", function()
		awful.client.swap.byidx(1)
	end, { description = "swap with next client by index", group = "client" }),
	awful.key({ modkey, "Shift" }, "k", function()
		awful.client.swap.byidx(-1)
	end, { description = "swap with previous client by index", group = "client" }),
	awful.key({ modkey, "Control" }, "j", function()
		awful.screen.focus_relative(1)
	end, { description = "focus the next screen", group = "screen" }),
	awful.key({ modkey, "Control" }, "k", function()
		awful.screen.focus_relative(-1)
	end, { description = "focus the previous screen", group = "screen" }),
	awful.key({ modkey }, "u", awful.client.urgent.jumpto, { description = "jump to urgent client", group = "client" }),
	awful.key({ modkey }, "Tab", function()
		awful.client.focus.history.previous()
		if client.focus then
			client.focus:raise()
		end
	end, { description = "go back", group = "client" }),

	-- Standard program
	awful.key({ modkey }, "Return", function()
		awful.spawn("lxterminal")
	end, { description = "open LXTerminal", group = "launcher" }),
	awful.key({ modkey, "Control" }, "r", awesome.restart, { description = "reload awesome", group = "awesome" }),
	awful.key({ modkey, "Shift" }, "q", awesome.quit, { description = "quit awesome", group = "awesome" }),

	awful.key({ modkey }, "l", function()
		awful.tag.incmwfact(0.05)
	end, { description = "increase master width factor", group = "layout" }),
	awful.key({ modkey }, "h", function()
		awful.tag.incmwfact(-0.05)
	end, { description = "decrease master width factor", group = "layout" }),
	awful.key({ modkey, "Shift" }, "h", function()
		awful.tag.incnmaster(1, nil, true)
	end, { description = "increase the number of master clients", group = "layout" }),
	awful.key({ modkey, "Shift" }, "l", function()
		awful.tag.incnmaster(-1, nil, true)
	end, { description = "decrease the number of master clients", group = "layout" }),
	awful.key({ modkey, "Control" }, "h", function()
		awful.tag.incncol(1, nil, true)
	end, { description = "increase the number of columns", group = "layout" }),
	awful.key({ modkey, "Control" }, "l", function()
		awful.tag.incncol(-1, nil, true)
	end, { description = "decrease the number of columns", group = "layout" }),
	awful.key({ modkey }, "space", function()
		awful.layout.inc(1)
	end, { description = "select next", group = "layout" }),
	awful.key({ modkey, "Shift" }, "space", function()
		awful.layout.inc(-1)
	end, { description = "select previous", group = "layout" }),

	awful.key({ modkey, "Control" }, "n", function()
		local c = awful.client.restore()
		-- Focus restored client
		if c then
			c:emit_signal("request::activate", "key.unminimize", { raise = true })
		end
	end, { description = "restore minimized", group = "client" }),

	-- Prompt
	awful.key({ modkey }, "r", function()
		awful.screen.focused().mypromptbox:run()
	end, { description = "run prompt", group = "launcher" }),

	awful.key({ modkey }, "x", function()
		awful.prompt.run({
			prompt = "Run Lua code: ",
			textbox = awful.screen.focused().mypromptbox.widget,
			exe_callback = awful.util.eval,
			history_path = awful.util.get_cache_dir() .. "/history_eval",
		})
	end, { description = "lua execute prompt", group = "awesome" }),
	--########
	-- START Menubar
	--####################
	-- START LAUNCHER APPs
	--####################
	awful.key({ modkey, "Shift" }, "p", function()
		menubar.show()
	end, { description = "show the menubar", group = "launcher" }),
	awful.key({ modkey }, "n", function()
		awful.spawn("gnote")
	end, { description = "open gnote", group = "launcher" }),
	awful.key({ modkey }, "b", function()
		-- Enable Firefox touchscreen gestures when launching it on X11.
		awful.spawn({ "env", "MOZ_USE_XINPUT2=1", "x-www-browser" })
	end, { description = "open browser", group = "launcher" }),
	awful.key({ modkey }, "e", function()
		awful.spawn("pcmanfm")
	end, { description = "open pcmanfm", group = "launcher" }),
	awful.key({ modkey }, "g", function()
		awful.spawn("goldendict")
	end, { description = "open goldendict", group = "launcher" }),
	awful.key({ modkey }, "d", function()
		awful.spawn("drawio")
	end, { description = "open draw.io", group = "launcher" }),
	awful.key({ modkey, "Shift" }, "d", function()
		awful.spawn("kicad")
	end, { description = "open kicad", group = "launcher" }),
	awful.key({ modkey, "Shift" }, "x", function()
		awful.spawn("xournalpp")
	end, { description = "open Xournal++", group = "launcher" }),
	--####################
	-- START LAUNCHER APPs
	--####################
	awful.key({ modkey }, "Print", function()
		-- awful.spawn.with_shell(
		-- 	"scrot -s /tmp/screenshot.png && xclip -selection clipboard -t image/png -i /tmp/screenshot.png"
		-- )
		awful.spawn.with_shell("scrot -s - | xclip -selection clipboard -t image/png")
	end, { description = "Clipimage", group = "launcher" }),
	awful.key({ modkey }, "h", function()
		move_focused_client_left_half()
	end, { description = "Move window to left half", group = "client" }),
	awful.key({ modkey }, "l", function()
		move_focused_client_right_half()
	end, { description = "Move window to right half", group = "client" })
	--########
	-- END Menubar
	--########
)

clientkeys = gears.table.join(
	awful.key({ modkey }, "f", function(c)
		c.fullscreen = not c.fullscreen
		c:raise()
	end, { description = "toggle fullscreen", group = "client" }),
	awful.key({ modkey, "Shift" }, "c", function(c)
		c:kill()
	end, { description = "close", group = "client" }),
	awful.key(
		{ modkey, "Control" },
		"space",
		awful.client.floating.toggle,
		{ description = "toggle floating", group = "client" }
	),
	awful.key({ modkey, "Control" }, "Return", function(c)
		c:swap(awful.client.getmaster())
	end, { description = "move to master", group = "client" }),
	awful.key({ modkey }, "o", function(c)
		c:move_to_screen()
	end, { description = "move to screen", group = "client" }),
	awful.key({ modkey }, "t", function(c)
		c.ontop = not c.ontop
	end, { description = "toggle keep on top", group = "client" }),
	awful.key({ modkey }, "n", function(c)
		-- The client currently has the input focus, so it cannot be
		-- minimized, since minimized clients can't have the focus.
		c.minimized = true
	end, { description = "minimize", group = "client" }),
	awful.key({ modkey }, "m", function(c)
		c.maximized = not c.maximized
		c:raise()
	end, { description = "(un)maximize", group = "client" }),
	awful.key({ modkey, "Control" }, "m", function(c)
		c.maximized_vertical = not c.maximized_vertical
		c:raise()
	end, { description = "(un)maximize vertically", group = "client" }),
	awful.key({ modkey, "Shift" }, "m", function(c)
		c.maximized_horizontal = not c.maximized_horizontal
		c:raise()
	end, { description = "(un)maximize horizontally", group = "client" })
)

-- Bind all key numbers to tags.
-- Be careful: we use keycodes to make it work on any keyboard layout.
-- This should map on the top row of your keyboard, usually 1 to 9.
for i = 1, 9 do
	globalkeys = gears.table.join(
		globalkeys,
		-- View tag only.
		awful.key({ modkey }, "#" .. i + 9, function()
			local screen = awful.screen.focused()
			local tag = screen.tags[i]
			if tag then
				tag:view_only()
			end
		end, { description = "view tag #" .. i, group = "tag" }),
		-- Toggle tag display.
		awful.key({ modkey, "Control" }, "#" .. i + 9, function()
			local screen = awful.screen.focused()
			local tag = screen.tags[i]
			if tag then
				awful.tag.viewtoggle(tag)
			end
		end, { description = "toggle tag #" .. i, group = "tag" }),
		-- Move client to tag.
		awful.key({ modkey, "Shift" }, "#" .. i + 9, function()
			if client.focus then
				local tag = client.focus.screen.tags[i]
				if tag then
					client.focus:move_to_tag(tag)
				end
			end
		end, { description = "move focused client to tag #" .. i, group = "tag" }),
		-- Toggle tag on focused client.
		awful.key({ modkey, "Control", "Shift" }, "#" .. i + 9, function()
			if client.focus then
				local tag = client.focus.screen.tags[i]
				if tag then
					client.focus:toggle_tag(tag)
				end
			end
		end, { description = "toggle focused client on tag #" .. i, group = "tag" })
	)
end

clientbuttons = gears.table.join(
	awful.button({}, 1, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
	end),
	awful.button({ modkey }, 1, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
		awful.mouse.client.move(c)
	end),
	awful.button({ modkey }, 3, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
		awful.mouse.client.resize(c)
	end)
)

-- Set keys
root.keys(globalkeys)
-- }}}

-- {{{ Rules
-- Rules to apply to new clients (through the "manage" signal).
awful.rules.rules = {
	-- All clients will match this rule.
	{
		rule = {},
		properties = {
			border_width = beautiful.border_width,
			border_color = beautiful.border_normal,
			focus = awful.client.focus.filter,
			raise = true,
			keys = clientkeys,
			buttons = clientbuttons,
			screen = awful.screen.preferred,
			placement = awful.placement.no_overlap + awful.placement.no_offscreen,
		},
	},

	-- Floating clients.
	{
		rule_any = {
			instance = {
				"DTA", -- Firefox addon DownThemAll.
				"copyq", -- Includes session name in class.
				"pinentry",
			},
			class = {
				"Arandr",
				"Blueman-manager",
				"Gpick",
				"Kruler",
				"MessageWin", -- kalarm.
				"Sxiv",
				"Tor Browser", -- Needs a fixed window size to avoid fingerprinting by screen size.
				"Wpa_gui",
				"veromix",
				"xtightvncviewer",
			},

			-- Note that the name property shown in xprop might be set slightly after creation of the client
			-- and the name shown there might not match defined rules here.
			name = {
				"Event Tester", -- xev.
			},
			role = {
				"AlarmWindow", -- Thunderbird's calendar.
				"ConfigManager", -- Thunderbird's about:config.
				"pop-up", -- e.g. Google Chrome's (detached) Developer Tools.
			},
		},
		properties = { floating = true },
	},

	-- Add titlebars to normal clients and dialogs
	{ rule_any = { type = { "normal", "dialog" } }, properties = { titlebars_enabled = true } },

	-- Onboard sends keystrokes to the focused application, not to its own window.
	{
		rule = { class = "Onboard" },
		properties = {
			focus = false,
			focusable = false,
			floating = true,
			ontop = true,
			skip_taskbar = true,
			titlebars_enabled = false,
			placement = awful.placement.no_offscreen,
		},
	},

	-- Set Firefox to always map on the tag named "2" on screen 1.
	-- { rule = { class = "Firefox" },
	--   properties = { screen = 1, tag = "2" } },
}
-- }}}

-- {{{ Signals
-- Signal function to execute when a new client appears.
client.connect_signal("manage", function(c)
	-- Set the windows at the slave,
	-- i.e. put it at the end of others instead of setting it master.
	-- if not awesome.startup then awful.client.setslave(c) end

	if awesome.startup and not c.size_hints.user_position and not c.size_hints.program_position then
		-- Prevent clients from being unreachable after screen count changes.
		awful.placement.no_offscreen(c)
	end
end)

-- Add a titlebar if titlebars_enabled is set to true in the rules.
client.connect_signal("request::titlebars", function(c)
	-- buttons for the titlebar
	local buttons = gears.table.join(
		awful.button({}, 1, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			awful.mouse.client.move(c)
		end),
		awful.button({}, 3, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			awful.mouse.client.resize(c)
		end)
	)

	awful.titlebar(c):setup({
		{ -- Left
			awful.titlebar.widget.iconwidget(c),
			buttons = buttons,
			layout = wibox.layout.fixed.horizontal,
		},
		{ -- Middle
			{ -- Title
				align = "center",
				widget = awful.titlebar.widget.titlewidget(c),
			},
			buttons = buttons,
			layout = wibox.layout.flex.horizontal,
		},
		{ -- Right
			awful.titlebar.widget.floatingbutton(c),
			awful.titlebar.widget.maximizedbutton(c),
			awful.titlebar.widget.stickybutton(c),
			awful.titlebar.widget.ontopbutton(c),
			awful.titlebar.widget.closebutton(c),
			layout = wibox.layout.fixed.horizontal(),
		},
		layout = wibox.layout.align.horizontal,
	})
end)

-- Enable sloppy focus, so that focus follows mouse.
client.connect_signal("mouse::enter", function(c)
	c:emit_signal("request::activate", "mouse_enter", { raise = false })
end)

client.connect_signal("focus", function(c)
	c.border_color = beautiful.border_focus
end)
client.connect_signal("unfocus", function(c)
	c.border_color = beautiful.border_normal
end)
-- }}}

-- {{{ Session locking
local session_id = os.getenv("XDG_SESSION_ID")
local runtime_dir = os.getenv("XDG_RUNTIME_DIR")
local screen_lock_available = session_id and runtime_dir
	and gears.filesystem.file_executable("/usr/bin/xss-lock")
	and gears.filesystem.file_executable("/usr/bin/xsecurelock")
if screen_lock_available then
	-- Lock after five minutes of inactivity, matching the GNOME session.
	awful.spawn({ "xset", "s", "300", "0" }, false)
	-- Keep one locker per X11 session, including when Awesome reloads.
	local command = {
		"flock", "--nonblock", "--close", runtime_dir .. "/awesome-xss-lock-" .. session_id,
	}
	if touch_unlock then
		command = gears.table.join(command, {
			"sh", "-c", 'xfce4-screensaver; exec xss-lock --session "$1" --transfer-sleep-lock -- xsecurelock',
			"awesome-screen-lock", session_id,
		})
	else
		command = gears.table.join(command, { "xss-lock", "--session", session_id, "--transfer-sleep-lock", "--", "xsecurelock" })
	end
	awful.spawn(command, false)
end
-- }}}

-- {{{ Idle suspension
local idle_suspend_minutes = 15 -- Set to nil to disable automatic suspension.
if idle_suspend_minutes and screen_lock_available and gears.filesystem.file_executable("/usr/bin/xprintidle") then
	local idle_limit_ms = idle_suspend_minutes * 60 * 1000
	local idle_check_running = false
	local suspend_requested = false
	local session_status = { "loginctl", "show-session", session_id, "-p", "Active", "-p", "LockedHint" }
	local blocked_actions = {
		"busctl", "--system", "get-property", "org.freedesktop.login1", "/org/freedesktop/login1",
		"org.freedesktop.login1.Manager", "BlockInhibited",
	}

	local function check_screen_lock(properties, callback)
		if properties:find("\nLockedHint=yes\n", 1, true) then
			callback(true)
		elseif touch_unlock then
			-- XFCE reports the saver state, not LockedHint. Only use it with immediate locking enabled.
			run_power_command({ "xfconf-query", "-c", "xfce4-screensaver", "-l", "-v" }, function(settings)
				local values = "\n" .. (settings or "") .. "\n"
				if not values:find("\n/lock/enabled +true\n")
					or not values:find("\n/lock/saver%-activation/enabled +true\n")
					or not values:find("\n/lock/saver%-activation/delay +0\n") then
					callback(false)
					return
				end
				run_power_command({
					"gdbus", "call", "--session", "--timeout", "2", "--dest", "org.xfce.ScreenSaver",
					"--object-path", "/org/xfce/ScreenSaver", "--method", "org.xfce.ScreenSaver.GetActive",
				}, function(active) callback(active == "(true,)") end)
			end)
		else
			callback(false)
		end
	end

	local function request_idle_suspend()
		run_power_command(blocked_actions, function(blocked)
			local actions = blocked and blocked:match('^s "([%w:-]*)"$')
			if not actions or (":" .. actions .. ":"):find(":idle:", 1, true)
				or (":" .. actions .. ":"):find(":sleep:", 1, true) then
				idle_check_running = false
				return
			end
			-- Request sleep once per idle period, even if the laptop wakes without input.
			suspend_requested = true
			run_power_command({ "systemctl", "--no-ask-password", "--check-inhibitors=yes", "suspend" }, function(result)
				idle_check_running = false
				if result == nil then
					show_media_status("Power", "Idle suspend request failed.")
				end
			end)
		end)
	end

	local function check_idle_suspend()
		if idle_check_running then
			return true
		end
		idle_check_running = true
		run_power_command({ "xprintidle" }, function(output)
			local idle_ms = tonumber(output)
			if not idle_ms or idle_ms < idle_limit_ms or suspend_requested then
				if idle_ms and idle_ms < idle_limit_ms then
					suspend_requested = false
				end
				idle_check_running = false
				return
			end

			run_power_command(session_status, function(status)
				local properties = "\n" .. (status or "") .. "\n"
				if not properties:find("\nActive=yes\n", 1, true) then
					idle_check_running = false
					return
				end
				check_screen_lock(properties, function(locked)
					if locked then
						request_idle_suspend()
					else
						idle_check_running = false
					end
				end)
			end)
		end)
		return true
	end

	gears.timer.start_new(15, check_idle_suspend)
end
-- }}}

-- {{{ Touchpad
local touchpad_name = "ELAN06FA:00 04F3:327E Touchpad"
awful.spawn({ "xinput", "set-prop", touchpad_name, "libinput Tapping Enabled", "1" }, false)
awful.spawn({ "xinput", "set-prop", touchpad_name, "libinput Natural Scrolling Enabled", "1" }, false)
-- }}}

-- {{{ Display refresh
-- Force TearFree on the internal AMD display. Set to nil to leave Xorg's default unchanged.
local tearfree_output = "eDP"
if tearfree_output then
	awful.spawn({ "xrandr", "--output", tearfree_output, "--set", "TearFree", "on" }, false)
end
-- }}}
