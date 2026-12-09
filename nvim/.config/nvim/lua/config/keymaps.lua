-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

local replace_file_name = function(str)
	if not str then
		return nil
	end
	local file_name = vim.fn.expand("%")
	if file_name then
		return string.gsub(str, "%%", file_name)
	end
	return str
end

vim.keymap.set("c", "help", "vert bo help", { noremap = true })
vim.cmd.cabbrev("h", "vert bo h")

vim.keymap.set("n", "<leader>pv", function()
	require("telescope").extensions.file_browser.file_browser({
		path = vim.fn.expand("%:p:h"),
	})
end)

vim.keymap.set("n", "ü", "[", { remap = true })
vim.keymap.set("n", "è", "]", { remap = true })
vim.keymap.set("n", "ä", "{")
vim.keymap.set("n", "à", "}")

vim.keymap.set("n", "<C-u>", "<C-u>zz")
vim.keymap.set("n", "<C-d>", "<C-d>zz")

vim.keymap.set("n", "<C-f>", function()
	vim.cmd("belowright 15split | terminal $HOME/.local/scripts/rex-sessionizer")
	local buf = vim.api.nvim_get_current_buf()
	vim.api.nvim_create_autocmd("TermClose", {
		buffer = buf,
		once = true,
		callback = function()
			vim.schedule(function()
				if vim.api.nvim_buf_is_valid(buf) then
					vim.api.nvim_buf_delete(buf, { force = true })
				end
			end)
		end,
	})
	vim.cmd("startinsert")
end)

-- vim.keymap.set("n", "<leader>gs", vim.cmd.Git)

vim.keymap.set("n", "<leader>w", vim.cmd.write)

vim.keymap.set("n", "gl", function()
	require("conform").format({ lsp_format = "never", timeout_ms = 3000 })
end)

vim.keymap.set("n", "<C-S-r>", function()
	require("lazy.core.loader").reload("intellij-new-theme-nvim")
end)
vim.keymap.set("n", "gi", vim.cmd.Inspect)

vim.keymap.set("n", "<leader>o", 'o<Esc>0"_D')
vim.keymap.set("n", "<leader>O", 'O<Esc>0"_D')

vim.keymap.set("n", "<a-j>", ":m .+1<CR>")
vim.keymap.set("n", "<a-k>", ":m .-2<CR>")
vim.keymap.set("v", "<J>", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "<K>", ":m '<-2<CR>gv=gv")

--copy all
vim.keymap.set("n", "<leader>yh", ":ma a<CR>:silent %y+<CR>'a")

vim.keymap.set("n", "<leader>y", '"+y')
vim.keymap.set("v", "<leader>y", '"+y')
vim.keymap.set("n", "<leader>Y", '"+Y')

vim.keymap.set("o", "F", "vF")
vim.keymap.set("o", "T", "vT")

vim.keymap.set("n", '<LEADER>ci"', 'ci"<C-r>"')
vim.keymap.set("n", "<LEADER>ci(", 'ci(<C-r>"')

vim.keymap.set("n", "ff", "<C-v>")

vim.keymap.set("n", "<C-W>c", "<C-W>q")

vim.keymap.set("n", "<leader>[", ":Ex<CR>j<CR>")
vim.keymap.set("n", "<leader>]", ":Ex<CR>k<CR>")

vim.keymap.set("n", "/", "/\\v\\c")
vim.keymap.set("n", "?", "?\\v\\c")

vim.keymap.set("v", "<leader>p", '"_dP')

local function run_in_rex(cmd)
	if cmd == nil then
		cmd = ""
	end

	local block = vim.env.REX_BLOCK
	if not block then
		vim.notify("rex: REX_BLOCK not set; start nvim from a Rex terminal", vim.log.levels.WARN)
		return
	end
	vim.fn.jobstart({ "rex", "-S", "win", "do", "-s", block, "run_float", "command=" .. cmd }, {
		on_exit = function(_, code)
			if code ~= 0 then
				vim.schedule(function()
					vim.notify("rex: run_float failed (exit " .. code .. ")", vim.log.levels.WARN)
				end)
			end
		end,
	})
end

vim.keymap.set("n", "<leader>ja", function()
	vim.cmd("VtrAttachToPane")
end)

vim.keymap.set("n", "<leader>jp", function()
	local buildCommand = replace_file_name(vim.g.VTRBUILD) or "zig build"
	vim.cmd("write")
	run_in_rex(buildCommand)
end)

vim.keymap.set("n", "<leader>jf", function()
	local fileName = vim.fn.expand("%")
	vim.cmd("write")
	run_in_rex("zig test " .. fileName)
end)

vim.keymap.set("n", "<leader>jt", function()
	local runCommand = replace_file_name(vim.g.VTRTEST) or "zig build test --watch --summary all"
	vim.cmd("write")
	run_in_rex(runCommand)
end)

