#!/bin/bash

set -e

USERNAME="${1:-radandri}"
APT_GET=(apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0)

if ! id "$USERNAME" >/dev/null 2>&1; then
    echo "Utilisateur $USERNAME introuvable, installation NVM ignoree."
    exit 0
fi

echo "Installation de NVM pour $USERNAME..."

USER_HOME="$(getent passwd "$USERNAME" | cut -d: -f6)"
if [ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ]; then
    echo "Home de $USERNAME introuvable, installation NVM ignoree."
    exit 0
fi

get_user_shell() {
    getent passwd "$USERNAME" | cut -d: -f7
}

get_shell_profile() {
    case "$(basename "$(get_user_shell)")" in
        zsh)
            echo "$USER_HOME/.zshrc"
            ;;
        *)
            echo "$USER_HOME/.bashrc"
            ;;
    esac
}

cleanup_old_node_install() {
    local legacy_packages=()
    local package

    echo "Verification des anciennes installations Node.js/npm/NVM..."

    for package in nodejs npm; do
        if dpkg -s "$package" >/dev/null 2>&1; then
            legacy_packages+=("$package")
        fi
    done

    if [ ${#legacy_packages[@]} -gt 0 ]; then
        echo "Suppression des anciens paquets: ${legacy_packages[*]}"
        DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y purge "${legacy_packages[@]}"
        DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y autoremove
    fi

    for package in node npm npx corepack; do
        if [ -e "/usr/local/bin/$package" ] || [ -L "/usr/local/bin/$package" ]; then
            echo "Suppression de /usr/local/bin/$package"
            rm -f "/usr/local/bin/$package"
        fi
    done

    if [ -d "$USER_HOME/.nvm" ]; then
        echo "Suppression de l'ancien dossier NVM: $USER_HOME/.nvm"
        rm -rf "$USER_HOME/.nvm"
    fi

    cleanup_nvm_profile_entries
}

cleanup_nvm_profile_entries() {
    local profile

    for profile in "$USER_HOME/.bashrc" "$USER_HOME/.profile" "$USER_HOME/.bash_profile" "$USER_HOME/.zshrc"; do
        if [ -f "$profile" ]; then
            sed -i '\#export NVM_DIR="\$HOME/.nvm"#d; \#\[ -s "\$NVM_DIR/nvm.sh" \]#d; \#\[ -s "\$NVM_DIR/bash_completion" \]#d' "$profile"
        fi
    done
}

add_nvm_profile_entries() {
    local profile

    profile="$(get_shell_profile)"
    touch "$profile"

    cat >> "$profile" <<'EOF'
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
EOF

    if [ "$(basename "$(get_user_shell)")" != "zsh" ]; then
        cat >> "$profile" <<'EOF'
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
EOF
    fi

    chown "$USERNAME:$USERNAME" "$profile"
}

cleanup_old_node_install

if ! command -v curl >/dev/null 2>&1; then
    echo "curl indisponible, installation NVM ignoree."
    exit 0
fi

if ! runuser -l "$USERNAME" -c 'set -e; NVM_VERSION=$(curl -fsSL https://api.github.com/repos/nvm-sh/nvm/releases/latest | sed -n "s/.*\"tag_name\": *\"\([^\"]*\)\".*/\1/p" | head -n1); test -n "$NVM_VERSION"; echo "NVM version: $NVM_VERSION"; curl -fsSL --connect-timeout 5 --max-time 20 -o /tmp/install_nvm.sh "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh"; bash /tmp/install_nvm.sh; rm -f /tmp/install_nvm.sh'; then
    echo "Installation NVM ignoree: acces GitHub ou installation indisponible pendant l'installation."
    exit 0
fi

cleanup_nvm_profile_entries
add_nvm_profile_entries
