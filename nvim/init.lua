-------------------
-- CONFIGURATION --
-------------------
-- options
vim.opt.clipboard                     = "unnamedplus"
vim.opt.complete                      = { "o", "t" }
vim.opt.completeopt                   = { "fuzzy", "menuone", "noselect" }
vim.opt.expandtab                     = true
vim.opt.guifont                       = "Hurmit Nerd Font Propo:h10"
vim.opt.ignorecase                    = true
vim.opt.inccommand                    = "split"
vim.opt.mousescroll                   = { "ver:1", "hor:1" }
vim.opt.number                        = true
vim.opt.shiftwidth                    = 4
vim.opt.showcmd                       = false
vim.opt.signcolumn                    = "yes"
vim.opt.smartcase                     = true
vim.opt.smartindent                   = true
vim.opt.softtabstop                   = 4
vim.opt.splitbelow                    = true
vim.opt.splitright                    = true
vim.opt.swapfile                      = false
vim.opt.tabline                       = "[%{tabpagenr()}/%{tabpagenr('$')}] %f"
vim.opt.tabstop                       = 4
vim.opt.title                         = true
vim.opt.undofile                      = true
vim.opt.wrap                          = false
vim.opt.writebackup                   = false
-- globals
vim.g.everforest_background           = "soft"
vim.g.loaded_node_provider            = 0
vim.g.loaded_perl_provider            = 0
vim.g.loaded_python3_provider         = 0
vim.g.loaded_ruby_provider            = 0
vim.g.mapleader                       = " "
vim.g.neovide_cursor_animation_length = 0
vim.g.neovide_hide_mouse_when_typing  = true
vim.g.neovide_scroll_animation_length = 0

--------------
-- PACKAGES --
--------------
vim.pack.add({
    { name = "abolish",    src = "https://github.com/tpope/vim-abolish" },
    { name = "colorizer",  src = "https://github.com/norcalli/nvim-colorizer.lua" },
    { name = "diffview",   src = "https://github.com/sindrets/diffview.nvim" },
    { name = "everforest", src = "https://github.com/sainnhe/everforest" },
    { name = "fzf",        src = "https://github.com/ibhagwan/fzf-lua" },
    { name = "gitsigns",   src = "https://github.com/lewis6991/gitsigns.nvim" },
    { name = "oil",        src = "https://github.com/stevearc/oil.nvim" },
}, { confirm = false })
vim.cmd.colorscheme("everforest") -- theme: everforest
require("oil").setup({            -- directory navigation: oil
    skip_confirm_for_simple_edits = true,
    view_options = { show_hidden = true },
})
require("fzf-lua").setup({ -- file search/grep: fzf-lua
    "fzf-native",
    files = { follow = true },
    grep = { follow = true },
    fzf_opts = { ["--layout"] = "default" },
    winopts = { border = "none", fullscreen = true, preview = { hidden = true } },
})
require("diffview").setup({ -- git diff view options: diffview
    use_icons = false,
    file_panel = { win_config = { position = "bottom", height = 15 } },
})

