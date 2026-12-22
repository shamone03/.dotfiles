package.path = package.path .. ";" .. os.getenv("projects") .. "/.dotfiles/lua/?.lua"
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.shmn_virtual_text = true
vim.g.shmn_show_tabs = false
vim.g.shmn_animations_enabled = false

vim.opt.backup = true
local is_windows = vim.uv.os_uname().sysname == "Windows_NT"
local PLATFORM = is_windows and "windows" or "linux"
local TEMP_DIR = require("shmn_dirs").cache_dir(PLATFORM)
if is_windows then
    vim.opt.backupdir = "C:/.backup//"
else
    vim.opt.backupdir = "/home/shamone/.nvim-backup//"
end

vim.opt.relativenumber = true
vim.opt.tabstop = 4 -- A TAB character looks like 4 spaces
vim.opt.expandtab = true -- Pressing the TAB key will insert spaces instead of a TAB character
vim.opt.softtabstop = 4 -- Number of spaces inserted instead of a TAB character
vim.opt.shiftwidth = 4 -- Number of spaces inserted when indenting
vim.opt.fixendofline = false
vim.opt.number = true
vim.opt.mouse = "a"
vim.opt.undofile = true
vim.opt.signcolumn = "yes"
vim.opt.clipboard = "unnamedplus"
vim.opt.cursorline = true
vim.opt.breakindent = true
vim.opt.fillchars = { eob = " " }
vim.opt.termguicolors = true
vim.opt.list = vim.g.shmn_show_tabs
vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
vim.opt.guifont = "Hurmit Nerd Font Mono"
-- https://www.kiils.dk/en/blog/2024-06-22-using-nushell-in-neovim/
if is_windows then
    vim.opt.shell = "nu"
else
    vim.opt.shell = "/home/shamone/.cargo/bin/nu"
end
vim.opt.shellcmdflag = "--login --stdin --no-newline -c"
vim.opt.shellpipe =
    "| complete | update stderr { ansi strip } | tee { get stderr | save --force --raw %s } | into record"
vim.opt.shellquote = ""
vim.opt.shellredir = "out+err> %s"
vim.opt.shelltemp = false
vim.opt.shellxescape = ""
vim.opt.shellxquote = ""

vim.diagnostic.config({
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.INFO] = " ",
            [vim.diagnostic.severity.HINT] = " ",
        },
    },
    virtual_text = vim.g.shmn_virtual_text, -- show inline diagnostics
})

local function setup_treesitter()
    vim.pack.add({
        "https://github.com/nvim-treesitter/nvim-treesitter",
    })

    require("nvim-treesitter").setup({
        auto_install = true, -- autoinstall languages that are not installed yet
    })
end

local function setup_lsp()
    vim.pack.add({
        "https://github.com/mason-org/mason.nvim", -- install lang servers
        "https://github.com/mason-org/mason-lspconfig.nvim", -- auto enable lang servers with configs
        "https://github.com/neovim/nvim-lspconfig",
    })
    require("mason").setup()

    require("mason-lspconfig").setup({
        ensure_installed = {
            "clangd",
            "jsonls",
            "just",
            "lua_ls",
            "marksman",
            "neocmake",
            "pyright",
            "ruff",
            "rust_analyzer",
            "stylua",
            "taplo",
            -- "clang-format",
            -- "markdownlint",
            -- "tree-sitter-cli",
        },
    })

    local pack_path = vim.fn.stdpath("data") .. "/site/pack"

    require("vim.lsp").config("lua_ls", {
        settings = {
            Lua = {
                runtime = {
                    version = "LuaJIT",
                },
                workspace = {
                    checkThirdParty = false,
                    library = {
                        vim.env.VIMRUNTIME,
                        pack_path, -- points to native pack plugins directory
                    },
                },
            },
        },
    })

    vim.lsp.on_type_formatting.enable()
    vim.lsp.inlay_hint.enable()
    vim.lsp.enable("nushell")
end

