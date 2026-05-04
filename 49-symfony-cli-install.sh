#!/bin/bash

set -e

USERNAME="${1:-radandri}"

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "Ce script doit etre execute en root."
        exit 1
    fi
}

get_user_home() {
    getent passwd "$USERNAME" | cut -d: -f6
}

get_user_shell() {
    getent passwd "$USERNAME" | cut -d: -f7
}

get_shell_profile() {
    local user_home="$1"

    case "$(basename "$(get_user_shell)")" in
        zsh)
            echo "$user_home/.zshrc"
            ;;
        *)
            echo "$user_home/.bashrc"
            ;;
    esac
}

cleanup_old_symfony_cli() {
    local user_home
    local profile

    echo "Verification des anciennes installations Symfony CLI..."

    if dpkg -s symfony-cli >/dev/null 2>&1; then
        DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0 -y purge symfony-cli
        DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0 -y autoremove
    fi

    rm -f /usr/local/bin/symfony

    user_home="$(get_user_home)"
    if [ -n "$user_home" ] && [ -d "$user_home" ]; then
        if [ -d "$user_home/.symfony5" ]; then
            echo "Suppression de l'ancien dossier Symfony CLI: $user_home/.symfony5"
            rm -rf "$user_home/.symfony5"
        fi

        for profile in "$user_home/.bashrc" "$user_home/.profile" "$user_home/.bash_profile" "$user_home/.zshrc"; do
            if [ -f "$profile" ]; then
                sed -i '\#\.symfony5/bin#d' "$profile"
            fi
        done
    fi
}

install_symfony_cli() {
    local user_home
    local profile

    echo "Installation de Symfony CLI pour $USERNAME..."

    if ! id "$USERNAME" >/dev/null 2>&1; then
        echo "Utilisateur $USERNAME introuvable, installation Symfony CLI ignoree."
        return
    fi

    user_home="$(get_user_home)"
    if [ -z "$user_home" ] || [ ! -d "$user_home" ]; then
        echo "Home de $USERNAME introuvable, installation Symfony CLI ignoree."
        return
    fi

    if ! command -v curl >/dev/null 2>&1; then
        echo "curl est requis avant Symfony CLI."
        exit 1
    fi

    runuser -l "$USERNAME" -c 'curl -sS https://get.symfony.com/cli/installer | bash'

    profile="$(get_shell_profile "$user_home")"
    touch "$profile"
    if ! grep -q '\.symfony5/bin' "$profile" 2>/dev/null; then
        echo 'export PATH="$HOME/.symfony5/bin:$PATH"' >> "$profile"
    fi
    chown "$USERNAME:$USERNAME" "$profile"
}

require_root
cleanup_old_symfony_cli
install_symfony_cli
