local M = {}

local theme = require("spawn.theme")
local noctalia = require("spawn.noctalia")

local defaults = {
    theme = {
        title = "FloatTitle",
        active = "DiagnosticInfo",
        border = "FloatBorder",
        palette_path = false,
    },
}

local current = vim.deepcopy(defaults)

function M.setup(opts)
    opts = opts or {}
    current = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts)
    theme.setup(current.theme)
end

function M.install_noctalia()
    -- Installing the integration is an explicit request to enable it.
    -- This also switches a development session out of palette_path = "".
    local installed = noctalia.install()

    if not installed then
        return
    end

    current.theme.palette_path = false
    theme.setup(current.theme)

    vim.notify(
        "Noctalia palette loaded into the spawn dialog.",
        vim.log.levels.INFO,
        { title = "Spawn" }
    )
end

pcall(vim.api.nvim_del_user_command, "SpawnInstallNoctalia")

vim.api.nvim_create_user_command(
    "SpawnInstallNoctalia",
    M.install_noctalia,
    {
        desc = "Install Noctalia palette integration",
    }
)

function M.create()
    theme.refresh()

    local original_win = vim.api.nvim_get_current_win()

    -- ==========================================
    -- BORDER STYLE
    -- ==========================================

    local function make_border(highlight)
        return {
            { "┏", highlight },
            { "━", highlight },
            { "┓", highlight },
            { "┃", highlight },
            { "┛", highlight },
            { "━", highlight },
            { "┗", highlight },
            { "┃", highlight },
        }
    end

    -- ==========================================
    -- INITIAL VALUES
    -- ==========================================

    local cwd = vim.fn.getcwd()

    -- ==========================================
    -- BUFFERS
    -- ==========================================

    local main_buf = vim.api.nvim_create_buf(false, true)
    local name_buf = vim.api.nvim_create_buf(false, true)
    local dir_buf = vim.api.nvim_create_buf(false, true)

    vim.api.nvim_buf_set_lines(main_buf, 0, -1, false, {
        "", "", "", "", "",
        "", "", "", "", "",
    })

    vim.api.nvim_buf_set_lines(name_buf, 0, -1, false, { "" })
    vim.api.nvim_buf_set_lines(dir_buf, 0, -1, false, { cwd })

    for _, buf in ipairs({ main_buf, name_buf, dir_buf }) do
        vim.bo[buf].buflisted = false
        vim.bo[buf].bufhidden = "wipe"
    end

    vim.bo[main_buf].modifiable = false

    -- ==========================================
    -- WINDOW DIMENSIONS
    -- ==========================================

    local width = math.min(72, vim.o.columns - 6)
    local height = 12

    local row = math.floor((vim.o.lines - height) / 2)
    local col = math.floor((vim.o.columns - width) / 2)

    local input_width = width - 14
    local input_col = col + 7

    -- ==========================================
    -- MAIN WINDOW
    -- ==========================================

    local main_win = vim.api.nvim_open_win(main_buf, false, {
        relative = "editor",
        width = width,
        height = height,
        row = row,
        col = col,
        style = "minimal",
        border = make_border("SpawnOuterBorder"),
        title = " CREATE FILE ",
        title_pos = "center",
        footer = " Enter: Confirm    Esc: Close ",
        footer_pos = "center",
        zindex = 40,
    })

    vim.wo[main_win].winhighlight =
        "Normal:NormalFloat," ..
        "FloatBorder:SpawnOuterBorder," ..
        "FloatTitle:SpawnTitle," ..
        "FloatFooter:SpawnTitle"

    -- ==========================================
    -- INPUT WINDOWS
    -- ==========================================

    local name_win = vim.api.nvim_open_win(name_buf, false, {
        relative = "editor",
        width = input_width,
        height = 1,
        row = row + 3,
        col = input_col,
        style = "minimal",
        border = make_border("FloatBorder"),
        title = " FILENAME ",
        title_pos = "left",
        zindex = 50,
    })

    local dir_win = vim.api.nvim_open_win(dir_buf, false, {
        relative = "editor",
        width = input_width,
        height = 1,
        row = row + 7,
        col = input_col,
        style = "minimal",
        border = make_border("FloatBorder"),
        title = " DIRECTORY ",
        title_pos = "left",
        zindex = 50,
    })

    -- ==========================================
    -- ACTIVE FIELD STYLING
    -- ==========================================

    local function update_active(active)
        local name_border = active == 1
            and "SpawnActive"
            or "SpawnBorder"

        local dir_border = active == 2
            and "SpawnActive"
            or "SpawnBorder"

        vim.wo[name_win].winhighlight =
            "Normal:NormalFloat," ..
            "FloatBorder:" .. name_border ..
            ",FloatTitle:SpawnTitle"

        vim.wo[dir_win].winhighlight =
            "Normal:NormalFloat," ..
            "FloatBorder:" .. dir_border ..
            ",FloatTitle:SpawnTitle"
    end

    -- ==========================================
    -- CLOSE WINDOWS
    -- ==========================================

    local function close()
        vim.cmd("stopinsert")

        for _, win in ipairs({
            name_win,
            dir_win,
            main_win,
        }) do
            if vim.api.nvim_win_is_valid(win) then
                vim.api.nvim_win_close(win, true)
            end
        end

        if vim.api.nvim_win_is_valid(original_win) then
            vim.api.nvim_set_current_win(original_win)
        end
    end

    -- ==========================================
    -- FIELD NAVIGATION
    -- ==========================================

    local function focus_directory()
        local filename = vim.trim(
            vim.api.nvim_buf_get_lines(name_buf, 0, 1, false)[1]
        )

        if filename == "" then
            vim.notify("Enter a filename!", vim.log.levels.WARN)
            vim.api.nvim_set_current_win(name_win)
            vim.cmd("startinsert!")
            return
        end

        update_active(2)

        vim.api.nvim_set_current_win(dir_win)

        local directory = vim.api.nvim_buf_get_lines(
            dir_buf, 0, 1, false
        )[1]

        vim.api.nvim_win_set_cursor(dir_win, {
            1,
            #directory,
        })

        vim.cmd("startinsert!")
    end

    -- ==========================================
    -- FILE CREATION
    -- ==========================================

    local function create_file()
        vim.cmd("stopinsert")

        local filename = vim.trim(
            vim.api.nvim_buf_get_lines(name_buf, 0, 1, false)[1]
        )

        local directory = vim.trim(
            vim.api.nvim_buf_get_lines(dir_buf, 0, 1, false)[1]
        )

        if filename == "" then
            vim.notify("Enter a filename!", vim.log.levels.WARN)
            vim.api.nvim_set_current_win(name_win)
            vim.cmd("startinsert!")
            return
        end

        if filename == "." or filename == ".."
            or filename:find("/", 1, true) then
            vim.notify("Invalid filename!", vim.log.levels.WARN)
            vim.api.nvim_set_current_win(name_win)
            vim.cmd("startinsert!")
            return
        end

        directory = vim.fn.fnamemodify(
            vim.fn.expand(directory), ":p"
        )

        if vim.fn.isdirectory(directory) ~= 1 then
            vim.notify(
                "Directory does not exist!",
                vim.log.levels.ERROR
            )
            vim.api.nvim_set_current_win(dir_win)
            vim.cmd("startinsert!")
            return
        end

        local path = vim.fs.joinpath(directory, filename)

        if vim.uv.fs_stat(path) then
            vim.notify(
                "File already exists!",
                vim.log.levels.ERROR
            )
            vim.api.nvim_set_current_win(name_win)
            vim.cmd("startinsert!")
            return
        end

        close()

        vim.cmd("edit " .. vim.fn.fnameescape(path))
        vim.cmd("startinsert")
    end

    -- ==========================================
    -- KEYBINDINGS
    -- ==========================================

    local name_opts = {
        buffer = name_buf,
        silent = true,
    }

    local dir_opts = {
        buffer = dir_buf,
        silent = true,
    }

    local function switch_field()
        if vim.api.nvim_get_current_win() == name_win then
            focus_directory()
        else
            update_active(1)
            vim.api.nvim_set_current_win(name_win)
            vim.api.nvim_win_set_cursor(name_win, { 1, 0 })
            vim.cmd("startinsert!")
        end
    end
    
    vim.keymap.set({ "n", "i" }, "<Tab>", switch_field, {
        buffer = name_buf,
        silent = true,
        noremap = true,
    })
    
    vim.keymap.set({ "n", "i" }, "<Tab>", switch_field, {
        buffer = dir_buf,
        silent = true,
        noremap = true,
    })    

    vim.keymap.set(
        { "n", "i" },
        "<CR>",
        focus_directory,
        name_opts
    )

    vim.keymap.set(
        { "n", "i" },
        "<CR>",
        create_file,
        dir_opts
    )

    for _, buf in ipairs({ name_buf, dir_buf }) do
        local opts = {
            buffer = buf,
            silent = true,
        }

        vim.keymap.set({ "n", "i" }, "<Esc>", close, opts)
        vim.keymap.set({ "n", "i" }, "<C-c>", close, opts)
    end

    -- ==========================================
    -- INITIAL STATE
    -- ==========================================

    update_active(1)

    vim.api.nvim_set_current_win(name_win)
    vim.api.nvim_win_set_cursor(name_win, { 1, 0 })

    vim.cmd("startinsert!")
end

return M