local function setup_explorer()
    vim.pack.add({ "https://github.com/mikavilpas/yazi.nvim" })
    local function keymaps()
        local explorer = require("yazi")
        vim.keymap.set("n", "<leader>e", explorer.yazi, { desc = "Show Explorer" })
    end

    require("yazi").setup({})
    keymaps()
end

local function setup_autocomplete_menu()
    vim.pack.add({
        "https://github.com/saghen/blink.cmp",
        "https://github.com/saghen/blink.lib",
    })
    local blink = require("blink.cmp")
    blink.build():pwait()
    blink.setup({
        completion = {
            documentation = {
                auto_show = true,
            },
        },
        keymap = {
            preset = "super-tab",
        },
    })
end

local function setup_dashboard()
    vim.pack.add({ "https://github.com/folke/snacks.nvim" })
    ---@class DashboardConfig
    ---@field indent number
    ---@field header string
    local dashboard = nil

    local dirs = require("shmn_dirs")
    local shmn_dashboard = dirs.projects_dir(PLATFORM) .. "/.dotfiles/nvim/shmn_dashboard.lua"
    local work_dashboard = dirs.projects_dir(PLATFORM) .. "/.dotfiles/nvim/work_dashboard.lua"
    local file_io = require("shmn_file")
    if file_io.file_exists(work_dashboard) then
        dashboard = dofile(work_dashboard)
    elseif file_io.file_exists(shmn_dashboard) then
        dashboard = dofile(shmn_dashboard)
    end

    local lolcrab = vim.fn.executable("lolcrab") == 1

    local header_section
    if lolcrab and dashboard then
        header_section = {
            section = "terminal",
            cmd = '"' .. dashboard.header .. '" | lolcrab --animate --duration 1 --scale 0.023',
            align = "center",
            height = 6,
            indent = dashboard.indent,
            ttl = 0,
        }
    else
        header_section = {
            section = "header",
            align = "center",
        }
    end
    require("snacks").setup({
        dashboard = {
            enabled = true,
            preset = {
                header = (not lolcrab) and (dashboard and dashboard.header) or "",
                keys = {
                    {
                        icon = "󰚰 ",
                        desc = "Update",
                        action = function()
                            vim.pack.update()
                        end,
                        key = "u",
                    },
                    {
                        icon = " ",
                        desc = "Files",
                        action = function()
                            vim.cmd("Yazi")
                        end,
                        key = "f",
                    },
                    {
                        icon = "󰁯 ",
                        desc = "Restore",
                        action = function()
                            vim.cmd("ShmnRestoreSession")
                        end,
                        key = "s",
                    },
                    {
                        icon = "󰈆 ",
                        desc = "Quit",
                        action = function()
                            vim.cmd.quit()
                        end,
                        key = "q",
                    },
                },
            },
            sections = {
                header_section,
                { section = "keys", gap = 1 },
                { gap = 1 },
                {
                    section = "terminal",
                    icon = " ",
                    title = "Git Status",
                    cmd = "git --no-pager diff --stat -B -M -C",
                    enabled = Snacks.git.get_root() ~= nil,
                    ttl = 5,
                },
            },
        },
    })
end

