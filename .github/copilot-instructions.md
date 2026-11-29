# GitHub Copilot instructions

Read [AGENTS.md](../AGENTS.md) first; it describes the repository, conventions, validation commands, and safety rules for all AI agents. This file adds only what is specific to Copilot in VS Code.

## Environment

- The user's login shell is **fish**, run in the **foot** terminal. The VS Code integrated terminal, and the terminal Copilot uses to run commands, is **bash** (`TERM_PROGRAM=vscode`; `$SHELL` still says fish, but the running shell is bash).
- When running commands yourself, use bash syntax: `$(hostname)`, not fish's `(hostname)`; `&&` works in both, but `; and` / `; or` are fish-only.
- When giving the user commands to run in their own terminal, make them fish-compatible, or note the difference. Avoid bash-only syntax such as heredocs, `[[ ]]`, `VAR=$(...)` assignments, `for x in ...; do ...; done`, and `export VAR=x` in snippets (fish uses `set -x VAR x`).
- Fish abbreviations (`nxr`, `nxu`, `nxg`, `gp`, `gc`, ...) and aliases (`ls` for eza) exist only in interactive fish. Use the full commands in the VS Code terminal.
- Terminal output wraps at about 80 columns, which splits long lines and store paths. Filter with `tail`, `grep`, or `--json` plus `jq` when reading results.

## VS Code

- VS Code and its extensions (including `github.copilot` and `github.copilot-chat`) are installed declaratively in `modules/home/vscode.nix`. Do not suggest installing extensions through the UI; add them to that file.
- User settings are the dotfile `dotfiles/.config/Code/User/settings.json`, symlinked to `~/.config/Code/User/settings.json`. Edits made in the VS Code settings UI land in the repo. Theme colors in that file are merged in by matugen (`dotfiles/.config/matugen/merge-vscode-colors.sh`), so avoid hand-editing the color customizations.
- `.vscode/` is gitignored; do not put shared settings there.
- The `code` fish abbreviation filters harmless Wayland warnings; it does not apply in the VS Code terminal.

## Working in this repo with Copilot tools

- New files must be `git add`ed (`git add -N <file>` is enough) before Nix can see them.
- Prefer building over switching: `nix build --dry-run .#nixosConfigurations.whit2020.config.system.build.toplevel` or `nixos-rebuild build --flake .#whit2020`. Do not run `sudo`, `nixos-rebuild switch`, or garbage collection without the user asking.
- Use the file edit tools rather than shell redirection to change files, and read a file before editing it; the user also edits files directly and a formatter may change them between turns.
- Do not create markdown files to document changes unless asked.
- Keep replies short and impersonal; link files with workspace-relative paths.
