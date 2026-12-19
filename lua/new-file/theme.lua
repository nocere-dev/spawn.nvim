-- Theme links for the new-file dialog.
-- By default, standard Neovim groups supply the colors. Set palette_path to
-- consume a generated Fastfetch/Noctalia palette instead.
local M = {}

local defaults = {
    title = "FloatTitle",
    active = "DiagnosticInfo",
    border = "FloatBorder",
    palette_path = false,
}

local current = vim.deepcopy(defaults)
local augroup

local function read_wallpaper_colors(path)
    if type(path) ~= "string" or path == "" then
        return nil
    end

    local file = io.open(vim.fn.expand(path), "r")
    if not file then
        return nil
    end

    local content = file:read("*a")
    file:close()

    local ok, palette = pcall(vim.json.decode, content)
    if not ok or type(palette) ~= "table" then
        return nil
    end

    local display = palette.display
    local colors = type(display) == "table" and display.color
    if type(colors) ~= "table" then
        return nil
    end

    local accent = colors.keys
    local title = colors.title
    if type(accent) ~= "string" or not accent:match("^#%x%x%x%x%x%x$")
        or type(title) ~= "string" or not title:match("^#%x%x%x%x%x%x$") then
        return nil
    end

    return { accent = accent, title = title }
end

local function apply()
    local wallpaper = read_wallpaper_colors(current.palette_path)

    if wallpaper then
        vim.api.nvim_set_hl(0, "NewFileTitle", {
            fg = wallpaper.title,
            bold = true,
        })
        vim.api.nvim_set_hl(0, "NewFileActive", {
            fg = wallpaper.accent,
            bold = true,
        })
        vim.api.nvim_set_hl(0, "NewFileBorder", {
            fg = wallpaper.title,
        })
        return
    end

    vim.api.nvim_set_hl(0, "NewFileTitle", { link = current.title })
    vim.api.nvim_set_hl(0, "NewFileActive", { link = current.active })
    vim.api.nvim_set_hl(0, "NewFileBorder", { link = current.border })
end

---Configure highlight-group links or an optional wallpaper palette.
---When palette_path is set and contains display.color.keys/title, those colors
---override the linked highlight groups. Missing/invalid files fall back to the
---active Neovim colorscheme.
---@param opts? { title?: string, active?: string, border?: string, palette_path?: string|false }
function M.setup(opts)
    opts = opts or {}

    current = vim.tbl_extend("force", vim.deepcopy(defaults), opts)
    apply()

    if not augroup then
        augroup = vim.api.nvim_create_augroup("NewFileTheme", { clear = true })
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = augroup,
            callback = apply,
            desc = "Refresh new-file highlight links after colorscheme changes",
        })
    end
end

---Re-read the optional wallpaper palette, e.g. before opening the dialog.
function M.refresh()
    apply()
end

return M
