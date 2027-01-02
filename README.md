# ~/.dotfiles

<!-- markdownlint-disable MD013 -->
![CI Status](https://img.shields.io/github/actions/workflow/status/jtrrll/dotfiles/ci.yaml?branch=main&label=ci&logo=github)
![License](https://img.shields.io/github/license/jtrrll/dotfiles?label=license&logo=googledocs&logoColor=white)
<!-- markdownlint-enable MD013 -->

My dotfiles collection for configuring frequently used programs.
Managed via [Nix](https://nixos.org/) and [Home Manager](https://github.com/nix-community/home-manager)

![Demo](./demo.gif)

## Usage

1. [Install Nix](https://zero-to-nix.com/start/install)
2. Activate a configuration interactively by running the following:

    ```sh
    nix run github:jtrrll/dotfiles home
    ```

## Outputs

### `apps`

<details>
<summary>Show 5</summary>

- `default` - Activates a home or NixOS configuration

- `github-tf` - Manages GitHub repository with OpenTofu

- `update-demo` - Updates the demo gif

- `update-packages` - Runs each package's own updateScript

- `write-files` - Write all configured files to their paths

</details>

### `checks`

<details>
<summary>Show 66</summary>

- `files:.github/CODEOWNERS`

- `files:.github/CODE_OF_CONDUCT.md`

- `files:.github/CONTRIBUTING.md`

- `files:.github/ISSUE_TEMPLATE/bug_report.yaml`

- `files:.github/ISSUE_TEMPLATE/config.yaml`

- `files:.github/ISSUE_TEMPLATE/documentation_issue.yaml`

- `files:.github/ISSUE_TEMPLATE/feature_request.yaml`

- `files:.github/PULL_REQUEST_TEMPLATE.md`

- `files:.github/actions/nix-binary-cache/restore/action.yml`

- `files:.github/actions/nix-binary-cache/save/action.yml`

- `files:.github/dependabot.yaml`

- `files:.github/workflows/ci.yaml`

- `files:.github/workflows/update-packages.yaml`

- `files:LICENSE`

- `files:README.md`

- `homeConfigurations:jtrrll/build`

- `nixosConfigurations:athena/build`

- `packages:activate/build`

- `packages:activate/metadata`

- `packages:agent-harness/build`

- `packages:agent-harness/metadata`

- `packages:antigravity-cli/metadata`

- `packages:antigravity-cli/tests/wrapper`

- `packages:bonsai/build`

- `packages:bonsai/metadata`

- `packages:claude-code/metadata`

- `packages:claude-code/tests/wrapper`

- `packages:edit/build`

- `packages:edit/metadata`

- `packages:editor/build`

- `packages:editor/metadata`

- `packages:editor/tests/version`

- `packages:git-clone-with-worktrees/build`

- `packages:git-clone-with-worktrees/metadata`

- `packages:git-ezswitch/build`

- `packages:git-ezswitch/metadata`

- `packages:git-open/build`

- `packages:git-open/metadata`

- `packages:git-trim/build`

- `packages:git-trim/metadata`

- `packages:herdr/build`

- `packages:herdr/metadata`

- `packages:herdr/tests/chat`

- `packages:herdr/tests/wrapper`

- `packages:keep-awake/build`

- `packages:keep-awake/metadata`

- `packages:matrix/build`

- `packages:matrix/metadata`

- `packages:multiplexer/build`

- `packages:multiplexer/metadata`

- `packages:multiplexer/tests/layout-dir`

- `packages:service-status/build`

- `packages:service-status/metadata`

- `packages:service-status/tests/journal-endpoint`

- `packages:service-status/tests/ports-endpoint`

- `packages:service-status/tests/status-endpoint`

- `packages:service-status/tests/version`

- `packages:session/build`

- `packages:session/metadata`

- `packages:shader-pack/build`

- `packages:shader-pack/metadata`

- `packages:splash/build`

- `packages:splash/metadata`

- `packages:terminal/build`

- `packages:terminal/metadata`

- `treefmt`

</details>

### `devShells`

<details>
<summary>Show 1</summary>

- `default`

</details>

### `formatter`

### `homeConfigurations`

<details>
<summary>Show 1</summary>

- `jtrrll` - Jackson Terrill's home configuration

</details>

### `homeManagerUsers`

<details>
<summary>Show 1</summary>

- `jtrrll` - Jackson Terrill's home configuration

</details>

### `modules`

<details>
<summary>Show 2</summary>

- `homeManager`
  - `bonsai`
    - `programs.bonsai.enable` - Whether to enable a bonsai tree screensaver. (default: `false`)
  - `code-storage`
    - `services.codeStorage.directory` - Directory in which bare git repositories are stored. (default: `"${config.home.homeDirectory}/code"`)
    - `services.codeStorage.enable` - Whether to enable self-maintaining directories for source code and worktrees. (default: `false`)
    - `services.codeStorage.frequency` - The interval at which code storage maintenance runs. (default: `"daily"`)
  - `default`
    - `programs.bonsai.enable` - Whether to enable a bonsai tree screensaver. (default: `false`)
    - `programs.edit.enable` - Whether to enable edit. (default: `false`)
    - `programs.edit.package` - The edit package to use (default: `<derivation edit>`)
    - `programs.matrix.enable` - Whether to enable a matrix rain screensaver. (default: `false`)
    - `programs.sessions.codeDirectory` - Directory containing the bare git repositories that sessions check (default: `"${config.home.homeDirectory}/code"`)
    - `programs.sessions.directory` - Directory under which sessions and their worktrees live. (default: `"${config.home.homeDirectory}/sessions"`)
    - `programs.sessions.enable` - Whether to enable development sessions bundling git worktrees and a zellij session. (default: `false`)
    - `programs.sessions.package` - The `session` CLI package to install. (default: `pkgs.session`)
    - `services.codeStorage.directory` - Directory in which bare git repositories are stored. (default: `"${config.home.homeDirectory}/code"`)
    - `services.codeStorage.enable` - Whether to enable self-maintaining directories for source code and worktrees. (default: `false`)
    - `services.codeStorage.frequency` - The interval at which code storage maintenance runs. (default: `"daily"`)
    - `services.serviceStatus.enable` - Whether to enable HTTP server that reports managed background service status. (default: `false`)
    - `services.serviceStatus.port` - Port to listen on. (default: `5679`)
    - `stylix.targets.herdr-desktop.chromeColors` - Herdr theme colors for the app around the terminals (`canvas`, `chrome`, `surface`, `accent`, ...), (default: `{ }`)
    - `stylix.targets.herdr-desktop.enable` - Whether to enable theming for Herdr Desktop. (default: `config.stylix.autoEnable`)
    - `stylix.targets.herdr-desktop.terminalColors` - Colors for the terminals themselves, so they can match another terminal emulator. The (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors._module.args` - Additional arguments passed to each module in addition to ones (default: `{ }`)
    - `stylix.targets.herdr-desktop.terminalColors._module.check` - Whether to check whether all option definitions have matching declarations. (default: `true`)
    - `stylix.targets.herdr-desktop.terminalColors._module.freeformType` - If set, merge all definitions that don't have an associated option (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors._module.specialArgs` - Externally provided module arguments that can't be modified from
    - `stylix.targets.herdr-desktop.terminalColors.ansi` - The 16 ANSI colors. (default: `[ ]`)
    - `stylix.targets.herdr-desktop.terminalColors.background`
    - `stylix.targets.herdr-desktop.terminalColors.cursor` - Cursor color. Defaults to the foreground. (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors.foreground`
    - `stylix.targets.herdr-desktop.terminalColors.selection` - Selection background. Defaults to the Stylix palette's. (default: `null`)
  - `edit`
    - `programs.edit.enable` - Whether to enable edit. (default: `false`)
    - `programs.edit.package` - The edit package to use (default: `<derivation edit>`)
  - `matrix`
    - `programs.matrix.enable` - Whether to enable a matrix rain screensaver. (default: `false`)
  - `service-status`
    - `services.serviceStatus.enable` - Whether to enable HTTP server that reports managed background service status. (default: `false`)
    - `services.serviceStatus.port` - Port to listen on. (default: `5679`)
  - `sessions`
    - `programs.sessions.codeDirectory` - Directory containing the bare git repositories that sessions check (default: `"${config.home.homeDirectory}/code"`)
    - `programs.sessions.directory` - Directory under which sessions and their worktrees live. (default: `"${config.home.homeDirectory}/sessions"`)
    - `programs.sessions.enable` - Whether to enable development sessions bundling git worktrees and a zellij session. (default: `false`)
    - `programs.sessions.package` - The `session` CLI package to install. (default: `pkgs.session`)
  - `stylix-herdr-desktop`
    - `stylix.targets.herdr-desktop.chromeColors` - Herdr theme colors for the app around the terminals (`canvas`, `chrome`, `surface`, `accent`, ...), (default: `{ }`)
    - `stylix.targets.herdr-desktop.enable` - Whether to enable theming for Herdr Desktop. (default: `config.stylix.autoEnable`)
    - `stylix.targets.herdr-desktop.terminalColors` - Colors for the terminals themselves, so they can match another terminal emulator. The (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors._module.args` - Additional arguments passed to each module in addition to ones (default: `{ }`)
    - `stylix.targets.herdr-desktop.terminalColors._module.check` - Whether to check whether all option definitions have matching declarations. (default: `true`)
    - `stylix.targets.herdr-desktop.terminalColors._module.freeformType` - If set, merge all definitions that don't have an associated option (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors._module.specialArgs` - Externally provided module arguments that can't be modified from
    - `stylix.targets.herdr-desktop.terminalColors.ansi` - The 16 ANSI colors. (default: `[ ]`)
    - `stylix.targets.herdr-desktop.terminalColors.background`
    - `stylix.targets.herdr-desktop.terminalColors.cursor` - Cursor color. Defaults to the foreground. (default: `null`)
    - `stylix.targets.herdr-desktop.terminalColors.foreground`
    - `stylix.targets.herdr-desktop.terminalColors.selection` - Selection background. Defaults to the Stylix palette's. (default: `null`)

- `wrapper`
  - `antigravity-cli`
    - `settings` - Antigravity CLI settings merged beneath `~/.gemini/antigravity-cli/settings.json` and passed via `--settings`. (default: `{ }`)
  - `herdr-desktop`
    - `herdrCorePackage` - Herdr Core (`hc`) package bundled in runtime PATH. (default: `pkgs.herdr-core`)
  - `zellij`
    - `extraConfig` - Extra KDL lines appended to `config.kdl`. (default: `""`)
    - `layouts` - Zellij KDL layouts written to `layouts/<name>.kdl`. (default: `{ }`)
    - `settings` - Zellij settings serialized to KDL v1 in `config.kdl`. (default: `{ }`)
    - `themes` - Zellij KDL themes written to `themes/<name>.kdl`. (default: `{ }`)

</details>

### `nixosConfigurations`

<details>
<summary>Show 1</summary>

- `athena` - jtrrll's personal laptop

</details>

### `overlays`

<details>
<summary>Show 1</summary>

- `default`

</details>

### `packages`

<details>
<summary>Show 20</summary>

- `activate` - Activates a home or NixOS configuration

- `agent-harness` - AI coding agent built for the terminal

- `antigravity-cli` - Google's Go-based terminal user interface (TUI) agent client

- `bonsai` - A botanical terminal screensaver

- `claude-code` - Agentic coding tool that lives in your terminal, understands your codebase, and helps you code faster

- `edit` - Launches a text editor

- `editor` - Neovim distribution built with nix-wrapper-modules

- `git-clone-with-worktrees` - Clones a bare git repo and creates worktrees for each given suffix

- `git-ezswitch` - Interactively switches git branches

- `git-open` - Opens the upstream git repository in a browser

- `git-trim` - Deletes all working git branches and updates main branch

- `herdr` - Desktop app for persistent terminals and coding agents

- `keep-awake` - Prevents system sleep while a command runs

- `matrix` - A cyberpunk terminal screensaver

- `multiplexer` - Terminal workspace with batteries included

- `service-status` - Serves managed background service status over HTTP

- `session` - Manage development sessions as git worktrees and a zellij session

- `shader-pack` - A collection of RetroArch slang shaders for various platforms

- `splash` - Prints a splash screen

- `terminal` - Fast, native, feature-rich terminal emulator pushing modern features

</details>
