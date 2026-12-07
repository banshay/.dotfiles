--bindings
--
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
-- tmux-style previous switches. Binding matching uses the physically held
-- modifiers, so shift+l is tmux's prefix+L (last session) and l is prefix+l
-- (last tab).
rex.bind("ctrl+b>shift+l", "session_last")
rex.bind("ctrl+b>l", "tab_last")

-- Go to tab N; ctrl+0 goes to the first tab, like tmux.
for i = 1, 9 do
	rex.bind("ctrl+" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+0", "client.tab.goto", { index = 1 })

-- Page scrolling of the focused terminal.
rex.bind("pageup", "client.scroll.page_up")
rex.bind("pagedown", "client.scroll.page_down")

-- Line-by-line scrolling of the focused terminal.
rex.bind("ctrl+pageup", "scroll_lines", { lines = -3 })
rex.bind("ctrl+pagedown", "scroll_lines", { lines = 3 })

-- Actions

-- Wheel events in line units go straight to the focused block. Positive
-- delta_y scrolls down; the terminal scrolls its scrollback unless the running
-- program has mouse tracking enabled, in which case the wheel reaches the
-- program instead.
rex.action({
	name = "scroll_lines",
	title = "Scroll Terminal by Lines",
	description = "Scrolls the focused terminal up or down by a number of lines.",
	args = { lines = "integer" },
	repeats = true,
	run = function(ctx, args)
		local n = args.lines
		if n == nil or n == 0 then
			error("scroll_lines: a non-zero lines argument is required", 0)
		end
		if ctx.block_id == nil then
			error("scroll_lines: no focused block in context", 0)
		end
		local _, err = rex.call("block.event", {
			session_id = ctx.session_id,
			block_id = ctx.block_id,
			event = {
				type = "wheel",
				payload = { delta_x = 0, delta_y = n, delta_mode = "line" },
			},
		})
		if err ~= nil then
			error(err, 0)
		end
	end,
})

-- tmux-style "switch to the previous one", built on the server's focus
-- history. focus_history.reverse only reports the previous focus entry, so
-- the client that triggered the action performs the switch itself via
-- rex.client.queue; that way only the window whose key was pressed moves.
rex.action({
	name = "session_last",
	title = "Go to Last Session",
	description = "Switches to the session focused most recently before this one.",
	run = function(ctx)
		if ctx.session_id == nil then
			error("session_last: no session in context", 0)
		end
		local r, err = rex.call("focus_history.reverse", {
			not_session_id = ctx.session_id,
		})
		if err ~= nil then
			error(err, 0)
		end
		if not r.reversed then
			return { switched = false }
		end
		local ok = pcall(rex.client.queue, "session.select", {
			session_id = r.session_id,
			window_id = r.window_id,
		})
		if not ok then
			return { switched = false }
		end
		return { switched = true, session_id = r.session_id }
	end,
})

rex.action({
	name = "tab_last",
	title = "Go to Last Tab",
	description = "Switches to the tab of this session focused most recently before the current one.",
	run = function(ctx)
		if ctx.session_id == nil then
			error("tab_last: no session in context", 0)
		end
		local v, err = rex.session.view({})
		if err ~= nil then
			error(err, 0)
		end
		local r, err = rex.call("focus_history.reverse", {
			session_id = ctx.session_id,
			not_window_id = v.active_window_id,
		})
		if err ~= nil then
			error(err, 0)
		end
		if not r.reversed then
			return { switched = false }
		end
		-- Selecting the current session together with the target window keeps
		-- the switch inside this session.
		local ok = pcall(rex.client.queue, "session.select", {
			session_id = ctx.session_id,
			window_id = r.window_id,
		})
		if not ok then
			return { switched = false }
		end
		return { switched = true, window_id = r.window_id }
	end,
})

rex.action({
	name = "run_float",
	title = "Run Command in Floating Window",
	args = { command = "string", cwd = "string?" },
	run = function(ctx, args)
		local cmd = args.command
		if ctx.session_id == nil then
			error(
				"run_float: no session in context; scope it with -s, "
					.. 'e.g. rex -S win do -s <session> run_float command="..."',
				0
			)
		end
		local dir = args.cwd
		if dir == nil or dir == "" then
			local block_id = ctx.block_id
			if block_id == nil then
				local v = rex.session.view({})
				for _, w in ipairs(v.windows or {}) do
					if w.window_id == v.active_window_id then
						block_id = w.focused_block_id
					end
				end
			end
			if block_id ~= nil then
				local info = rex.block.call("com.superlogical.terminal", "pwd", { block_id = block_id })
				if info ~= nil and info.pwd ~= nil then
					dir = info.pwd:gsub("^file://[^/]*", "")
				end
			end
		end

		-- if dir ~= nil and dir ~= "" then
		-- 	dir = dir:gsub("'", "'\\''")
		-- 	if cmd == nil or cmd == "" then
		-- 		cmd = "cd -- '" .. dir .. "'"
		-- 	else
		-- 		cmd = "cd -- '" .. dir .. "' && " .. cmd
		-- 	end
		-- end

		-- Reuse an existing float: interrupt whatever runs in it with ctrl+c,
		-- then type the new command into its shell.
		local view, verr = rex.session.view({})
		if verr ~= nil then
			error(verr, 0)
		end
		local float_id
		for _, w in ipairs(view.windows or {}) do
			for _, layer in ipairs(w.layers or {}) do
				for _, b in ipairs(layer.blocks or {}) do
					if b.label == "run_float" then
						float_id = b.block_id
					end
				end
			end
		end
		if float_id ~= nil then
			-- One write so ctrl+c and the command cannot interleave. The extra
			-- carriage return submits the interrupted line first; without it
			-- readline drops the first typed character after ctrl+c.
			local _, werr = rex.block.call("com.superlogical.terminal", "write", {
				session_id = ctx.session_id,
				block_id = float_id,
				data = string.char(3) .. "\r" .. cmd .. "\r",
			})
			if werr ~= nil then
				error(werr, 0)
			end
			return { reused = true, block_id = float_id }
		end

		if cmd == nil then
			cmd = ""
		end

		local res, err = rex.session.new_layer({
			bounds = { 0, 0, 1, 1 },
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = {
					-- bash.exe enters WSL; exec the user's own interactive shell
					-- so the float looks like their normal terminal.
					--command = { "bash", "-c", "exec \"${SHELL:-zsh}\" -il" },
					command = { "wsl.exe", "--cd", dir },
					initial_input = cmd .. "\r",
				},
			}),
			focus = true,
		})
		if err ~= nil then
			error(err, 0)
		end
		rex.session.set_block_label({
			session_id = ctx.session_id,
			block_id = res.block_ids[1],
			label = "run_float",
		})
		return res
	end,
})
