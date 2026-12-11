{
  config,
  lib,
  pkgs,
  wlib,
  ...
}:
let
  renderLazySpec =
    spec:
    if builtins.isString spec then
      lib.generators.toLua { } spec
    else
      let
        positional = lib.optional (spec ? repo) (lib.generators.toLua { } spec.repo);
        normalized =
          (removeAttrs spec [
            "repo"
            "pkg"
          ])
          // lib.optionalAttrs (spec ? pkg) { dir = "${spec.pkg}"; };
        named = lib.mapAttrsToList (
          k: v: "[${lib.generators.toLua { } k}] = ${lib.generators.toLua { } v}"
        ) normalized;
      in
      "{ ${lib.concatStringsSep ", " (positional ++ named)} }";

  renderedSpecs = "{" + lib.concatMapStringsSep ",\n" renderLazySpec config.lazy.plugins + "}";
in
{
  imports = [
    wlib.wrapperModules.neovim
    ./command_display.nix
    ./formatting.nix
    ./linting.nix
    ./vim_options.nix
  ];

  options.lazy = {
    settings = lib.mkOption {
      type = wlib.types.structuredValueWith {
        typeName = "lua";
        extraValueTypes = lib.types.luaInline;
      };
      default = { };
      description = "Options passed to `require('lazy').setup(...)`.";
    };

    plugins = lib.mkOption {
      type = lib.types.listOf (lib.types.either lib.types.str (lib.types.attrsOf lib.types.anything));
      default = [ ];
      description = ''
        List of Lazy.nvim plugin specs. Supports `repo` (emitted as the
        positional `[1]` plugin string), `pkg` (translated to `dir`), and any
        standard Lazy.nvim spec fields.
      '';
    };
  };

  config = {
    package = lib.mkDefault pkgs.neovim-unwrapped;

    drv.meta = {
      description = lib.mkDefault "Neovim distribution built with nix-wrapper-modules";
      platforms = lib.mkDefault lib.platforms.unix;
      sourceProvenance = lib.mkDefault [ lib.sourceTypes.fromSource ];
    };

    passthru.tests = {
      version = pkgs.testers.testVersion {
        package = config.wrapper;
        version = "v${config.package.version}";
      };
    };

    hosts = {
      node.nvim-host.enable = lib.mkDefault false;
      perl.nvim-host.enable = lib.mkDefault false;
      python3.nvim-host.enable = lib.mkDefault false;
      ruby.nvim-host.enable = lib.mkDefault false;
    };

    runtimePkgs = [
      pkgs.lua-language-server
      pkgs.tree-sitter
    ];

    settings = {
      aliases = [
        "vi"
        "vim"
      ];
      block_normal_config = lib.mkDefault false;
    };

    lazy = {
      settings = {
        defaults.lazy = lib.mkDefault false;
        checker.enabled = lib.mkDefault true;
        dev.patterns = lib.mkDefault [ ];
        performance = {
          reset_packpath = lib.mkDefault false;
          rtp.reset = lib.mkDefault false;
        };
      };

      plugins = lib.mkBefore [
        {
          pkg = pkgs.vimPlugins.LazyVim;
          name = "LazyVim";
          lazy = false;
        }
        { import = "lazyvim.plugins"; }
        # keep-sorted start
        { import = "lazyvim.plugins.extras.dap.core"; }
        { import = "lazyvim.plugins.extras.lang.clangd"; }
        { import = "lazyvim.plugins.extras.lang.cmake"; }
        { import = "lazyvim.plugins.extras.lang.docker"; }
        { import = "lazyvim.plugins.extras.lang.erlang"; }
        { import = "lazyvim.plugins.extras.lang.git"; }
        { import = "lazyvim.plugins.extras.lang.gleam"; }
        { import = "lazyvim.plugins.extras.lang.go"; }
        { import = "lazyvim.plugins.extras.lang.haskell"; }
        { import = "lazyvim.plugins.extras.lang.java"; }
        { import = "lazyvim.plugins.extras.lang.json"; }
        { import = "lazyvim.plugins.extras.lang.lean"; }
        { import = "lazyvim.plugins.extras.lang.markdown"; }
        { import = "lazyvim.plugins.extras.lang.nix"; }
        { import = "lazyvim.plugins.extras.lang.nushell"; }
        { import = "lazyvim.plugins.extras.lang.python"; }
        { import = "lazyvim.plugins.extras.lang.rust"; }
        { import = "lazyvim.plugins.extras.lang.sql"; }
        { import = "lazyvim.plugins.extras.lang.terraform"; }
        { import = "lazyvim.plugins.extras.lang.toml"; }
        { import = "lazyvim.plugins.extras.lang.typescript"; }
        { import = "lazyvim.plugins.extras.lang.typst"; }
        { import = "lazyvim.plugins.extras.lang.yaml"; }
        { import = "lazyvim.plugins.extras.lang.zig"; }
        { import = "lazyvim.plugins.extras.test.core"; }
        { import = "lazyvim.plugins.extras.util.dot"; }
        # keep-sorted end
        {
          repo = "folke/snacks.nvim";
          opts.picker.sources.explorer.layout.layout.position = "right";
        }
        {
          repo = "nvim-lualine/lualine.nvim";
          opts = lib.generators.mkLuaInline ''
            function(_, opts)
              table.insert(opts.sections.lualine_x, 1, _G.command_statusline)
              opts.sections.lualine_c[1] = LazyVim.lualine.root_dir({ cwd = true })
              opts.sections.lualine_z = {}
              return opts
            end
          '';
        }
        {
          repo = "mason-org/mason.nvim";
          enabled = false;
        }
        {
          repo = "mason-org/mason-lspconfig.nvim";
          enabled = false;
        }
        {
          repo = "jay-babu/mason-nvim-dap.nvim";
          enabled = false;
        }
        {
          repo = "neovim/nvim-lspconfig";
          opts.inlay_hints.enabled = false;
          opts.servers = {
            gdscript = { };
            roc = {
              cmd = [
                "roc"
                "experimental-lsp"
              ];
              filetypes = [ "roc" ];
              root_markers = [
                "main.roc"
                ".git"
              ];
            };
          };
        }
        {
          repo = "nvim-treesitter/nvim-treesitter";
          opts.ensure_installed = [
            "gdscript"
            "roc"
          ];
        }
      ];
    };

    specs = {
      lazy-setup = {
        data = pkgs.vimPlugins.lazy-nvim;
        before = [ "INIT_MAIN" ];
        config = ''
          vim.opt.rtp:prepend(${lib.generators.toLua { } "${pkgs.vimPlugins.lazy-nvim}"})
          local specs = ${renderedSpecs}
          if vim.fn.isdirectory(vim.fn.stdpath("config") .. "/lua/plugins") == 1 then
            table.insert(specs, { import = "plugins" })
          end
          local lazy_opts = ${lib.generators.toLua { } config.lazy.settings}
          lazy_opts.spec = specs
          require("lazy").setup(lazy_opts)
        '';
      };

      user-init = {
        data = null;
        after = [ "INIT_MAIN" ];
        config = ''
          local user_cfg = vim.fn.stdpath("config")
          local wrapped_cfg = (require(${builtins.toJSON config.settings.info_plugin_name}).settings or {}).config_directory
          if wrapped_cfg ~= user_cfg then
            if vim.fn.filereadable(user_cfg .. "/init.lua") == 1 then
              dofile(user_cfg .. "/init.lua")
            elseif vim.fn.filereadable(user_cfg .. "/init.vim") == 1 then
              vim.cmd.source(user_cfg .. "/init.vim")
            end
          end
        '';
      };
    };
  };
}
