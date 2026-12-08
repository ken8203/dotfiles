# dotfiles

Managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Install

```bash
# Clone anywhere; install.sh resolves its own location and stows into $HOME.
git clone https://github.com/ken8203/dotfiles.git
cd dotfiles && ./install.sh
```

## Usage

```bash
# Run from the repo directory (wherever you cloned it).

# Link all packages
./install.sh

# Link single package
stow --target="$HOME" zsh

# Unlink package
stow --target="$HOME" -D zsh

# Re-link package
stow --target="$HOME" --restow zsh
```

## Platforms

`install.sh` branches on `uname -s`:

| | macOS | Linux |
|---|---|---|
| Packages | `Brewfile` via `scripts/packages-macos.sh` | `scripts/packages-linux.sh` (apt + vendor repos + upstream releases) |
| Stow packages | all | all but `ghostty` |

Linux is assumed to be a headless dev box, so the GUI package, the fonts and
`cloudflared` are skipped. `Brewfile` stays macOS-only — the Linux list lives in
`scripts/packages-linux.sh` because it has no single source: apt covers the
basics, `gh`/`eza`/`gcloud` ship vendor apt repos, and the rest only publish
upstream installers or GitHub releases. Only the apt step is fatal there, since
`stow` comes from it; past that each tool is reported at the end and installed
by hand.

The zsh config mostly doesn't ask which OS it is on — it asks whether the
directory or the binary is there, so a path is only added when it exists and an
alias only when its target does. `$OSTYPE` is left for the one thing that really
is OS-dependent, `$PNPM_HOME`. Debian's renamed `batcat`/`fdfind` are fixed at
the source instead: `packages-linux.sh` symlinks the canonical names into
`~/.local/bin`, so scripts and tools see them too, not just interactive shells.

## Structure

```
dotfiles/
├── zsh/
│   ├── .zshrc
│   ├── .aliases
│   └── .paths
├── git/.gitconfig, .gitignore
├── tmux/.tmux.conf
├── ghostty/.config/ghostty/config
├── starship/.config/starship.toml
├── bat/.config/bat/config
├── revdiff/.config/revdiff/config
├── agents/{.claude/CLAUDE.md, .codex/AGENTS.md, .agents/}
├── rex/.config/rex/init.lua
├── outpost-top/app.ts
├── vim/.vimrc, .vim/
└── scripts/packages-{macos,linux}.sh, skills-restore.sh, cairn-install.sh, outpost-top-install.sh
```

## Skills

Global agent skills are installed by [skills.sh](https://www.skills.sh/) into
`~/.agents/skills/`, which it symlinks into each agent's own directory
(`~/.claude/skills/` and friends). The manifest it keeps there,
`~/.agents/.skill-lock.json`, is stowed from the `agents` package so it travels
with this repo.

The CLI's `experimental_install` only restores a project-level `skills-lock.json`,
so `scripts/skills-restore.sh` replays the global lock through `skills add -g`
instead. `install.sh` runs it; run it directly after editing the lock by hand:

```bash
./scripts/skills-restore.sh
```

`simplify-review`, `rethink`, and `outpost-delegate` are not managed by the CLI and are committed
as plain files under `agents/.agents/skills/`. The CLI only links its own installs into the agent
directories, so the script symlinks anything in `~/.agents/skills/` that the lock
does not know about into `~/.claude/skills/`, leaving real directories alone.

Hindsight is not in here at all — its own installer owns `~/.hindsight`, the agent
hooks, and its skill in both `~/.agents/skills/` and `~/.claude/skills/`. Stowing a
copy of that skill only collides with it. Install it per machine with:

```bash
npx @vectorize-io/hindsight-coding-agents install claude-code --server self-hosted --api-url https://hindsight.dcard.io
npx @vectorize-io/hindsight-coding-agents install codex --server self-hosted --api-url https://hindsight.dcard.io
```

### pstack

The development workflow is [pstack](https://github.com/cursor/plugins/tree/main/pstack),
a Claude Code plugin rather than a skills.sh skill, so it lives outside the lock.
`install.sh` adds the `cursor/plugins` marketplace and installs `pstack@cursor-plugins`;
both steps are no-ops when already done. Start rigorous work with `/pstack:poteto-mode`.
Third-party marketplaces do not auto-update, so pull new versions with:

```bash
claude plugin update pstack@cursor-plugins
```

`/pstack:setup-pstack` picks the model per role and writes
`~/.claude/rules/pstack-models.md`, which is stowed from `agents/.claude/rules/` so every
machine, outpost included, spawns pstack's subagents on the same models. Rerunning it
writes through the link, so commit the diff it leaves.

`~/.claude/rules/pstack-outpost.md`, stowed the same way, maps poteto-mode's playbooks onto
`outpost-delegate` for the local coordinator; a worker on outpost ignores it.

pstack ships no Codex build, so Codex runs without it.

## Cairn

[cairn](https://github.com/ken8203/cairn) (private) tracks each agent session's chain of
PRs and steps across repos. `install.sh` installs it on macOS through
`scripts/cairn-install.sh`, which builds it into `~/.local/bin` and runs `cairn setup` to
install its Claude Code and Codex plugin; the Rex action that floats its panel
(<kbd>Ctrl</kbd>+<kbd>Cmd</kbd>+<kbd>P</kbd>) lives in `rex/.config/rex/init.lua`.

## Outpost load

`outpost-top/` is a [tui](https://tui-sdk.dev/) dashboard of every Outpost host's CPU, load,
memory and coding agents, refreshed every 5 seconds from `outpost list` and `outpost status`.
`install.sh` builds it on macOS into `~/.local/bin/outpost-top` through
`scripts/outpost-top-install.sh`; the Rex action that floats it is
<kbd>Ctrl</kbd>+<kbd>Cmd</kbd>+<kbd>L</kbd>. Press <kbd>r</kbd> to refresh and <kbd>q</kbd> or
<kbd>Esc</kbd> to close.

## Stack

- Terminal: [Ghostty](https://ghostty.org/), [Herdr](https://herdr.dev/), [Rex](https://www.superlogical.com/rex)
- Shell: zsh
- Editor: vim
- Prompt: [Starship](https://starship.rs/)
- Theme: [Nord](https://www.nordtheme.com/)
- Plugins: zsh-autosuggestions, zsh-syntax-highlighting
