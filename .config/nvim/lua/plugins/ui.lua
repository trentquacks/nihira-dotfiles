return {
	{
		"catppuccin/nvim",
		name = "catppuccin",
		lazy = false,
		priority = 1000,
	},
	{
		"ellisonleao/gruvbox.nvim",
		lazy = false,
		priority = 1000,
	},
	{
		"Mofiqul/dracula.nvim",
		lazy = false,
		priority = 1000,
	},
	{
		"sainnhe/everforest",
		lazy = false,
		priority = 1000,
	},
	{
		"folke/tokyonight.nvim",
		lazy = false,    -- Load immediately on startup
		priority = 1000, -- Load before any other UI plugins
		config = function()
			local state_dir = vim.fn.expand("~/.local/state/nihira-shell")

			local function read_active_env()
				local env = {}
				local f = io.open(state_dir .. "/theme.env", "r")
				if not f then return env end
				for line in f:lines() do
					local k, v = line:match("^([A-Za-z0-9_]+)=(.*)$")
					if k then env[k] = v end
				end
				f:close()
				return env
			end

			local function apply_system_theme()
				local env = read_active_env()
				local mode = env.MODE or "dark"
				local fx = env.FX or "glass"
				local is_light = (mode == "light")
				local is_glass = (fx == "glass")
				local cs = env.NVIM_COLORSCHEME or (is_light and "everforest" or "tokyonight-moon")
				local variant = env.NVIM_VARIANT or (is_light and "soft" or "moon")

				vim.o.background = is_light and "light" or "dark"

				if cs:match("^catppuccin") then
					local ok, cat = pcall(require, "catppuccin")
					if ok then
						cat.setup({
							flavour = variant,
							transparent_background = is_glass,
							color_overrides = {
								latte = {
									base = "#e6e9ef",
									mantle = "#dce0e8",
									crust = "#ccd0da",
									overlay0 = "#6c6f85",
									overlay1 = "#5c5f77",
									overlay2 = "#5c5f77",
								},
							},
							highlight_overrides = {
								latte = function()
									return {
										Comment = { fg = "#6c6f85", style = { "italic" } },
										["@comment"] = { fg = "#6c6f85", style = { "italic" } },
										LineNr = { fg = "#7c7f93" },
										CursorLineNr = { fg = "#1e66f5", style = { "bold" } },
										NormalFloat = { bg = "#eff1f5", fg = "#4c4f69" },
										FloatBorder = { fg = "#9ca0b0", bg = "#eff1f5" },
										Pmenu = { bg = "#eff1f5", fg = "#4c4f69" },
										PmenuSel = { bg = "#ccd0da", fg = "#4c4f69", style = { "bold" } },
									}
								end,
							},
						})
						pcall(vim.cmd.colorscheme, cs)
						return
					end
				elseif cs == "everforest" then
					vim.g.everforest_background = variant
					vim.g.everforest_transparent_background = is_glass and 1 or 0
					if pcall(vim.cmd.colorscheme, "everforest") then
						if is_light then
							if not is_glass then
								vim.api.nvim_set_hl(0, "Normal", { bg = "#f4f0d9", fg = "#475258" })
								vim.api.nvim_set_hl(0, "NormalNC", { bg = "#f4f0d9", fg = "#475258" })
								vim.api.nvim_set_hl(0, "SignColumn", { bg = "#f4f0d9" })
							end
							vim.api.nvim_set_hl(0, "Comment", { fg = "#66757d", italic = true })
							vim.api.nvim_set_hl(0, "@comment", { fg = "#66757d", italic = true })
							vim.api.nvim_set_hl(0, "LineNr", { fg = "#7a8478" })
							vim.api.nvim_set_hl(0, "CursorLineNr", { fg = "#8da101", bold = true })
							vim.api.nvim_set_hl(0, "NormalFloat", { bg = "#fdf6e3", fg = "#475258" })
							vim.api.nvim_set_hl(0, "FloatBorder", { fg = "#939f91", bg = "#fdf6e3" })
							vim.api.nvim_set_hl(0, "Pmenu", { bg = "#fdf6e3", fg = "#475258" })
							vim.api.nvim_set_hl(0, "PmenuSel", { bg = "#e6e2cc", fg = "#475258", bold = true })
						end
						return
					end
				elseif cs == "dracula" then
					local ok, dracula = pcall(require, "dracula")
					if ok then
						dracula.setup({
							transparent_bg = is_glass,
						})
						if pcall(vim.cmd.colorscheme, "dracula") then return end
					end
				elseif cs == "gruvbox" then
					local ok, gb = pcall(require, "gruvbox")
					if ok then
						local gb_opts = { contrast = variant, transparent_mode = is_glass }
						if is_light then
							local ov = {
								Comment = { fg = "#5d5550", italic = true },
								["@comment"] = { fg = "#5d5550", italic = true },
								LineNr = { fg = "#7c6f64" },
								CursorLineNr = { fg = "#458588", bold = true },
								NormalFloat = { bg = "#fbf1c7", fg = "#282828" },
								FloatBorder = { fg = "#a89984", bg = "#fbf1c7" },
								Pmenu = { bg = "#fbf1c7", fg = "#282828" },
								PmenuSel = { bg = "#d5c4a1", fg = "#282828", bold = true },
							}
							if not is_glass then
								ov.Normal = { bg = "#ebdbb2", fg = "#282828" }
								ov.NormalNC = { bg = "#ebdbb2", fg = "#282828" }
								ov.SignColumn = { bg = "#ebdbb2" }
							end
							gb_opts.overrides = ov
						end
						gb.setup(gb_opts)
						if pcall(vim.cmd.colorscheme, "gruvbox") then return end
					end
				end

				local side_style = is_glass and "transparent" or (is_light and "normal" or "dark")
				require("tokyonight").setup({
					style = variant,
					transparent = is_glass,
					styles = {
						sidebars = side_style,
						floats = side_style,
					},
					on_highlights = function(hl, c)
						hl.StatusLine = { bg = "NONE", fg = c.fg_sidebar }
						hl.StatusLineNC = { bg = "NONE", fg = c.fg_gutter }
					end,
				})
				vim.cmd.colorscheme(cs:match("^tokyonight") and cs or (is_light and "tokyonight-day" or "tokyonight-moon"))
			end

			apply_system_theme()

			if vim.uv and vim.fn.isdirectory(state_dir) == 1 then
				local watcher = vim.uv.new_fs_event()
				if watcher then
					local pending = false
					watcher:start(state_dir, {}, function(err, fname)
						if err or pending or (fname and fname ~= "theme.env") then return end
						pending = true
						vim.schedule(function()
							pending = false
							pcall(apply_system_theme)
						end)
					end)
				end
			end
		end,
	},

	-- Indent guide lines
	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		opts = {},
	},

	-- intro  
	{
		"jesseleite/nvim-startled",
		lazy = false,
		priority = 500,
		config = function()
			require("startled").setup(require("startled_conf"))
		end,
	},

	-- Scope buffers to tabs
	{
		"tiagovla/scope.nvim",
		opts = {},
	},

	-- Tabline (Tabby)
	{
		"nanozuki/tabby.nvim",
		lazy = false, -- Load immediately on startup so the tabline is always visible
		dependencies = { "folke/tokyonight.nvim" },
		config = function()
			local function setup_tabby()
				local env = {}
				local f = io.open(vim.fn.expand("~/.local/state/nihira-shell/theme.env"), "r")
				if f then
					for line in f:lines() do
						local k, v = line:match("^([A-Za-z0-9_]+)=(.*)$")
						if k then env[k] = v end
					end
					f:close()
				end
				local c
				if env.FG and env.ACCENT and env.BG_SOLID then
					c = { fg = env.FG, fg_dark = env.FG_MUTED or env.FG, blue = env.ACCENT, black = env.BG_SOLID }
				elseif vim.o.background == "light" then
					c = { fg = "#5c6a72", fg_dark = "#829181", blue = "#8da101", black = "#f3ead3" }
				else
					c = require("tokyonight.colors").setup()
				end
				local theme = {
					fill        = { fg = c.fg_dark, bg = "NONE" },
					head        = { fg = c.fg,      bg = "NONE", style = "bold" },
					current_tab = { fg = c.black,   bg = c.blue, style = "bold" },
					tab         = { fg = c.fg_dark, bg = "NONE", style = "italic" },
					win         = { fg = c.fg_dark, bg = "NONE" },
					tail        = { fg = c.fg,      bg = "NONE", style = "italic" },
				}

				require("tabby.tabline").set(function(line)
					return {
						{
							{ "   ", hl = theme.head },
						},
						line.tabs().foreach(function(tab)
							local hl = tab.is_current() and theme.current_tab or theme.tab
							return {
								" ",
								tab.in_jump_mode() and tab.jump_key() or {
									tab.is_current() and "" or "󰆣",
									tab.number(),
									tab.name(),
									tab.close_btn(""),
									margin = " ",
								},
								" ",
								hl = hl,
							}
						end),
						line.spacer(),
						line.wins_in_tab(line.api.get_current_tab()).foreach(function(win)
							return {
								win.is_current() and "" or "",
								win.buf_name(),
								hl = theme.win,
								margin = " ",
							}
						end),
						{
							{ "  ", hl = theme.tail },
						},
						hl = theme.fill,
					}
				end)
			end

			setup_tabby()
			vim.api.nvim_create_autocmd("ColorScheme", {
				callback = function()
					pcall(setup_tabby)
				end,
			})
		end,
		keys = {
			{ "<leader><F2>", ":Tabby rename_tab ", desc = "Rename tab" },
			{ "<leader>c", "<cmd>Tabby jump_to_tab<CR>", desc = "Jump to tab" },
		},
	},
	{
		'MeanderingProgrammer/render-markdown.nvim',
		dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' },            -- if you use the mini.nvim suite
		-- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' },        -- if you use standalone mini plugins
		-- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons
		---@module 'render-markdown'
		---@type render.md.UserConfig
		opts = {
			completions = { lsp = { enabled = true } },
		},
	},
	{
		"karb94/neoscroll.nvim",
		opts = {
			-- Only animate big jumps; keep zz/zt/zb instant so centering stays snappy
			mappings = { "<C-u>", "<C-d>", "<C-b>", "<C-f>" },
			-- Fast, natural deceleration so your eyes can track the text
			easing = "sine",
			-- Cuts animation time in half (default is 1.0) so it never feels laggy
			duration_multiplier = 0.5,
			-- Hides cursor during the slide so it doesn't flicker across lines
			hide_cursor = true,
		},
	}
}
