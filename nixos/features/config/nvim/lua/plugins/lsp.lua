return {
  { "mason.nvim",           enabled = false },
  { "mason-lspconfig.nvim", enabled = false },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- nixd gives NixOS option completion from this flake; nil_ls was slow
        -- on large .nix files. `<nixpkgs>` comes from nix.nixPath in general.nix.
        nixd = {
          settings = {
            nixd = {
              nixpkgs = {
                expr = "import <nixpkgs> { }",
              },
              formatting = {
                command = { "alejandra", "--quiet" },
              },
              options = {
                nixos = {
                  expr = '(builtins.getFlake (toString ./.)).nixosConfigurations.Omega.options',
                },
              },
            },
          },
        },
        ts_ls   = {},
        lua_ls  = {
          settings = {
            Lua = {
              workspace = {
                ignoreDir = {
                  "**/*.lua.tmpl",
                  "**/colors/matugen.lua",
                },
              },
            },
          },
        },
        cssls   = {},
        hyprls  = {},
        html    = {},
        pyright = {},
        clangd  = {},
        qmlls   = {},
      },
    },
  },
}
