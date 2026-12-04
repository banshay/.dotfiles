return {
	{ -- Autoformat
		"stevearc/conform.nvim",
		opts = {
			notify_on_error = false,
			-- format_on_save = function(bufnr)
			-- 	-- Disable "format_on_save lsp_fallback" for languages that don't
			-- 	-- have a well standardized coding style. You can add additional
			-- 	-- languages here or re-enable it for the disabled ones.
			-- 	local disable_filetypes = { c = true, cpp = true }
			-- 	return {
			-- 		timeout_ms = 500,
			-- 		lsp_fallback = not disable_filetypes[vim.bo[bufnr].filetype],
			-- 	}
			-- end,
			formatters_by_ft = {
				lua = { "stylua" },
				-- Conform can also run multiple formatters sequentially
				-- python = { "isort", "black" },
				--
				-- You can use a sub-list to tell conform to run *until* a formatter
				-- is found.
				-- javascript = { { "prettierd", "prettier" } },
				graphql = { "prettierd", "prettier" },
				javascript = { "prettier" },
				javascriptreact = { "prettier" },
				typescript = { "prettier" },
				typescriptreact = { "prettier" },
				json = { "prettier" },
				jsonc = { "prettier" },
				css = { "prettier" },
				scss = { "prettier" },
				markdown = { "prettier" },
				yaml = { "prettier" },
				odin = { "odinfmt" },
			},
			formatters = {
				odinfmt = {
					-- ols's LSP formatting and bare odinfmt wrap at 100 chars,
					-- odinfmt can't read config from the editor, so point it at
					-- a file. Project-local odinfmt.json files no longer apply
					-- unless passed here too.
					args = { "-stdin", "-config=" .. vim.fn.stdpath("config") .. "/odinfmt.json" },
					stdin = true,
				},
				prettier = {
					options = {
						ft_parsers = {
							jsonc = "json",
							json5 = "json",
						},
					},
				},
			},
		},
	},
}
