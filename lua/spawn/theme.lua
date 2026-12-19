-- Theme handling for the spawn dialog.
-- Uses Noctalia when its generated palette is available.
-- Otherwise derives colours from the active Neovim colorscheme.

local M = {}

local defaults = {
    title = "FloatTitle",
    active = "DiagnosticInfo",
    border = "FloatBorder",
    palette_path = false,
}

local current = vim.deepcopy(defaults)
local augroup

local function default_palette_path()
    local cache_home = vim.env.XDG_CACHE_HOME

    if type(cache_home) == "string" and cache_home ~= "" then
        return vim.fs.joinpath(
            cache_home,
            "nvim-spawn",
            "noctalia.json"
        )
    end

    return vim.fn.expand("~/.cache/nvim-spawn/noctalia.json")
end

-- ==========================================
-- HIGHLIGHT HELPERS
-- ==========================================

local function first_available(groups)
    for _, group in ipairs(groups) do
        local hl = vim.api.nvim_get_hl(0, {
            name = group,
            link = false,
        })

        if not vim.tbl_isempty(hl) then
            return hl
        end
    end

    return {}
end

-- ==========================================
-- NOCTALIA PALETTE
-- ==========================================

local function valid_hex(color)
    return type(color) == "string"
        and color:match("^#%x%x%x%x%x%x$") ~= nil
end

local function read_palette()
    local path = current.palette_path

    if path == false or path == nil then
        path = default_palette_path()
    elseif path == "" then
        return nil
    end

    if type(path) ~= "string" or path == "" then
        return nil
    end

    path = vim.fn.expand(path)

    local file = io.open(path, "r")
    if not file then
        return nil
    end

    local content = file:read("*a")
    file:close()

    local ok, palette = pcall(vim.json.decode, content)
    if not ok or type(palette) ~= "table" then
        return nil
    end

    local colors = palette.colors
    if type(colors) ~= "table"
        or not valid_hex(colors.primary)
        or not valid_hex(colors.secondary) then
        return nil
    end

    return {
        outer = colors.primary,
        active = colors.primary,
        inactive = colors.secondary,
        title = colors.secondary,
    }
end

-- ==========================================
-- NEOVIM COLOURSCHEME FALLBACK
-- ==========================================

local function apply_neovim()
    local title = first_available({
        current.title,
        "FloatTitle",
        "Title",
        "Normal",
    })

    local active = first_available({
        current.active,
        "DiagnosticInfo",
        "Special",
        "IncSearch",
        "Search",
        "Title",
    })

    local border = vim.deepcopy(title)

    vim.api.nvim_set_hl(0, "SpawnTitle", title)
    vim.api.nvim_set_hl(0, "SpawnOuterBorder", border)
    vim.api.nvim_set_hl(0, "SpawnActive", active)
    vim.api.nvim_set_hl(0, "SpawnBorder", border)
end

-- ==========================================
-- NOCTALIA THEMING
-- ==========================================

local function apply_noctalia(palette)
    vim.api.nvim_set_hl(0, "SpawnTitle", {
        fg = palette.title,
        bold = true,
    })

    vim.api.nvim_set_hl(0, "SpawnOuterBorder", {
        fg = palette.outer,
    })

    vim.api.nvim_set_hl(0, "SpawnActive", {
        fg = palette.active,
        bold = true,
    })

    vim.api.nvim_set_hl(0, "SpawnBorder", {
        fg = palette.inactive,
    })
end

-- ==========================================
-- APPLY THEME
-- ==========================================

local function apply()
    local palette = read_palette()

    if palette then
        apply_noctalia(palette)
        return "noctalia"
    end

    apply_neovim()
    return "colorscheme"
end

-- ==========================================
-- PUBLIC API
-- ==========================================

function M.setup(opts)
    opts = opts or {}

    current = vim.tbl_extend(
        "force",
        vim.deepcopy(defaults),
        opts
    )

    if not augroup then
        augroup = vim.api.nvim_create_augroup(
            "SpawnTheme",
            { clear = true }
        )
    end

    vim.api.nvim_clear_autocmds({
        group = augroup,
    })

    vim.api.nvim_create_autocmd("ColorScheme", {
        group = augroup,
        callback = apply,
        desc = "Refresh spawn highlights after colorscheme changes",
    })

    return apply()
end

function M.refresh()
    return apply()
end

return M
