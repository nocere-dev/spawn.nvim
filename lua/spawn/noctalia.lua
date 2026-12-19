local M = {}

-- Noctalia template exporting the palette values used by the plugin.
local template = [=[
{
  "mode": "{{ mode }}",
  "colors": {
    "primary": "{{ colors.primary.default.hex }}",
    "secondary": "{{ colors.secondary.default.hex }}",
    "tertiary": "{{ colors.tertiary.default.hex }}",
    "background": "{{ colors.background.default.hex }}",
    "surface": "{{ colors.surface.default.hex }}",
    "on_surface": "{{ colors.on_surface.default.hex }}",
    "outline": "{{ colors.outline.default.hex }}",
    "outline_variant": "{{ colors.outline_variant.default.hex }}"
  }
}
]=]

-- Noctalia registration file.
local config = [=[
[theme.templates.user.nvim_spawn]
input_path = "templates/nvim-spawn.json"
output_path = "$XDG_CACHE_HOME/nvim-spawn/noctalia.json"
]=]

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO, {
        title = "Spawn",
    })
end

local function read_file(path)
    if vim.fn.filereadable(path) ~= 1 then
        return nil
    end

    return table.concat(vim.fn.readfile(path), "\n")
end

local function normalize(content)
    return content:gsub("\r\n", "\n"):gsub("\n+$", "")
end

-- Return "missing", "same", or "conflict".
-- Existing user files are never overwritten.
local function check_file(path, expected)
    local stat = vim.uv.fs_lstat(path)

    if not stat then
        return "missing"
    end

    if stat.type ~= "file" then
        return "conflict"
    end

    local existing = read_file(path)
    if existing == nil then
        return "conflict"
    end

    if normalize(existing) == normalize(expected) then
        return "same"
    end

    return "conflict"
end

