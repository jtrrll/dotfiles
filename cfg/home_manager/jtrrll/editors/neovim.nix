{
  pkgs,
  ...
}:
{
  config = {
    home = {
      packages = [ pkgs.neovim ];
      sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
      };
    };

    xdg.configFile."nvim/lua/plugins/theme.lua".text = ''
      return {
        {
          dir = "${pkgs.vimPlugins.vscode-nvim}",
          name = "vscode.nvim",
          lazy = false,
          priority = 11000,
        },
        {
          "LazyVim/LazyVim",
          opts = {
            colorscheme = "vscode",
          },
        },
        { "folke/tokyonight.nvim", enabled = false },
        { "catppuccin/nvim", name = "catppuccin", enabled = false },
      }
    '';
  };
}
