{
  lib,
  pkgs,
  ...
}:
let
  launcher = lib.getExe pkgs.bash;
  inDevShell = pkgs.writeShellScript "zellij-in-devshell" ''
    ref="''${DEVSHELL_FLAKE_REF:-.}"
    marker="''${XDG_RUNTIME_DIR:-''${TMPDIR:-/tmp}}/zellij-devshell-$$"
    rm -f "$marker"
    trap 'rm -f "$marker"' EXIT
    nix develop --no-pure-eval "$ref" -c ${launcher} -c '
      : > "$1"
      shift
      exec "$@"
    ' _ "$marker" "$@"
    status=$?
    if [ -e "$marker" ]; then
      exit "$status"
    fi
    printf 'failed to load devshell %s\n' "$ref" >&2
    exec "$@"
  '';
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
  imports = [ ../../modules/wrapper/zellij.nix ];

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
            pane name="editor" expanded=true command="${inDevShell}" {
              args "${launcher}" "-c" "exec $VISUAL"
            }
            pane name="agent:coding" command="${inDevShell}" {
              args "${launcher}" "-c" "exec $AGENT_HARNESS"
            }
          }
          pane {
            pane name="agent:assistant" size="60%" command="${inDevShell}" {
              args "${launcher}" "-c" "exec $AGENT_HARNESS"
            }
            pane name="git" size="40%" command="${inDevShell}" {
              args "lazygit"
            }
          }
        }
      '';
      plan = ''
        tab name="plan" {
          pane name="agent:planning" command="${launcher}" {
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
            pane name="agent:reviewer" size="60%" command="${inDevShell}" {
              args "${launcher}" "-c" "exec $AGENT_HARNESS"
            }
            pane name="repl" size="40%" command="${inDevShell}" {
              args "${launcher}" "-c" "exec $SHELL"
            }
          }
        }
      '';
    };
  };
}
