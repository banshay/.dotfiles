-- Rex configuration. Apply changes with: rex config reload
-- Docs: https://www.superlogical.com/rex/docs/customize/config

-- tmux-style prefix examples, uncomment to adopt:
-- rex.bind("ctrl+b>v", "pane.split", { direction = "right" })
-- rex.bind("ctrl+b>-", "pane.split", { direction = "down" })
-- rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
-- rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
-- rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
-- rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })

rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>l", "client.tab.switch")

rex.action({
	name = "run_float",
	title = "Run Command in Floating Window",
	args = { command = "string", cwd = "string?" },
	run = function(ctx, args)
		local cmd = args.command
		if cmd == nil or cmd == "" then
			error('run_float: a command is required, e.g. run_float command="htop"', 0)
		end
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
		if dir ~= nil and dir ~= "" then
			dir = dir:gsub("'", "'\\''")
			cmd = "cd -- '" .. dir .. "' && " .. cmd
		end
		-- Leave a live interactive shell behind when the command finishes.
		cmd = cmd .. '; exec "${SHELL:-zsh}" -il'
		local res, err = rex.session.new_layer({
			bounds = { 0, 0, 1, 1 },
			layout = rex.layout.block({
				flavor = "com.superlogical.terminal.shell",
				options = {
					-- bash resolves to System32\bash.exe, which enters WSL; sh does not exist on Windows.
					command = { "bash", "-lc", cmd },
					exit = { on_completion = true },
				},
			}),
			focus = true,
		})
		if err ~= nil then
			error(err, 0)
		end
		return res
	end,
})
