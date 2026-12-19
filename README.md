# spawn.nvim

A simple floating file creator for Neovim. Create files without leaving your current editing session.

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

- Enter a filename and destination directory.
- Press `Enter` to move between fields and create the file.
- Press `Esc` to close the dialog.
- The current working directory is used by default.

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
