# dotfiles

Personal dotfiles for macOS (and Debian/Ubuntu), managed with [GNU Stow](https://www.gnu.org/software/stow/).

## Structure

```
dotfiles/
├── git/            # .gitconfig, .gitconfig.local, .gitignore_global
├── shell/          # .shell_env
├── zsh/            # .zprofile, .zshrc, .zsh/aliases.zsh, .zsh/functions.zsh, .p10k.zsh
├── iterm2/         # iTerm2 configuration
├── install/
│   ├── Brewfile          # base packages and apps
│   ├── Brewfile.dev      # development tools
│   ├── cargo.txt         # Rust tools as prebuilt binaries (make tools)
│   ├── pipx.txt          # Python tools via pipx (make tools)
│   ├── apt.txt           # Linux (Debian/Ubuntu) packages
│   └── macos.sh          # macOS system defaults
├── docs/           # ssh-gpg.md: SSH and GPG on a new machine
├── install.sh      # bootstrap script for new machines
├── test/           # Docker test environment (vanilla Ubuntu)
└── Makefile
```

## Fresh install (macOS)

### Before you start

- **Sign in to the App Store.** Some apps (Bitwarden) are installed from the
  Mac App Store via `mas`, which can't sign in for you.
- Expect it to take a while: Homebrew, the Xcode Command Line Tools and all
  apps are downloaded. On an Intel Mac, Homebrew no longer ships prebuilt
  packages, so some formulae are compiled from source (see
  [Intel Mac: Homebrew without bottles](#intel-mac-homebrew-without-bottles)).

### Run the bootstrap

```zsh
curl -fsSL https://raw.githubusercontent.com/kanariezwart/dotfiles/main/install.sh | zsh
```

Or with a custom dotfiles path:

```zsh
curl -fsSL https://raw.githubusercontent.com/kanariezwart/dotfiles/main/install.sh | zsh -s ~/path/to/dotfiles
```

This will:
1. Install Homebrew and Stow if they are missing
2. Clone this repo to `~/Projects/system/dotfiles` (or the custom path) over HTTPS
3. Install all packages and apps from `install/Brewfile`. If single entries
   fail (e.g. not signed in to the App Store), it warns and continues;
   rerun `make brew` afterwards. Then `make tools`: rustup, deno, node (fnm)
   and the tools in `install/cargo.txt` and `install/pipx.txt` (bat, delta,
   vivid, yt-dlp, …) as prebuilt binaries, which Homebrew would build from
   source on a Mac it no longer supports
4. Symlink the dotfiles into `~` via Stow
5. Run the one-time setup (`make setup`, safe to rerun): Screenshots folder,
   SSH folder with a `~/.ssh/config.local` template included from
   `~/.ssh/config`, timezone (Europe/Amsterdam, automatic), region and
   languages, macOS defaults, and iTerm2 loading its settings from `iterm2/`
   in this repo. Changing the timezone asks for your password

### After the bootstrap

1. **Restart iTerm2** (quit with ⌘Q) so it loads the imported profile and the
   MesloLGS NF font, then open a new window: you should see the
   Powerlevel10k prompt.
2. **Create `~/.gitconfig.local`** with your email and signing key (see
   [Machine-local files](#machine-local-files)). Commits are GPG-signed by
   default, so this is needed before your first commit.
3. **Set up SSH:** add your key to `~/.ssh` and GitHub, put your hosts in
   `~/.ssh/config.local`, then switch the repo to SSH if you like:
   `git -C ~/Projects/system/dotfiles remote set-url origin git@github.com:kanariezwart/dotfiles.git`

   Step by step for both, including moving your GPG key from an old machine:
   [docs/ssh-gpg.md](docs/ssh-gpg.md).
4. **Development machine?** Third-party taps must be trusted first
   (Homebrew 7), then install the dev tools:
   ```zsh
   brew trust oven-sh/bun
   make dev
   ```
5. **Intel Mac?** Pin the formulae whose upgrade would rebuild half the tree:
   `make brew-pin`.
6. **Check the result:** `make brew-check` should only list things you
   installed deliberately outside the Brewfiles.

Some macOS defaults only take effect after logging out and in again.

## Fresh install (Debian/Ubuntu)

`install.sh` and `make install` are macOS-only (Homebrew, `defaults`). On
Debian/Ubuntu:

```zsh
sudo apt-get update && sudo apt-get install -y git make stow zsh
git clone https://github.com/kanariezwart/dotfiles.git ~/Projects/system/dotfiles
cd ~/Projects/system/dotfiles
make stow                 # symlink the dotfiles (move conflicting files like ~/.zshrc aside first)
make linux                # tools from install/apt.txt (dig, curl, fzf)
make setup                # SSH folder + ~/.ssh/config.local, timezone, en_US.UTF-8 locale
chsh -s "$(command -v zsh)"
```

Then log out and in again, and set up your SSH and GPG keys
([docs/ssh-gpg.md](docs/ssh-gpg.md)). The timezone and locale are set in the Makefile
(`TIMEZONE`, `LOCALE`); override them per run, e.g.
`make setup TIMEZONE=Europe/London`.

The first zsh start clones zcomet and the plugins (~20s). `make docker-test`
runs the same `make stow` + `make linux` + `make setup` steps in a clean
Ubuntu container and checks the result.

## Manual install (macOS)

```zsh
git clone git@github.com:kanariezwart/dotfiles.git ~/Projects/system/dotfiles
cd ~/Projects/system/dotfiles
make install
```

## Keeping up to date

| Command | What it does |
|---|---|
| `update` | macOS software updates, Homebrew (formulae and casks), the `make tools` installs and zsh plugins |
| `update_brew` | Homebrew only: shows `brew outdated`, then upgrades on 2 cores at the lowest priority, keeping the Mac awake |
| `update_tools` | Update rust, the cargo and pipx tools, deno and node (latest LTS) only |
| `make update` | Pull the latest dotfiles and restow |
| `make brew-check` | Show drift between installed Homebrew packages and the Brewfiles |
| `update_zcomet` | Update zsh plugins only |

## Commands

`make help` lists them all. The update commands are in
[Keeping up to date](#keeping-up-to-date).

**Install**

| Command | Description |
|---|---|
| `make install` | Full install: brew packages, tools, symlinks and one-time setup |
| `make brew` | Install base packages from Brewfile |
| `make dev` | Install development tools from `Brewfile.dev` |
| `make tools` | Install rustup, deno, node (fnm) and the tools in `install/cargo.txt` and `install/pipx.txt` as prebuilt binaries |
| `make brew-pin` | Pin formulae whose source upgrade cascades into rebuilds (Mac without bottles) |
| `make linux` | Install Linux packages from `install/apt.txt` (Debian/Ubuntu) |

**Symlinks**

| Command | Description |
|---|---|
| `make stow` | Create symlinks only |
| `make unstow` | Remove all symlinks |
| `make test` | Simulate stow without modifying filesystem |

**One-time setup**

`make setup` runs all of these for this OS (safe to rerun); each also runs on its own.

| Command | Description |
|---|---|
| `make ssh` | Create SSH directory and a config.local template, included from ~/.ssh/config; load keys into the agent on first use (`AddKeysToAgent`) |
| `make timezone` | Set the system timezone (`TIMEZONE`); automatic timezone on macOS |
| `make locale` | Generate and set `LOCALE` on Linux; region and languages on macOS |
| `make screenshots` | Save screenshots to `~/Documents/Screenshots` (macOS) |
| `make defaults` | Apply macOS system defaults |
| `make iterm` | Let iTerm2 load and save its settings in `iterm2/` of this repo (macOS) |

**Testing and startup speed**

| Command | Description |
|---|---|
| `make docker-test` | Smoke test zsh startup in a vanilla Linux container |
| `make docker-shell` | Open zsh with these dotfiles in a vanilla Linux container |
| `make docker-bench` | Time zsh startup and profile it in a vanilla Linux container |
| `make bench` | Measure zsh startup and input latency ([zsh-bench](https://github.com/romkatv/zsh-bench), fetched on first use) |
| `make profile` | Show where zsh startup time goes (zprof) |

## Intel Mac: Homebrew without bottles

Homebrew no longer builds bottles for macOS on Intel, so every upgrade is
compiled from source. Two things keep that manageable:

- **Tools outside Homebrew.** Formulae that need rust (and llvm) to build
  come from the projects' own prebuilt binaries via `make tools`: bat, delta,
  vivid, asciinema and oxvg through cargo-binstall (`install/cargo.txt`),
  yt-dlp and gallery-dl through pipx (`install/pipx.txt`), plus deno, node
  (fnm, latest LTS) and rustup itself. `.shell_env` puts their directories
  before `/usr/local/bin`. Node is fnm's default version on PATH, not
  `fnm env`, which would add ~13ms to every shell; `fnm use` doesn't work.
- **Pins.** `make brew-pin` pins `BREW_PINS` in the Makefile: formulae whose
  upgrade needs rust (librsvg), pulls in a new icu4c (boost) or can't be
  built on Intel at all (openjdk 27+ needs arm64, and plantuml wants the
  latest openjdk; handbrake 1.12+ compiles Metal shaders, which needs the
  full Xcode). Versioned formulae such as `openssl@4`, `python@3.14` and
  `icu4c@78` stay unpinned: a pin only holds back their patch releases, which
  rebuild just that formula, while it blocks the upgrade of everything that
  depends on them. Formulae that need a newer pinned dependency are refused
  by `brew upgrade`; that's expected. Check what an update would build with
  `brew upgrade --dry-run --greedy`, and unpin with `brew unpin <formula>`
  when you do want the rebuild.

To check that nothing installed would bring rust back:
`brew uses --installed --include-build --recursive rust` should list only
pinned formulae and what depends on them.

## Stow packages

Each directory is a Stow package that mirrors the home directory structure:

| Package | Symlinks to |
|---|---|
| `zsh/` | `~/.zprofile`, `~/.zshrc`, `~/.zsh/`, `~/.p10k.zsh` |
| `git/` | `~/.gitconfig`, `~/.gitignore_global` |
| `shell/` | `~/.shell_env` |

## Machine-local files

Settings that differ per machine or contain secrets live in `*.local` files.
They are not committed (`.gitignore`), and each is loaded only if it exists:

| File | Loaded by | For |
|---|---|---|
| `~/.gitconfig.local` | `~/.gitconfig` | email, signing key, GitHub user |
| `~/.shell_env.local` | `~/.shell_env` | secrets (API tokens) and machine-specific environment variables |
| `~/.zshrc.local` | `~/.zshrc` | machine-specific aliases, functions and plugins |
| `~/.ssh/config.local` | `~/.ssh/config` (`make ssh` adds the `Include`) | SSH host definitions |

`~/.gitconfig.local` template:

```ini
[user]
  email = your@email.com
  signingkey = YOUR_GPG_KEY

[github]
  user = your-username
```

## Environment variable

The `DOTFILES` variable points to the repo location and is set in `~/.shell_env`:

```zsh
export DOTFILES="$HOME/Projects/system/dotfiles"
```

Override by passing a path to `install.sh` or by editing `.shell_env` after installation.

## Adding a new dotfile

1. Create a new package directory (e.g. `nano/`)
2. Mirror the home directory structure inside it (e.g. `nano/.nanorc`)
3. Add the package name to `PACKAGES` in the Makefile and `install.sh`
4. Run `make stow`

## Testing in a vanilla Linux container

Requires Docker. The repo is mounted read-only and copied into a fresh
`ubuntu:24.04` container on every run, so uncommitted changes are picked up
without rebuilding. Gitignored files (`*.local` secrets) are not copied.

```zsh
make docker-test   # stow + `make linux` + start a login shell; fails on any
                   # startup output or a broken function
make docker-shell  # same setup, but drops you into an interactive zsh
```

Each run starts from scratch, so it takes ~30s before the prompt appears
(installing packages, cloning zcomet and its plugins); progress is printed
along the way.

In `make docker-shell`, try for example:

```zsh
calc 22/7            # functions
escape €
ip example.com
digga example.com
alias                # aliases
git <Tab>            # completion (fzf-tab)
echo $DOTFILES       # environment from .zprofile / .shell_env
exit                 # leave; the container is removed
```

## Plugins

Zsh plugins are managed by [zcomet](https://github.com/agkozak/zcomet).
To update all plugins:

```zsh
update_zcomet
```

## Requirements

- macOS (Apple Silicon or Intel) with [Homebrew](https://brew.sh), or
  Debian/Ubuntu with `apt`
- Zsh 5.x
- [GNU Stow](https://www.gnu.org/software/stow/) and `make`
  (installed by the bootstrap / the apt step above)