local function odin_has_test_attr(from_lnum, to_lnum)
	for lnum = from_lnum, to_lnum do
		for attr in vim.fn.getline(lnum):gmatch("@%b()") do
			if attr:find("test") then
				return true
			end
		end
	end
	return false
end

local function odin_test_at_cursor()
	local cursor = vim.fn.line(".")

	-- cursor may sit on the attribute block of the proc below
	if vim.fn.getline(cursor):match("^%s*%@%(") then
		for lnum = cursor + 1, vim.fn.line("$") do
			local line = vim.fn.getline(lnum):match("^%s*(.-)%s*$")
			if line:sub(1, 2) == "@(" then
				-- part of the attribute block
			elseif line == "" then
				return nil
			else
				local name = line:match("^([%w_]+)%s*::%s*proc")
				if name and odin_has_test_attr(cursor, lnum - 1) then
					return name
				end
				return nil
			end
		end
		return nil
	end

	-- nearest proc declaration at or above the cursor
	for lnum = cursor, 1, -1 do
		local name = vim.fn.getline(lnum):match("^([%w_]+)%s*::%s*proc")
		if name then
			local top = lnum
			while top > 1 and vim.fn.getline(top - 1):match("^%s*%@%(") do
				top = top - 1
			end
			if odin_has_test_attr(top, lnum) then
				return name
			end
			return nil
		end
	end
end

local function odin_package()
	for lnum = 1, math.min(vim.api.nvim_buf_line_count(0), 100) do
		local pkg = vim.fn.getline(lnum):match("^package%s+([%w_]+)")
		if pkg then
			return pkg
		end
	end
	return vim.fn.fnamemodify(vim.fn.expand("%:p:h"), ":t")
end

vim.keymap.set("n", "<leader>jj", function()
	if vim.bo.filetype ~= "odin" then
		return
	end
	local fileName = vim.fn.expand("%")
	local test_name = odin_test_at_cursor()
	vim.cmd("write")
	if test_name then
		run_in_rex("odin test " .. fileName .. " -define:ODIN_TEST_NAMES=" .. odin_package() .. "." .. test_name)
	else
		run_in_rex("odin test " .. fileName)
	end
end)

vim.keymap.set("n", "<leader>jr", function()
	local runCommand = replace_file_name(vim.g.VTRRUN) or "zig build run"
	vim.cmd("write")
	run_in_rex(runCommand)
end)

vim.keymap.set("n", "<leader>jc", function()
	vim.cmd("VtrSendCtrlC")
end)

vim.keymap.set("n", "<leader>jo", function()
	run_in_rex()
end)

vim.keymap.set("v", "<leader>jr", function()
	local vstart = vim.fn.getpos("v")
	local vend = vim.fn.getpos(".")

	local temp = vstart[2]
	local start_line = vstart[2]
	local end_line = vend[2]

	if start_line > end_line then
		start_line = end_line
		end_line = temp
	end

	local lines = vim.fn.getline(start_line, end_line)
	if type(lines) == "string" then
		lines = { lines }
	end
	local concat = table.concat(lines, " ")
	run_in_rex(concat)
end)

local function open_next_file()
	-- Get the current file name
	local current_file = vim.fn.expand("%:t")

	-- Extract the current file number
	local current_number = tonumber(current_file:match("^(%d%d%d)"))
	if not current_number then
		print("Current file does not start with a three-digit number.")
		return
	end

	-- Increment the file number
	local next_number = string.format("%03d", current_number + 1)

	-- Build the pattern for the next file
	local next_file_pattern = "exercises/" .. next_number .. "_*.zig"

	-- Find the next file
	local next_file = vim.fn.glob(next_file_pattern)
	if next_file == "" then
		print("Next file not found.")
		return
	end

	-- Open the next file
	vim.cmd("edit " .. next_file)
end

-- Create a keybind for the function
vim.keymap.set("n", "<leader>n", function()
	open_next_file()
end)

--ufo keymaps
vim.keymap.set("n", "zR", require("ufo").openAllFolds)
vim.keymap.set("n", "zM", require("ufo").closeAllFolds)

vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Diagnostic keymaps
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Open floating diagnostic message" })
vim.keymap.set(
	"n",
	"<leader>ge",
	vim.cmd("Lspsaga show_buf_diagnostics"),
	{ desc = "Open floating diagnostic message for the buffer" }
)
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostics list" })

vim.keymap.set("n", "<leader>so", function()
	require("telescope.builtin").lsp_document_symbols({ symbols = "function" })
end, { desc = "[S]earch [O]utline" })

vim.keymap.set("n", "<leader>gb", function()
	require("gitsigns").blame()
end, { desc = "[G]it [B]lame" })

vim.keymap.set("n", "<leader>cf", function()
	vim.lsp.buf.code_action({
		context = { only = { "source.fixAll" } },
		apply = true,
	})
end)
