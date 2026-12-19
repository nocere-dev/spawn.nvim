# Spawn.Nvim

A simple floating file creator for Neovim. Quickly create files in your current working directory or choose another destination, without leaving your current editing session.

![spawn.nvim screenshot](assets/screenshot.png)

## Installation

**lazy.nvim**

```lua
{
    "nocere-dev/spawn.nvim",
    config = true,
}
```

**vim.pack**

```lua
vim.pack.add({
    "https://github.com/nocere-dev/spawn.nvim",
})
```

**packer.nvim**

```lua
use "nocere-dev/spawn.nvim"
```

**vim-plug**

```vim
Plug 'nocere-dev/spawn.nvim'
```

## Usage

Open the file creator with:

```lua
require("spawn").create()
```

### Keybinding

Spawn doesn't define a global keybinding by default. Add your own to your Neovim configuration:

```lua
vim.keymap.set("n", "<leader>nf", function()
    require("spawn").create()
end, { desc = "Create file" })
```

### Dialog controls

| Key | Action |
|---|---|
| `Tab` | Switch between filename and directory |
| `Enter` | Move from filename to directory |
| `Enter` | Create the file from the directory field |
| `Esc` | Close the dialog |
| `Ctrl-C` | Close the dialog |

The current working directory is used by default, but you can specify another existing directory.

## Noctalia theming (optional)

Spawn can automatically match your Noctalia desktop theme.

Run the following command inside Neovim:

```vim
:SpawnInstallNoctalia
```

Confirm the installation when prompted. Spawn handles the template registration and palette generation automatically.

## Configuration

Spawn works out of the box. You can optionally customise its highlight groups:

```lua
require("spawn").setup({
    theme = {
        title = "FloatTitle",
        active = "DiagnosticInfo",
        border = "FloatBorder",
    },
})
```

Noctalia integration is entirely optional.
