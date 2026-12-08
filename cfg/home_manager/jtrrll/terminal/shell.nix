{
  config,
  lib,
  options,
  pkgs,
  ...
}:
{
  config = lib.mkMerge [
    {
      programs = {
        bash.enable = lib.mkDefault true;
        fish.enable = lib.mkDefault true;
      };
    }
    (lib.mkIf config.programs.bash.enable {
      programs.bash = {
        historyControl = [
          "ignoredups"
          "ignorespace"
        ];
        historyFileSize = 1000000;
        historySize = 1000000;
        initExtra = ''
          # Set prompt
          git_branch() {
            branch=$(git branch --show-current 2>/dev/null)
            if [ -n "$branch" ]; then
              echo -n "$branch "
            fi
          }

          nix_shell_prompt() {
            if [ -n "$IN_NIX_SHELL" ]; then
              echo -n '* '
            fi
          }

          if [ -n "$SSH_CLIENT" ]; then
            # username@host dir branch $
            PS1='\[\033[34m\]\u@\h \[\033[35m\]\W \[\033[33m\]$(git_branch)\[\033[36m\]$(nix_shell_prompt)\[\033[32m\]$\[\033[0m\] \[\e[5 q\]'
          else
            # dir branch $
            PS1='\[\033[35m\]\W \[\033[33m\]$(git_branch)\[\033[36m\]$(nix_shell_prompt)\[\033[32m\]$\[\033[0m\] \[\e[5 q\]'
          fi

          # Improve command history
          shopt -s histappend         # append history instead of rewriting it
          HISTTIMEFORMAT='%F %T '     # store full date and time for each command
          shopt -s cmdhist            # one command per line
          PROMPT_COMMAND='history -a' # write history to file after each command

          # Use the up and down arrow keys for finding a command in history
          bind '"\e[A":history-search-backward'
          bind '"\e[B":history-search-forward'

          # Improve completion
          bind 'set completion-ignore-case on'
          bind 'set completion-query-items -1'
          bind 'set show-all-if-unmodified on'
          bind 'set skip-completed-text on'
        '';
      };
    })
    (lib.mkIf config.programs.fish.enable {
      programs.fish = {
        # Standalone Home Manager on Darwin does not add the profile's share to
        # fish's vendor completions path, so completions shipped by packages in
        # home.packages (e.g. `session`) never load. Prepend it here.
        interactiveShellInit = lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          if test -d ${config.home.profileDirectory}/share/fish/vendor_completions.d
            set --prepend fish_complete_path ${config.home.profileDirectory}/share/fish/vendor_completions.d
          end
        '';
        functions = {
          fish_greeting.body = "";
          fish_title.body = "status current-command";
          fish_prompt.body = ''
            set --local last_status $status

            if set --query SSH_CLIENT
              set_color blue
              echo -n (whoami)'@'(hostname)' '
            end

            set_color magenta
            if test (pwd) = "$HOME"
              echo -n '~ '
            else
              echo -n (basename (pwd))' '
            end

            set --local branch (git branch --show-current 2>/dev/null)
            if test -n $branch
              set_color yellow
              echo -n $branch' '
            end

            if test -n "$IN_NIX_SHELL"
              set_color cyan
              echo -n '* '
            end

            if test $last_status -eq 0
              set_color green
            else
              set_color red
            end
            echo -n '> '

            set_color normal
            echo -ne '\e[5 q'
          '';
        };
      };
    })
    (lib.mkIf (options ? stylix) { stylix.targets.fish.colors.enable = false; })
  ];
}