--------------
-- AUTOCMDS --
--------------
local augroup = vim.api.nvim_create_augroup("UserCmds", { clear = true })
vim.api.nvim_create_autocmd({ "BufLeave", "ExitPre" }, {
    desc = "close modified scratch buffers without writing",
    group = augroup,
    command = [[if bufname('%') ==# '' | setlocal nomodified | endif]],
})
vim.api.nvim_create_autocmd("BufWritePre", {
    desc = "lsp format",
    group = augroup,
    callback = function(args)
        if next(vim.lsp.get_clients({ bufnr = args.buf, method = "textDocument/formatting" })) then
            vim.lsp.buf.format({ bufnr = args.buf, timeout_ms = 1000 })
        end
    end,
})
vim.api.nvim_create_autocmd("BufWritePre", {
    desc = "remove trailing whitespace/newlines",
    group = augroup,
    command = [[keeppatterns %s/\s\+$//e | keeppatterns %s/\($\n\s*\)\+\%$//e]],
})
vim.api.nvim_create_autocmd("FileType", {
    desc = "spell check and wrap lines in markdown/latex buffers",
    group = augroup,
    pattern = { "markdown", "tex" },
    command = [[setlocal spell wrap linebreak nolist]],
})
vim.api.nvim_create_autocmd("TextYankPost", {
    desc = "highlight on yank",
    group = augroup,
    callback = function() vim.hl.hl_op({ higroup = "Search", timeout = 100 }) end,
})

----------------------
-- CUSTOM FUNCTIONS --
----------------------
vim.api.nvim_create_user_command("CD", function()
    require("fzf-lua").fzf_exec("echo " .. vim.fn.expand('%:h') .. " && fd -t d -H", {
        actions = {
            ["ctrl-f"] = function(_, opts) vim.cmd("cd " .. opts.query) end,
            ["default"] = function(selected, opts)
                vim.cmd("cd " .. ((#selected > 0) and selected[1] or opts.query))
            end,
        },
    })
end, { desc = "select directory to cd into" })
vim.api.nvim_create_user_command("DiffBranch", function()
    require("fzf-lua").git_branches({
        cmd = "echo 'HEAD\nHEAD~1' && git branch --all --format='%(refname:short)'",
        actions = {
            ["ctrl-f"] = function(_, opts) vim.cmd("DiffviewOpen " .. opts.query) end,
            ["default"] = function(selected, opts)
                vim.cmd("DiffviewOpen " .. ((#selected > 0) and selected[1] or opts.query))
            end,
        },
    })
end, { desc = "select branch to diff changes on with fzf" })
vim.api.nvim_create_user_command("DiffWindows", function()
    if #vim.api.nvim_list_wins() ~= 2 then
        vim.notify("must be exactly two windows to diff", vim.log.levels.ERROR)
    elseif vim.o.diff then
        vim.cmd("diffoff!")
    else
        for _, id in ipairs(vim.api.nvim_list_wins()) do
            vim.api.nvim_set_current_win(id)
            vim.cmd("diffthis")
        end
    end
end, { desc = "toggle diff view of two windows" })

---------
-- LSP --
---------
vim.diagnostic.config({ severity_sort = true }) -- show error/warning diagnostices before info/hint
vim.lsp.enable(                                 -- enale servers configured in lsp directory
    vim.iter(vim.fs.dir(vim.fs.joinpath(vim.fn.stdpath("config"), "lsp")))
    :filter(function(name, type) return type == "file" and name:match("%.lua$") end)
    :map(function(name) return (name:gsub("%.lua$", "")) end)
    :totable()
)

-------------
-- KEYMAPS --
-------------
-- misc.
vim.keymap.set("n", "-", "<Plug>(nvim-dir-up)", { desc = "open parent directory" })
vim.keymap.set("n", "<c-s>", ":noautocmd w<cr>", { desc = "save without formatting" })
vim.keymap.set("v", "H", "<gv", { desc = "move block left" })
vim.keymap.set("v", "J", ":move '>+1<cr>gv=gv", { desc = "move block down" })
vim.keymap.set("v", "K", ":move '<-2<cr>gv=gv", { desc = "move block up" })
vim.keymap.set("v", "L", ">gv", { desc = "move block right" })
vim.keymap.set("n", "cd", ":CD<cr>", { desc = "cd into project root directory" })
vim.keymap.set("n", "yd", ":let @+=expand('%:p:h')<cr>", { desc = "yank file directory" })
vim.keymap.set("n", "yf", ":let @+=expand('%:p')<cr>", { desc = "yank file path" })
vim.keymap.set("n", "<leader>/", "gcc", { desc = "toggle comment line", remap = true })
vim.keymap.set("v", "<leader>/", "gcgv", { desc = "toggle comment selection", remap = true })
vim.keymap.set("n", "<leader>b", ":.!xargs printf '\\%b'<cr>", { desc = "interpret backslash characters" })
vim.keymap.set("n", "<leader>d", ":DiffWindows<cr>", { desc = "toggle diff" })
vim.keymap.set("t", "<esc>", "<c-\\><c-n>", { desc = "escape terminal mode" })

-- file search/grepping
local fzf = require("fzf-lua")
fzf.home_files = function() fzf.files({ cwd = vim.uv.os_homedir() }) end
fzf.config_files = function() fzf.files({ cwd = vim.fs.dirname(vim.fn.stdpath("config")) }) end
fzf.project_files = function() fzf.files({ cwd = vim.fs.joinpath(vim.uv.os_homedir(), "projects") }) end
vim.keymap.set("n", "<leader>fb", fzf.buffers, { desc = "buffers" })
vim.keymap.set("n", "<leader>fc", fzf.config_files, { desc = "config files" })
vim.keymap.set("n", "<leader>ff", fzf.files, { desc = "files" })
vim.keymap.set("n", "<leader>fg", fzf.live_grep_native, { desc = "grep" })
vim.keymap.set("n", "<leader>fh", fzf.home_files, { desc = "home files" })
vim.keymap.set("n", "<leader>fk", fzf.keymaps, { desc = "keymaps" })
vim.keymap.set("n", "<leader>fl", fzf.loclist, { desc = "location list" })
vim.keymap.set("n", "<leader>fo", fzf.oldfiles, { desc = "old files" })
vim.keymap.set("n", "<leader>fp", fzf.project_files, { desc = "all project files" })
vim.keymap.set("n", "<leader>fq", fzf.quickfix, { desc = "quickfix list" })
vim.keymap.set("n", "<leader>fr", fzf.resume, { desc = "resume search" })

-- git commands
local git = require("gitsigns")
vim.keymap.set("n", "]h", function() git.nav_hunk("next") end, { desc = "next hunk" })
vim.keymap.set("n", "[h", function() git.nav_hunk("prev") end, { desc = "previous hunk" })
vim.keymap.set("n", "[H", function() git.nav_hunk("first") end, { desc = "first hunk" })
vim.keymap.set("n", "]H", function() git.nav_hunk("last") end, { desc = "last hunk" })
vim.keymap.set("n", "<leader>gb", git.blame, { desc = "blame buffer" })
vim.keymap.set("n", "<leader>gc", fzf.git_branches, { desc = "checkout branch" })
vim.keymap.set("n", "<leader>gd", ":DiffBranch<cr>", { desc = "diff selected branch" })
vim.keymap.set({ "n", "v" }, "<leader>gr", git.reset_hunk, { desc = "reset hunk" })
vim.keymap.set({ "n", "v" }, "<leader>gs", git.stage_hunk, { desc = "stage hunk" })
vim.keymap.set("n", "<leader>gR", git.reset_buffer, { desc = "reset buffer" })
vim.keymap.set("n", "<leader>gS", git.stage_buffer, { desc = "stage buffer" })
vim.keymap.set("n", "<leader>gU", git.reset_buffer_index, { desc = "soft reset buffer" })

-- lsp shortcuts
vim.keymap.set("n", "<leader>ll", vim.diagnostic.setloclist, { desc = "diagnostic local list" })
vim.keymap.set("n", "<leader>lq", vim.diagnostic.setqflist, { desc = "diagnostic quickfix list" })
