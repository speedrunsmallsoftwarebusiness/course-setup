#!/bin/bash

set -u

echo ""
echo "Speedrun a Small Software Business"
echo "Agentic Coding Environment Setup"
echo "================================="
echo ""

function step() {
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

function run_step() {
  local description="$1"
  shift

  echo ""
  echo "▶ $description"

  local output
  local exit_code

  output=$("$@" 2>&1)
  exit_code=$?

  if [[ $exit_code -eq 0 ]]; then
    if [[ -n "$output" ]]; then
      echo "$output"
    fi
    success "$description"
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
  echo ""
  echo "Raw command output:"
  echo "-------------------"

  if [[ -n "$output" ]]; then
    echo "$output"
  else
    echo "The command failed but did not print an error message."
  fi

  echo "-------------------"

  print_ai_help
  exit "$exit_code"
}

function run_interactive_step() {
  local description="$1"
  shift

  echo ""
  echo "▶ $description"
  echo ""

  "$@"
  local exit_code=$?

  if [[ $exit_code -eq 0 ]]; then
    success "$description"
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
  echo ""
  echo "The command above failed."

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

  echo "$line" >> "$file"
}

step "Checking macOS"

if [[ "$(uname)" != "Darwin" ]]; then
  fail_script "This setup script only works on macOS."
fi

success "macOS detected"

step "Checking Homebrew"

if command -v brew >/dev/null 2>&1; then
  success "Homebrew is already installed"
else
  echo "Installing Homebrew..."
  echo ""
  echo "Homebrew may ask macOS to install Command Line Tools."
  echo "If you see a popup, click Install and wait for it to finish."
  echo ""
  echo "Homebrew may also ask for your Mac login password."
  echo "When typing your password, nothing will appear on screen. That is normal."
  echo "Type your password and press Enter."
  echo ""

  run_interactive_step \
    "Installing Homebrew" \
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
    ensure_line_in_file 'eval "$(/opt/homebrew/bin/brew shellenv)"' "$HOME/.zprofile"
  elif [[ -x "/usr/local/bin/brew" ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
    ensure_line_in_file 'eval "$(/usr/local/bin/brew shellenv)"' "$HOME/.zprofile"
  else
    fail_script "Homebrew finished installing, but the brew command was not found."
  fi

  success "Homebrew installed"
fi

run_step "Updating Homebrew" brew update

step "Installing Git"

if command -v git >/dev/null 2>&1; then
  success "Git is already installed: $(git --version)"
else
  run_step "Installing Git" brew install git
  success "Git installed: $(git --version)"
fi

step "Installing Codex CLI"

if command -v codex >/dev/null 2>&1; then
  success "Codex CLI is already installed: $(codex --version)"
else
  run_step "Installing Codex CLI" brew install codex
  success "Codex CLI installed: $(codex --version)"
fi

step "Installing Postgres.app"

if [[ -d "/Applications/Postgres.app" ]]; then
  success "Postgres.app is already installed"
else
  run_step "Installing Postgres.app" brew install --cask postgres-app
  success "Postgres.app installed"
fi

step "Installing DBeaver Community"

if [[ -d "/Applications/DBeaver.app" ]]; then
  success "DBeaver Community is already installed"
else
  run_step "Installing DBeaver Community" brew install --cask dbeaver-community
  success "DBeaver Community installed"
fi

step "Installing Go"

if command -v go >/dev/null 2>&1; then
  success "Go is already installed: $(go version)"
else
  run_step "Installing Go" brew install go
  success "Go installed: $(go version)"
fi

step "Installing nvm"

if brew list nvm >/dev/null 2>&1; then
  success "nvm is already installed"
else
  run_step "Installing nvm" brew install nvm
  success "nvm installed"
fi

step "Setting up nvm shell configuration"

NVM_DIR="$HOME/.nvm"
ZSHRC_FILE="$HOME/.zshrc"

run_step "Creating nvm directory" mkdir -p "$NVM_DIR"

ensure_line_in_file 'export NVM_DIR="$HOME/.nvm"' "$ZSHRC_FILE"
ensure_line_in_file '[ -s "$(brew --prefix nvm)/nvm.sh" ] && \. "$(brew --prefix nvm)/nvm.sh"' "$ZSHRC_FILE"
ensure_line_in_file '[ -s "$(brew --prefix nvm)/etc/bash_completion.d/nvm" ] && \. "$(brew --prefix nvm)/etc/bash_completion.d/nvm"' "$ZSHRC_FILE"

success "nvm shell configuration written to $ZSHRC_FILE"

step "Loading nvm for this setup script"

export NVM_DIR="$HOME/.nvm"
NVM_SCRIPT="$(brew --prefix nvm)/nvm.sh"

if [[ -s "$NVM_SCRIPT" ]]; then
  . "$NVM_SCRIPT"
else
  fail_script "nvm was installed, but nvm.sh was not found at $NVM_SCRIPT."
fi

success "nvm loaded for this setup script: $(nvm --version)"

step "Installing Node.js LTS"

run_step "Installing Node.js LTS with nvm" nvm install --lts
run_step "Using Node.js LTS with nvm" nvm use --lts
run_step "Setting Node.js LTS as default" nvm alias default 'lts/*'

success "Node.js installed: $(node --version)"
success "npm installed: $(npm --version)"

step "Installing TypeScript"

if command -v tsc >/dev/null 2>&1; then
  success "TypeScript is already installed: $(tsc --version)"
else
  run_step "Installing TypeScript globally with npm" npm install -g typescript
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
echo "Close and reopen Terminal before using Node, npm, nvm, or TypeScript in future lessons."
echo ""