local function write_file(path, content)
    local lines = vim.split(content, "\n", { plain = true })

    if lines[#lines] == "" then
        table.remove(lines)
    end

    local ok, result = pcall(vim.fn.writefile, lines, path)
    if not ok then
        return false, result
    end

    if result ~= 0 then
        return false, "writefile returned " .. tostring(result)
    end

    return true
end

local function run_noctalia(arguments)
    local command = { "noctalia" }
    vim.list_extend(command, arguments)

    local ok, output = pcall(vim.fn.system, command)
    if not ok then
        return false, tostring(output)
    end

    local exit_code = vim.v.shell_error
    return exit_code == 0, vim.trim(output or "")
end

local function valid_hex(color)
    return type(color) == "string"
        and color:match("^#%x%x%x%x%x%x$") ~= nil
end

local function read_valid_palette(path)
    local content = read_file(path)
    if not content then
        return nil
    end

    local ok, palette = pcall(vim.json.decode, content)
    if not ok or type(palette) ~= "table"
        or type(palette.colors) ~= "table" then
        return nil
    end

    if not valid_hex(palette.colors.primary)
        or not valid_hex(palette.colors.secondary) then
        return nil
    end

    return palette
end

function M.install()
    -- Check for the Noctalia CLI.
    if vim.fn.executable("noctalia") ~= 1 then
        notify(
            "Noctalia CLI was not found. Is Noctalia installed?",
            vim.log.levels.WARN
        )
        return false
    end

    -- NOCTALIA_CONFIG_HOME is a base directory; Noctalia appends /noctalia.
    local config_root = vim.env.NOCTALIA_CONFIG_HOME
        or vim.env.XDG_CONFIG_HOME
        or vim.fn.expand("~/.config")

    local cache_root = vim.env.XDG_CACHE_HOME
        or vim.fn.expand("~/.cache")

    local noctalia_dir = vim.fs.joinpath(config_root, "noctalia")
    local template_dir = vim.fs.joinpath(noctalia_dir, "templates")

    local config_path = vim.fs.joinpath(
        noctalia_dir,
        "nvim-spawn.toml"
    )

    local template_path = vim.fs.joinpath(
        template_dir,
        "nvim-spawn.json"
    )

    local output_path = vim.fs.joinpath(
        cache_root,
        "nvim-spawn",
        "noctalia.json"
    )

    -- Refuse to overwrite files that do not match this integration.
    local config_state = check_file(config_path, config)
    local template_state = check_file(template_path, template)

    if config_state == "conflict" or template_state == "conflict" then
        local conflicts = {}

        if config_state == "conflict" then
            table.insert(conflicts, config_path)
        end

        if template_state == "conflict" then
            table.insert(conflicts, template_path)
        end

        notify(
            "Existing files were found and will not be overwritten:\n\n"
                .. table.concat(conflicts, "\n"),
            vim.log.levels.ERROR
        )
        return false
    end

    -- Only prompt when at least one integration file needs creating.
    if config_state == "missing" or template_state == "missing" then
        local message = table.concat({
            "Install the Noctalia palette integration?",
            "",
            "Files to create:",
            config_path,
            template_path,
            "",
            "Palette output:",
            output_path,
            "",
            "Existing files will not be overwritten.",
            "Noctalia will reload its configuration and render the palette.",
            "",
            "Continue?",
        }, "\n")

        local choice = vim.fn.confirm(
            message,
            "&Install\n&Cancel",
            2,
            "Question"
        )

        if choice ~= 1 then
            notify("Noctalia integration installation cancelled.")
            return false
        end
    else
        notify("Noctalia integration already exists. Refreshing it.")
    end

    -- Create the required directories.
    vim.fn.mkdir(template_dir, "p")
    vim.fn.mkdir(vim.fs.dirname(output_path), "p")

    if vim.fn.isdirectory(template_dir) ~= 1 then
        notify(
            "Could not create the Noctalia template directory.",
            vim.log.levels.ERROR
        )
        return false
    end

    -- Write the template first.
    local created_template = false

    if template_state == "missing" then
        local ok, err = write_file(template_path, template)
        if not ok then
            notify(
                "Could not write the Noctalia template:\n" .. tostring(err),
                vim.log.levels.ERROR
            )
            return false
        end

        created_template = true
    end

    -- Register the template with Noctalia.
    if config_state == "missing" then
        local ok, err = write_file(config_path, config)
        if not ok then
            if created_template then
                vim.fn.delete(template_path)
            end

            notify(
                "Could not write the Noctalia configuration:\n"
                    .. tostring(err),
                vim.log.levels.ERROR
            )
            return false
        end
    end

    -- Reload Noctalia's merged configuration.
    local reloaded, reload_output = run_noctalia({
        "msg",
        "config-reload",
    })

    if not reloaded then
        notify(
            "Integration files were created, but Noctalia could not reload.\n\n"
                .. reload_output
                .. "\n\nTry running: noctalia msg config-reload",
            vim.log.levels.WARN
        )
        return false
    end

    -- Render the registered template using the active palette.
    local applied, apply_output = run_noctalia({
        "msg",
        "templates-apply",
    })

    if not applied then
        notify(
            "Configuration reloaded, but the palette could not be generated.\n\n"
                .. apply_output
                .. "\n\nTry running: noctalia msg templates-apply",
            vim.log.levels.WARN
        )
        return false
    end

    -- Wait for Noctalia to produce a valid palette, not merely any JSON file.
    local generated = vim.wait(5000, function()
        return read_valid_palette(output_path) ~= nil
    end, 100)

    if not generated then
        notify(
            "Noctalia did not produce a valid palette within 5 seconds.\n\n"
                .. "Expected file:\n"
                .. output_path
                .. "\n\nThe template must contain valid primary and secondary colours.\n"
                .. "Try running: noctalia msg templates-apply",
            vim.log.levels.ERROR
        )
        return false
    end

    notify("Noctalia palette integration installed successfully!")
    return true
end

return M
