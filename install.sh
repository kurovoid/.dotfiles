#!/usr/bin/env bash
set -e

DOTFILES_DIR="$HOME/.dotfiles"

echo "==> Kur0's dotfiles installer"
echo ""

# ──────────────────────────────────────────────
# 1. Homebrew
# ──────────────────────────────────────────────
if ! command -v brew &>/dev/null; then
  echo "==> Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
else
  echo "==> Homebrew already installed"
fi

# ──────────────────────────────────────────────
# 2. Brew packages
# ──────────────────────────────────────────────
echo "==> Trusting third-party taps..."
brew trust --formula hashicorp/tap/terraform 2>/dev/null || true
brew trust --cask productdevbook/tap/portkiller 2>/dev/null || true

echo "==> Installing brew packages..."
brew bundle --file="$DOTFILES_DIR/Brewfile"

# Let the docker CLI find the Homebrew compose/buildx plugins.
# Not stowed: docker and colima write to this file (contexts, auths).
if [ ! -f "$HOME/.docker/config.json" ]; then
  echo "==> Configuring docker CLI plugins..."
  mkdir -p "$HOME/.docker"
  cat > "$HOME/.docker/config.json" <<'EOF'
{
  "cliPluginsExtraDirs": [
    "/opt/homebrew/lib/docker/cli-plugins"
  ]
}
EOF
fi

# ──────────────────────────────────────────────
# 3. Oh My Zsh
# ──────────────────────────────────────────────
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  echo "==> Installing Oh My Zsh..."
  RUNZSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
  echo "==> Oh My Zsh already installed"
fi

# ──────────────────────────────────────────────
# 4. nvm
# ──────────────────────────────────────────────
if [ ! -d "$HOME/.nvm" ]; then
  echo "==> Installing nvm..."
  curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh | bash
else
  echo "==> nvm already installed"
fi

# ──────────────────────────────────────────────
# 5. gobrew
# ──────────────────────────────────────────────
if [ ! -d "$HOME/.gobrew" ]; then
  echo "==> Installing gobrew..."
  curl -fsSL https://raw.githubusercontent.com/kevincobain2000/gobrew/master/git.io.sh | bash
else
  echo "==> gobrew already installed"
fi

# ──────────────────────────────────────────────
# 6. Claude Code
# ──────────────────────────────────────────────
if ! command -v claude &>/dev/null; then
  echo "==> Installing Claude Code..."
  curl -fsSL https://claude.ai/install.sh | sh
else
  echo "==> Claude Code already installed"
fi

# ──────────────────────────────────────────────
# 7. Clean up auto-generated configs
# ──────────────────────────────────────────────
# Oh My Zsh, nvm, and Homebrew generate their own .zshrc/.zprofile.
# Our dotfiles already include the correct versions, so remove the
# generated ones before stowing.
echo "==> Cleaning up auto-generated configs..."
for f in .zshrc .zprofile; do
  if [ -f "$HOME/$f" ] && [ ! -L "$HOME/$f" ]; then
    mv "$HOME/$f" "$HOME/$f.bak"
    echo "  -> backed up ~/$f to ~/$f.bak"
  fi
done

# ──────────────────────────────────────────────
# 8. Stow packages
# ──────────────────────────────────────────────
echo "==> Stowing dotfiles..."

packages=(zsh git nvim ghostty btop gh claude markdownlint herdr lazygit)

# These apps keep runtime state next to their config file (herdr: socket,
# logs, sessions; lazygit: state.yml; claude: history, sessions, projects,
# plugins). A real directory stops stow from folding it into a symlink to
# the repo.
mkdir -p "$HOME/.config/herdr" "$HOME/Library/Application Support/lazygit" "$HOME/.claude/skills"

for pkg in "${packages[@]}"; do
  echo "  -> $pkg"
  stow -d "$DOTFILES_DIR/packages" -t "$HOME" "$pkg"
done

echo ""
echo "==> Done! Restart your terminal to apply changes."