local function setup_picker()
    vim.pack.add({
        "https://github.com/nvim-lua/plenary.nvim",
        "https://github.com/nvim-telescope/telescope.nvim",
        "https://github.com/nvim-telescope/telescope-ui-select.nvim",
    })
    local picker = require("telescope")
    local actions = require("telescope.actions")
    picker.setup({
        pickers = {
            colorscheme = {
                enable_preview = true,
                ignore_builtins = true,
            },
        },
        defaults = {
            sorting_strategy = "ascending",
            layout_config = {
                prompt_position = "top",
            },
            mappings = {
                i = {
                    ["<C-Down>"] = actions.cycle_history_next,
                    ["<C-Up>"] = actions.cycle_history_prev,
                },
            },
        },
        extensions = {
            ["ui-select"] = {
                -- Pass layout overrides directly into the dropdown theme generator
                require("telescope.themes").get_dropdown({
                    layout_config = {
                        -- 0.8 means 80% of the screen width. You can also use an absolute character count like 80.
                        width = 0.3,
                        height = 0.2,
                    },
                }),
            },
        },
    })
    picker.load_extension("ui-select")

    local function keymaps()
        local telescope = require("telescope.builtin")
        vim.keymap.set("n", "<leader><space>", telescope.find_files, { desc = "Search files" })
        vim.keymap.set("n", "<leader>/", telescope.live_grep, { desc = "Search project" })
        vim.keymap.set("n", "<leader>ss", telescope.lsp_document_symbols, { desc = "Search buffer symbols" })
        vim.keymap.set("n", "<leader>sS", telescope.lsp_workspace_symbols, { desc = "Search workspace symbols" })
        vim.keymap.set("n", "<leader>sd", telescope.diagnostics, { desc = "Search diagnostics" })
        vim.keymap.set("n", "<leader>up", telescope.colorscheme, { desc = "Pick theme" })
    end

    keymaps()
end

local function setup_tab_bars()
    vim.pack.add({ "https://github.com/akinsho/bufferline.nvim" })
    require("bufferline").setup({
        options = {
            custom_filter = function(buf_number)
                return vim.bo[buf_number].buftype ~= "terminal"
            end,
        },
    })

    local function keymaps()
        local tab_bar = require("bufferline.commands")

        vim.keymap.set("n", "H", function()
            tab_bar.cycle(-1)
        end, { desc = "Go to previous buffer" })
        vim.keymap.set("n", "L", function()
            tab_bar.cycle(1)
        end, { desc = "Go to next buffer" })
        vim.keymap.set({ "n", "t" }, "<C-c>", function()
            if not vim.bo.modified then
                tab_bar.unpin_and_close()
            else
                vim.notify("Buffer unsaved!!!")
            end
        end, { desc = "Close current buffer" })
    end
    keymaps()
end

local function setup_keymap_hints()
    vim.pack.add({ "https://github.com/folke/which-key.nvim" })
    local wk = require("which-key")
    ---@class wk.Opts
    local config = {
        preset = "helix",
    }
    wk.setup(config)
    wk.add({
        { "<leader>s", group = "Search" },
        { "<leader>u", group = "UI" },
        { "<leader>c", group = "Code" },
        { "<leader>g", group = "Git" },
        { "<leader>n", group = "Neovim" },
    })
end

