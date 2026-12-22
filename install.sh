#!/bin/zsh

set -e

DOTFILES="${1:-$HOME/Projects/system/dotfiles}"

# Check if zsh is the default shell
[ "${SHELL##/*/}" != "zsh" ] && echo "You might need to change your default shell to zsh: chsh -s /bin/zsh"

# =============================================================================
# Pre-install checks
# =============================================================================

# Install Homebrew if not present
if ! command -v brew &>/dev/null; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # brew is not on PATH yet in this shell (Apple Silicon: /opt/homebrew)
  for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x "$_brew" ]] && eval "$("$_brew" shellenv)" && break
  done
else
  echo "✓ Homebrew already installed"
fi

# Install stow if not present
if ! command -v stow &>/dev/null; then
  echo "Installing stow..."
  brew install stow
else
  echo "✓ Stow already installed"
fi

# =============================================================================
# Clone dotfiles
# =============================================================================
if [[ ! -d "$DOTFILES" ]]; then
  echo "Cloning dotfiles to $DOTFILES..."
  mkdir -p "$DOTFILES"
  # HTTPS: a fresh machine has no SSH key yet
  git clone https://github.com/kanariezwart/dotfiles.git "$DOTFILES"
else
  echo "✓ Dotfiles already cloned at $DOTFILES"
fi

cd "$DOTFILES"

# =============================================================================
# Install packages, symlinks and one-time setup: make install
# =============================================================================
# -k: keep going when one step fails (e.g. mas apps need a signed-in App Store
# account), so stow and setup still run; rerun the failed step afterwards
make -k install || echo "⚠ Some steps failed – see the errors above, fix the cause and rerun make install"

echo "Done!"
