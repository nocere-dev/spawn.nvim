## Installation

### vim.pack (Neovim)

```lua
vim.pack.add({
    "https://github.com/nocere-dev/spawn.nvim",
})
```

### lazy.nvim

```lua
{
    "nocere-dev/spawn.nvim",
    config = function()
        require("spawn").setup()
    end,
}
```

### packer.nvim

```lua
use {
    "nocere-dev/spawn.nvim",
    config = function()
        require("spawn").setup()
    end,
}
```

### vim-plug

```vim
Plug 'nocere-dev/spawn.nvim'
```

Then add the following to your Neovim configuration:

```lua
require("spawn").setup()
```

Run `:PlugInstall` to install the plugin.

### Manual installation

Clone the repository into Neovim's start package directory:

```bash
git clone https://github.com/nocere-dev/spawn.nvim \
    ~/.local/share/nvim/site/pack/plugins/start/spawn.nvim
```

Then add the following to your Neovim configuration:

```lua
require("spawn").setup()
```

## Setup

After installation, Spawn is ready to use. No additional configuration is required.

## Noctalia integration

Spawn includes optional integration with [Noctalia](https://github.com/noctalia-dev/noctalia-shell), allowing the dialog to automatically match your desktop theme.

### Requirements

- Noctalia installed and running.
- The `noctalia` CLI available in your system's `PATH`.
- Spawn installed and loaded in Neovim.

### Installation

You don't need to manually configure Noctalia or create any template files.

1. Open Neovim.
2. Run:

   ```vim
   :SpawnInstallNoctalia
   ```

3. Confirm the installation when prompted.

Spawn will automatically:

- Create its Noctalia JSON template.
- Register the template with Noctalia.
- Reload the Noctalia configuration.
- Apply the template using your current theme.
- Generate a colour palette for Spawn.

Once installation succeeds, the dialog will use your Noctalia colours automatically.

### Colour mapping

Spawn uses two colours from Noctalia's active palette:

| Noctalia colour | Spawn element |
|---|---|
| `primary` | Outer border and active input |
| `secondary` | Dialog title and inactive input |

The palette is regenerated when Noctalia's templates are applied, so changes to your desktop theme are reflected in Spawn the next time the dialog opens.

### Palette location

The generated palette is stored at:

```text
~/.cache/nvim-spawn/noctalia.json
```

If `XDG_CACHE_HOME` is configured, Spawn uses that location instead.

### Troubleshooting

If the palette doesn't update:

1. Check that the Noctalia CLI is available:

   ```bash
   noctalia --help
   ```

2. Reload the Noctalia configuration:

   ```bash
   noctalia msg config-reload
   ```

3. Reapply the templates:

   ```bash
   noctalia msg templates-apply
   ```

4. Re-run the installer in Neovim:

   ```vim
   :SpawnInstallNoctalia
   ```

The installer will recognise its existing files and refresh the integration. It will not overwrite conflicting files.

### Disabling Noctalia integration

To disable automatic palette loading, set `palette_path` to an empty string:

```lua
require("spawn").setup({
    theme = {
        palette_path = "",
    },
})
```

To restore automatic palette detection, use the default value:

```lua
require("spawn").setup({
    theme = {
        palette_path = false,
    },
})
```

## Uninstallation

### Removing Spawn

Remove Spawn using your plugin manager.

**vim.pack**

Remove the `vim.pack.add()` entry from your configuration, then remove the plugin using your normal package cleanup workflow.

**lazy.nvim**

Remove the Spawn plugin entry from your plugin specifications.

**packer.nvim**

Remove the `use` entry for Spawn and run:

```vim
:PackerSync
```

**vim-plug**

Remove the following from your configuration:

```vim
Plug 'nocere-dev/spawn.nvim'
```

Then run:

```vim
:PlugClean
```

**Manual installation**

Remove the plugin directory:

```bash
rm -rf ~/.local/share/nvim/site/pack/plugins/start/spawn.nvim
```

### Removing the Noctalia integration

The Noctalia integration installs three files:

```text
~/.config/noctalia/
├── nvim-spawn.toml
└── templates/
    └── nvim-spawn.json

~/.cache/
└── nvim-spawn/
    └── noctalia.json
```

If you use custom `XDG_CONFIG_HOME`, `NOCTALIA_CONFIG_HOME` or `XDG_CACHE_HOME` directories, the files may be located elsewhere.

To remove the integration:

1. Remove `nvim_spawn` from your Noctalia configuration.
2. Delete the Spawn template registration file:

   ```bash
   rm ~/.config/noctalia/nvim-spawn.toml
   ```

3. Delete the Spawn template:

   ```bash
   rm ~/.config/noctalia/templates/nvim-spawn.json
   ```

4. Delete the generated palette:

   ```bash
   rm -rf ~/.cache/nvim-spawn
   ```

5. Reload Noctalia:

   ```bash
   noctalia msg config-reload
   ```

### Complete removal

To completely remove Spawn, uninstall the Neovim plugin and remove its Noctalia integration files.

Only remove the files listed above. Do not delete your entire Noctalia configuration or template directories, as they may contain settings and templates belonging to other applications.