local function setup_common_keymaps()
    local function lsp_keymaps()
        vim.keymap.set("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
        vim.keymap.set({ "i", "n" }, "<A-o>", "<cmd>LspClangdSwitchSourceHeader<CR>", { desc = "Switch source/header" })
        vim.keymap.set({ "n", "x" }, "<leader>ff", vim.lsp.buf.format, { desc = "Format current buffer/selection" })
        vim.keymap.set({ "n", "x" }, "<leader>fw", function()
            vim.lsp.buf.format()
            vim.cmd.write()
        end, { desc = "Format current buffer/selection and save" })
        vim.keymap.set({ "n", "x" }, "<leader>.", function()
            vim.lsp.buf.code_action({ apply = true })
        end, { desc = "Show and/or apply code action" })
        vim.keymap.set({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Show code action" })
        vim.keymap.set({ "n", "x" }, "<leader>cd", vim.diagnostic.open_float, { desc = "Show diagnostic" })
        vim.keymap.set({ "i", "n" }, "<C-k>", vim.lsp.buf.signature_help, { desc = "Signature help" })
        vim.keymap.set({ "i", "n" }, "<C-k>", "<Plug>(nvim.lsp.ctrl-s)")
    end

    local function editor_keymaps()
        -- vim.keymap.set({ "i", "n" }, "<C-s>", vim.cmd.write, { desc = "Write buffer" })
        vim.keymap.set({ "n" }, "<leader>w", vim.cmd.write, { desc = "Write buffer" })
        vim.keymap.set({ "n" }, "<leader>q", vim.cmd.quit, { desc = "Quit" })
        vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear highlights" })
        vim.keymap.set("n", "<leader>ud", function()
            vim.g.shmn_virtual_text = not vim.g.shmn_virtual_text
            vim.diagnostic.config({ virtual_text = vim.g.shmn_virtual_text })
        end, { desc = "Toggle inline diagnostics" })
        vim.keymap.set("n", "<leader>us", function()
            vim.g.shmn_show_tabs = not vim.g.shmn_show_tabs
            vim.opt_local.list = vim.g.shmn_show_tabs
        end, { desc = "Toggle show tabs" })
        vim.keymap.set("n", "<leader>nr", vim.cmd.restart, { desc = "Restart neovim" })
        vim.keymap.set("n", "<leader>br", vim.cmd.checktime, { desc = "Reload buffer" })

        vim.keymap.set("n", "<A-j>", ":m .+1<CR>==", { desc = "Move line down" })
        vim.keymap.set("n", "<A-k>", ":m .-2<CR>==", { desc = "Move line up" })
        vim.keymap.set("v", "<A-j>", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
        vim.keymap.set("v", "<A-k>", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

        vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Go to Left Window" })
        vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Go to Lower Window" })
        vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Go to Upper Window" })
        -- vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Go to Right Window" }) TODO: this keymap is now used to clear multi cursor highlights
        vim.keymap.set("n", "<C-q>", "<C-w>q", { desc = "Close Window" })
        vim.keymap.set("n", "<C-Right>", "<C-w>>", { desc = "Increase window width" })
        vim.keymap.set("n", "<C-Left>", "<C-w><", { desc = "Decrease window width" })
    end

    lsp_keymaps()
    editor_keymaps()
end

local function setup_smooth_scroll()
    vim.pack.add({ "https://github.com/karb94/neoscroll.nvim" })
    require("neoscroll").setup({
        duration_multiplier = 0.10,
        hide_cursor = false,
    })
end

local function setup_smooth_cursor()
    vim.pack.add({ "https://github.com/sphamba/smear-cursor.nvim" })
    require("smear_cursor").setup()
end

local function setup_git_hints()
    vim.pack.add({ "https://github.com/lewis6991/gitsigns.nvim" })
    require("gitsigns").setup()

    local function keymaps()
        local git = require("gitsigns")
        vim.keymap.set("n", "<leader>gb", function()
            git.blame_line({ full = true })
        end, { desc = "Blame Line" })
        vim.keymap.set("n", "<leader>gB", git.blame, { desc = "Blame Buffer" })
        vim.keymap.set({ "n", "x" }, "<leader>gr", ":Gitsigns reset_hunk<CR>", { desc = "Reset Hunk" })
    end
    keymaps()
end

local THEME_FILE = TEMP_DIR .. "/shmn/nvim-base16-theme.txt"
local THEME_WATCHER_HANDLE = nil

local function apply_theme()
    if vim.uv.fs_stat(THEME_FILE) then
        local content = vim.fn.readfile(THEME_FILE)
        local theme = table.concat(content, "\n"):gsub("%s+", "")

        if theme ~= "" then
            pcall(vim.cmd.colorscheme, theme)
            return theme
        end
    else
        local default_theme = "base24-flexoki-dark"
        pcall(vim.cmd.colorscheme, default_theme)
        return default_theme
    end
end

local function watch_theme_file()
    if not THEME_WATCHER_HANDLE then
        THEME_WATCHER_HANDLE = vim.uv.new_fs_event()

        if THEME_WATCHER_HANDLE then
            vim.uv.fs_event_start(THEME_WATCHER_HANDLE, THEME_FILE, {}, function(err)
                if err then
                    return
                end

                -- Neovim API calls must be scheduled on the main thread
                vim.schedule(apply_theme)
            end)
        end
    end
end

local function setup_theme()
    vim.pack.add({
        "https://github.com/nvim-tree/nvim-web-devicons",
        "https://github.com/nvim-mini/mini.icons",
        "https://github.com/tinted-theming/tinted-nvim",
    })
    require("tinted-nvim").setup()
    apply_theme()
    watch_theme_file()

    local function execute()
        local theme = apply_theme()
        vim.notify(string.format("Applied theme %s", theme))
    end

    local function user_commands()
        vim.api.nvim_create_user_command("ShmnApplyTheme", execute, { desc = "Apply theme" })
    end

    local function keymaps()
        vim.keymap.set("n", "<leader>ut", execute, { desc = "Apply theme" })
    end
    user_commands()
    keymaps()
end

local function setup_terminal()
    vim.pack.add({ "https://github.com/shamone03/shmn-terminal.nvim" })
    require("shmn-terminal").setup({
        width = 0.7,
        height = 0.7,
    })

    local function keymaps()
        local terminal = require("shmn-terminal")
        vim.keymap.set({ "n", "t" }, "<C-_>", terminal.shmn_terminal, { desc = "Toggle terminal" })
        vim.keymap.set({ "n", "t" }, "<C-/>", terminal.shmn_terminal, { desc = "Toggle terminal" })
    end
    keymaps()
end

local function setup_autocomplete_pairs()
    vim.pack.add({ "https://github.com/nvim-mini/mini.pairs" })
    require("mini.pairs").setup()
end

local function setup_surround_pairs()
    vim.pack.add({ "https://github.com/nvim-mini/mini.surround" })
    require("mini.surround").setup()
end

local function setup_autocmds()
    vim.api.nvim_create_autocmd("BufReadPost", {
        callback = function()
            local mark = vim.api.nvim_buf_get_mark(0, '"')
            local lcount = vim.api.nvim_buf_line_count(0)
            if mark[1] > 0 and mark[1] <= lcount then
                pcall(vim.api.nvim_win_set_cursor, 0, mark)
            end
        end,
    })
    -- disable process exited 0 message in terminal buffers
    vim.api.nvim_clear_autocmds({ group = "nvim.terminal", event = "TermClose" })

    vim.api.nvim_create_autocmd("FileType", {
        pattern = { "cpp", "h" },
        callback = function()
            vim.opt_local.expandtab = false
        end,
    })
end

local function setup_session_management()
    vim.pack.add({ "https://github.com/shamone03/shmn-sessions.nvim" })
    require("shmn-sessions").setup()
end

local function setup_lsp_status()
    vim.pack.add({ "https://github.com/j-hui/fidget.nvim" })
    require("fidget").setup({})
end

local function setup_flash()
    vim.pack.add({ "https://github.com/folke/flash.nvim" })
    require("flash").setup()
    local function keymaps()
        vim.keymap.set({ "n", "x", "o" }, "s", function()
            require("flash").jump()
        end, { desc = "Flash" })
        vim.keymap.set({ "n", "x", "o" }, "S", function()
            require("flash").treesitter()
        end, { desc = "Flash Treesitter" })
        vim.keymap.set("o", "r", function()
            require("flash").remote()
        end, { desc = "Remote Flash" })
        vim.keymap.set({ "o", "x" }, "R", function()
            require("flash").treesitter_search()
        end, { desc = "Treesitter Search" })
        vim.keymap.set("c", "<c-s>", function()
            require("flash").toggle()
        end, { desc = "Toggle Flash Search" })
    end
    keymaps()
end

setup_autocmds()
setup_common_keymaps()
setup_autocomplete_pairs()
setup_surround_pairs()
if vim.g.vscode then
    return
end

setup_lsp()
setup_lsp_status()
setup_treesitter()

setup_picker()
setup_tab_bars()
setup_explorer()
setup_autocomplete_menu()
setup_dashboard()
setup_git_hints()
setup_terminal()
setup_keymap_hints()
setup_session_management()
setup_flash()

setup_theme()
if vim.g.neovide then
    return
end
if vim.g.shmn_animations_enabled then
    setup_smooth_scroll()
    setup_smooth_cursor()
end
