{
  lib,
  pkgs,
  ...
}:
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
{
  imports = [ ./module.nix ];

  config = {
    drv.meta.sourceProvenance = lib.mkDefault [ lib.sourceTypes.fromSource ];

    settings = {
      pane_frame_style = lib.mkDefault "full";
      show_release_notes = lib.mkDefault false;
      show_startup_tips = lib.mkDefault false;
      stacked_pane_list = lib.mkDefault false;
      ui.pane_frames.rounded_corners = lib.mkDefault true;
    };

    layouts = lib.mapAttrs (_: v: lib.mkDefault (withDefaultTabTemplate v)) {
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
  };
}
