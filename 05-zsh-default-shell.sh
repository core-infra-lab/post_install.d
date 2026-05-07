#!/bin/bash

set -e

USERNAME="${1:-radandri}"
APT_GET=(apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0)

run_step() {
    local seconds="$1"
    shift

    if command -v timeout >/dev/null 2>&1; then
        timeout --foreground "${seconds}s" "$@"
    else
        "$@"
    fi
}

if ! id "$USERNAME" >/dev/null 2>&1; then
    echo "Utilisateur $USERNAME introuvable, shell zsh ignore."
    exit 0
fi

if ! command -v zsh >/dev/null 2>&1; then
    echo "Installation de zsh..."
    DEBIAN_FRONTEND=noninteractive run_step 180 "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive run_step 240 "${APT_GET[@]}" -y install zsh
fi

ZSH_PATH="$(command -v zsh)"
CURRENT_SHELL="$(getent passwd "$USERNAME" | cut -d: -f7)"
USER_HOME="$(getent passwd "$USERNAME" | cut -d: -f6)"

if [ "$CURRENT_SHELL" != "$ZSH_PATH" ]; then
    echo "Configuration de zsh comme shell par defaut pour $USERNAME..."
    chsh -s "$ZSH_PATH" "$USERNAME"
fi

if [ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ]; then
    echo "Home de $USERNAME introuvable, installation Oh My Zsh ignoree."
    exit 0
fi

if ! command -v curl >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
    echo "Installation des dependances Oh My Zsh..."
    DEBIAN_FRONTEND=noninteractive run_step 180 "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive run_step 240 "${APT_GET[@]}" -y install curl git
fi

if [ -d "$USER_HOME/.oh-my-zsh" ]; then
    echo "Suppression de l'ancienne installation Oh My Zsh: $USER_HOME/.oh-my-zsh"
    rm -rf "$USER_HOME/.oh-my-zsh"
fi

if [ -f "$USER_HOME/.zshrc" ]; then
    cp "$USER_HOME/.zshrc" "$USER_HOME/.zshrc.pre-oh-my-zsh"
    chown "$USERNAME:$USERNAME" "$USER_HOME/.zshrc.pre-oh-my-zsh"
fi

echo "Installation de Oh My Zsh pour $USERNAME..."
runuser -l "$USERNAME" -c 'RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL --connect-timeout 10 --max-time 45 https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"'

touch "$USER_HOME/.zshrc"
if ! grep -q '^export ZSH=' "$USER_HOME/.zshrc"; then
    sed -i '1iexport ZSH="$HOME/.oh-my-zsh"' "$USER_HOME/.zshrc"
fi
if grep -q '^ZSH_THEME=' "$USER_HOME/.zshrc"; then
    sed -i 's#^ZSH_THEME=.*#ZSH_THEME="powerlevel10k/powerlevel10k"#' "$USER_HOME/.zshrc"
else
    sed -i '2iZSH_THEME="powerlevel10k/powerlevel10k"' "$USER_HOME/.zshrc"
fi
if ! grep -q 'oh-my-zsh.sh' "$USER_HOME/.zshrc"; then
    echo 'source "$ZSH/oh-my-zsh.sh"' >> "$USER_HOME/.zshrc"
fi

echo "Installation du theme et des plugins Oh My Zsh pour $USERNAME..."
OMZ_CUSTOM_DIR="$USER_HOME/.oh-my-zsh/custom"
install -d -o "$USERNAME" -g "$USERNAME" "$OMZ_CUSTOM_DIR/plugins" "$OMZ_CUSTOM_DIR/themes"

if [ ! -d "$OMZ_CUSTOM_DIR/themes/powerlevel10k" ]; then
    runuser -l "$USERNAME" -c 'git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"'
fi

if [ ! -d "$OMZ_CUSTOM_DIR/plugins/zsh-syntax-highlighting" ]; then
    runuser -l "$USERNAME" -c 'git clone https://github.com/zsh-users/zsh-syntax-highlighting.git "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting"'
fi

if [ ! -d "$OMZ_CUSTOM_DIR/plugins/zsh-autosuggestions" ]; then
    runuser -l "$USERNAME" -c 'git clone https://github.com/zsh-users/zsh-autosuggestions "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"'
fi

if grep -qE '^plugins=\(' "$USER_HOME/.zshrc"; then
    grep -qE '^plugins=\([^)]*git' "$USER_HOME/.zshrc" || sed -i '/^plugins=(/ s/)$/ git)/' "$USER_HOME/.zshrc"
    grep -qE '^plugins=\([^)]*zsh-syntax-highlighting' "$USER_HOME/.zshrc" || sed -i '/^plugins=(/ s/)$/ zsh-syntax-highlighting)/' "$USER_HOME/.zshrc"
    grep -qE '^plugins=\([^)]*zsh-autosuggestions' "$USER_HOME/.zshrc" || sed -i '/^plugins=(/ s/)$/ zsh-autosuggestions)/' "$USER_HOME/.zshrc"
else
    echo 'plugins=(git zsh-syntax-highlighting zsh-autosuggestions)' >> "$USER_HOME/.zshrc"
fi

chown "$USERNAME:$USERNAME" "$USER_HOME/.zshrc"
