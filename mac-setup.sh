#!/bin/bash

set -u

echo ""
echo "Speedrun a Small Software Business"
echo "Agentic Coding Environment Setup"
echo "================================="
echo ""

function print_section() {
  echo ""
  echo "▶ $1"
}

function success() {
  echo "✅ $1"
}

function print_ai_help() {
  echo ""
  echo "Copy the error above and paste it into an AI chat."
  echo "Ask it to help fix this setup error"
  echo ""
}

function fail_script() {
  echo ""
  echo "❌ Setup failed"
  echo ""
  echo "Setup issue:"
  echo "$1"
  print_ai_help
  exit 1
}

function run_command_live() {
  local description="$1"
  shift

  echo ""
  echo "▶ $description"
  echo ""

  "$@"
  local exit_code=$?

  if [[ $exit_code -eq 0 ]]; then
    return 0
  fi

  echo ""
  echo "❌ Setup failed"
  echo ""
  echo "Step that failed:"
  echo "$description"
  echo ""
  echo "Command that failed:"
  printf '%q ' "$@"
  echo ""
  print_ai_help

  exit "$exit_code"
}

function ensure_line_in_file() {
  local line="$1"
  local file="$2"

  touch "$file"

  if grep -Fqx "$line" "$file"; then
    return 0
  fi

  # If the file exists and does not end with a newline, add one before appending.
  if [[ -s "$file" ]] && [[ -n "$(tail -c 1 "$file")" ]]; then
    echo "" >>"$file"
  fi

  printf '%s\n' "$line" >>"$file"
}

function activate_homebrew() {
  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
    ensure_line_in_file 'eval "$(/opt/homebrew/bin/brew shellenv)"' "$HOME/.zprofile"
  elif [[ -x "/usr/local/bin/brew" ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
    ensure_line_in_file 'eval "$(/usr/local/bin/brew shellenv)"' "$HOME/.zprofile"
  else
    fail_script "Homebrew was installed or found, but the brew command location could not be detected."
  fi
}

function version_or_unknown() {
  local version_command="$1"
  local output

  if output=$(eval "$version_command" 2>/dev/null); then
    echo "$output"
  else
    echo "version unknown"
  fi
}

function install_brew_formula() {
  local display_name="$1"
  local formula_name="$2"
  local version_command="${3:-}"

  print_section "Checking $display_name"

  if brew list "$formula_name" >/dev/null 2>&1; then
    if [[ -n "$version_command" ]]; then
      success "$display_name is already installed: $(version_or_unknown "$version_command")"
    else
      success "$display_name is already installed"
    fi
    return 0
  fi

  run_command_live "Installing $display_name" brew install "$formula_name"

  if [[ -n "$version_command" ]]; then
    success "$display_name installed: $(version_or_unknown "$version_command")"
  else
    success "$display_name installed"
  fi
}

function install_brew_cask() {
  local display_name="$1"
  local cask_name="$2"
  local app_path="$3"

  print_section "Checking $display_name"

  if [[ -d "$app_path" ]] || brew list --cask "$cask_name" >/dev/null 2>&1; then
    success "$display_name is already installed"
    return 0
  fi

  run_command_live "Installing $display_name" brew install --cask "$cask_name"
  success "$display_name installed"
}

print_section "Checking macOS"

if [[ "$(uname)" != "Darwin" ]]; then
  fail_script "This setup script only works on macOS."
fi

success "macOS detected"

print_section "Checking Homebrew"

if command -v brew >/dev/null 2>&1; then
  success "Homebrew is already installed"
else
  echo ""
  echo "Homebrew may ask macOS to install Command Line Tools."
  echo "If you see a popup, click Install and wait for it to finish."
  echo ""
  echo "Homebrew may also ask for your Mac login password."
  echo "When typing your password, nothing will appear on screen. That is normal."
  echo "Type your password and press Enter."

  run_command_live \
    "Installing Homebrew" \
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  activate_homebrew
  success "Homebrew installed"
fi

# If Homebrew exists but is not active in this shell, activate it.
if ! command -v brew >/dev/null 2>&1; then
  activate_homebrew
fi

run_command_live "Updating Homebrew" brew update
success "Homebrew updated"

install_brew_formula "Git" "git" "git --version"
install_brew_formula "Codex CLI" "codex" "codex --version"
install_brew_formula "tmux" "tmux" "tmux -V"
install_brew_formula "Overmind" "overmind" "overmind --version"
install_brew_cask "Postgres.app" "postgres-app" "/Applications/Postgres.app"
install_brew_cask "DBeaver Community" "dbeaver-community" "/Applications/DBeaver.app"
install_brew_formula "Go" "go" "go version"
install_brew_formula "nvm" "nvm"

print_section "Setting up nvm shell configuration"

NVM_DIR="$HOME/.nvm"
ZSHRC_FILE="$HOME/.zshrc"

if [[ -d "$NVM_DIR" ]]; then
  success "nvm directory already exists: $NVM_DIR"
else
  run_command_live "Creating nvm directory" mkdir -p "$NVM_DIR"
  success "nvm directory created: $NVM_DIR"
fi

ensure_line_in_file 'export NVM_DIR="$HOME/.nvm"' "$ZSHRC_FILE"
ensure_line_in_file '[ -s "$(brew --prefix nvm)/nvm.sh" ] && \. "$(brew --prefix nvm)/nvm.sh"' "$ZSHRC_FILE"
ensure_line_in_file '[ -s "$(brew --prefix nvm)/etc/bash_completion.d/nvm" ] && \. "$(brew --prefix nvm)/etc/bash_completion.d/nvm"' "$ZSHRC_FILE"

success "nvm shell configuration is ready in $ZSHRC_FILE"

print_section "Loading nvm for this setup script"

export NVM_DIR="$HOME/.nvm"
NVM_SCRIPT="$(brew --prefix nvm)/nvm.sh"

if [[ -s "$NVM_SCRIPT" ]]; then
  . "$NVM_SCRIPT"
else
  fail_script "nvm was installed, but nvm.sh was not found at $NVM_SCRIPT."
fi

success "nvm loaded for this setup script: $(nvm --version)"

print_section "Checking Node.js LTS"

if command -v node >/dev/null 2>&1; then
  success "Node.js is already installed: $(node --version)"
else
  run_command_live "Installing Node.js LTS with nvm" nvm install --lts
  success "Node.js installed: $(node --version)"
fi

run_command_live "Using Node.js LTS with nvm" nvm use --lts
success "Using Node.js: $(node --version)"

run_command_live "Setting Node.js LTS as the default" nvm alias default 'lts/*'
success "Default Node.js version set to LTS"

success "npm is available: $(npm --version)"

print_section "Checking TypeScript"

if command -v tsc >/dev/null 2>&1; then
  success "TypeScript is already installed: $(tsc --version)"
else
  run_command_live "Installing TypeScript globally with npm" npm install -g typescript
  success "TypeScript installed: $(tsc --version)"
fi

echo ""
echo "Setup complete."
echo ""
echo "Installed tools:"
echo "- Homebrew: $(brew --version | head -n 1)"
echo "- Git: $(git --version)"
echo "- Codex CLI: $(codex --version)"
echo "- Postgres.app: installed"
echo "- DBeaver Community: installed"
echo "- Go: $(go version)"
echo "- nvm: $(nvm --version)"
echo "- Node.js: $(node --version)"
echo "- npm: $(npm --version)"
echo "- TypeScript: $(tsc --version)"
echo ""
echo "Important:"
echo "Please close and reopen the Terminal app now before continuing."
echo ""
