#!/bin/bash
echo
echo
echo "###########################"
echo "####### Linux Setup #######"
echo "###########################"
echo
echo

echo
echo "🔑 Configuring git credential helpers"
echo

# Use the GitHub CLI as the credential helper for github.com so auth stays
# in sync with `gh` and works the same way across machines (incl. Codespaces).
# The empty value first clears any inherited helpers for this host.
git config -f "$HOME/.gitconfig-local" credential.https://github.com.helper ""
git config -f "$HOME/.gitconfig-local" --add credential.https://github.com.helper "!gh auth git-credential"

echo
echo "✅ Git credential helpers configured"
echo

failures=()

echo
echo "🍺 Install homebrew"
echo

which brew > /dev/null
if [ "$?" != "0" ]
then
  echo
  echo "⬇️ Installing Homebrew"
  echo
  
  # don't fully clone homebrew on codespaces
  export HOMEBREW_INSTALL_FROM_API=true
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
  (echo; echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"') >> $HOME/.bashrc
  (echo; echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"') >> $HOME/.zshrc
  mkdir -p $HOME/.config/fish/conf.d
  touch $HOME/.config/fish/conf.d/homebrew.fish
  (echo; echo 'eval (/home/linuxbrew/.linuxbrew/bin/brew shellenv)') >> $HOME/.config/fish/conf.d/homebrew.fish
else
  echo "✅ Homebrew already installed"
fi

echo
echo "🍻 Running brew bundle"
echo

brew trust --formula datadog-labs/pack/pup || failures+=("brew trust")
brew bundle --file=$HOME/Brewfile.codespaces || failures+=("brew bundle")

# Homebrew only ships Azure CLI as a macOS cask, so use Microsoft's Debian installer.
if ! command -v az > /dev/null 2>&1; then
  echo
  echo "⬇️ Installing Azure CLI"
  echo
  curl -fsSL https://aka.ms/InstallAzureCLIDeb | sudo bash || failures+=("azure-cli")
fi

bash "$HOME/.dotfiles/script/setup-cfs" || failures+=("setup-cfs")

echo 
echo "✅ Homebrew bundle complete"
echo

echo
echo "✅ Linux setup complete"
echo

echo
echo "🔗 Registering Copilot CLI MCP servers"
echo

mkdir -p "$HOME/.copilot"
"$HOME/.dotfiles/script/register-mcp-servers"
echo

echo
echo "🔗 Linking Copilot CLI custom instructions"
echo

ln -sfv "$HOME/.dotfiles/.copilot/copilot-instructions.md" "$HOME/.copilot/copilot-instructions.md"

echo
echo "✅ Copilot CLI custom instructions linked"
echo

echo
echo "🔗 Linking Copilot CLI skills"
echo

mkdir -p "$HOME/.copilot/skills"
skills_dir="$HOME/.dotfiles/.copilot/skills"
if [ -d "$skills_dir" ]; then
  shopt -s nullglob
  for skill in "$skills_dir"/*/; do
    ln -sfn "${skill%/}" "$HOME/.copilot/skills/$(basename "${skill%/}")"
  done
  shopt -u nullglob
fi

echo
echo "✅ Copilot CLI skills linked"
echo

if [ "${#failures[@]}" -gt 0 ]; then
  echo "❌ Linux setup finished with failures: ${failures[*]}" >&2
  exit 1
fi
