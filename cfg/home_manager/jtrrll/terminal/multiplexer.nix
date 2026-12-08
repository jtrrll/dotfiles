{
  config,
  lib,
  pkgs,
  ...
}:
let
  ghostty = config.programs.ghostty;
  palette = {
    dark = "#030202";
    light = "#f7f5f0";
    grey = "#6e6c69";
    muted = "#a8a6a2";
    surface = ghostty.themes.${lib.head ghostty.settings.theme}.background;
    raised = "#3a3938";
    ansi = {
      red = 1;
      green = 2;
      magenta = 5;
      cyan = 6;
      brightRed = 9;
    };
  };
in
{
  config = lib.mkMerge [
    {
      programs.zellij.enable = lib.mkDefault true;
    }
    (lib.mkIf config.programs.zellij.enable {
      home.packages = [ pkgs.watch ];
      programs.zellij = {
        layouts =
          let
            launcher = lib.getExe pkgs.bash;
            inDevShell =
              command:
              "if nix develop --no-pure-eval -c true 2>/dev/null; then exec nix develop --no-pure-eval -c ${command}; else echo 'failed to load devshell' >&2; exec ${command}; fi";
            withDefaultTabTemplate = tabs: ''
              layout {
                default_tab_template {
                  pane size=1 borderless=true {
                    plugin location="zellij:tab-bar"
                  }
                  children
                  pane size=1 borderless=true {
                    plugin location="zellij:status-bar"
                  }
                }
              ${tabs}
              }
            '';
          in
          lib.mapAttrs (_: withDefaultTabTemplate) {
            edit = ''
              tab name="edit" split_direction="vertical" {
                pane size="60%" stacked=true {
                  pane name="text editor" expanded=true command="${launcher}" {
                    args "-c" "${inDevShell "$VISUAL"}"
                  }
                  pane name="coding agent" command="${launcher}" {
                    args "-c" "${inDevShell "$AGENT_HARNESS"}"
                  }
                }
                pane {
                  pane name="assistant agent" size="60%" command="${launcher}" {
                    args "-c" "${inDevShell "$AGENT_HARNESS"}"
                  }
                  pane name="git" size="40%" command="lazygit"
                }
              }
            '';
            plan = ''
              tab name="plan" {
                pane name="planning agent" command="${launcher}" {
                  args "-c" "exec $AGENT_HARNESS"
                }
              }
            '';
            review = ''
              tab name="review" split_direction="vertical" {
                pane size="60%" stacked=true {
                  pane name="diff" expanded=true command="${launcher}" {
                    args "-c" "exec git diff \"$(git merge-base origin/HEAD HEAD)\""
                  }
                  pane name="pull requests" command="gh" {
                    args "dash"
                  }
                }
                pane size="40%" {
                  pane name="reviewer agent" size="60%" command="${launcher}" {
                    args "-c" "${inDevShell "$AGENT_HARNESS"}"
                  }
                  pane name="repl" size="40%" command="${launcher}" {
                    args "-c" "${inDevShell "$SHELL"}"
                  }
                }
              }
            '';
          };
        settings = {
          pane_frame_style = "full";
          show_release_notes = false;
          show_startup_tips = false;
          stacked_pane_list = false;
          theme = "jtrrll";
          ui.pane_frames.rounded_corners = true;
        };
        themes.jtrrll = {
          themes.jtrrll =
            let
              component = base: background: {
                inherit base background;
                emphasis_0 = base;
                emphasis_1 = base;
                emphasis_2 = base;
                emphasis_3 = palette.grey;
              };
              colouredText = base: background: {
                inherit base background;
                emphasis_0 = palette.ansi.brightRed;
                emphasis_1 = palette.ansi.cyan;
                emphasis_2 = palette.ansi.green;
                emphasis_3 = palette.ansi.magenta;
              };
            in
            with palette;
            {
              text_unselected = colouredText muted surface // {
                emphasis_3 = light;
              };
              text_selected = colouredText light raised;
              ribbon_unselected = component muted surface;
              ribbon_hover = component light raised;
              ribbon_selected = component dark light;
              table_title = colouredText light surface;
              table_cell_unselected = colouredText light surface;
              table_cell_selected = colouredText light raised;
              list_unselected = colouredText light surface;
              list_selected = colouredText light raised;
              frame_selected = component light surface;
              frame_unselected = component grey surface;
              frame_highlight = component light surface;
              exit_code_success = component light surface;
              exit_code_error = component ansi.red surface;
            };
        };
      };
    })
  ];
}
