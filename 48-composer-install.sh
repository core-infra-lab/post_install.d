#!/bin/bash

set -e

export COMPOSER_ALLOW_SUPERUSER=1
export COMPOSER_NO_INTERACTION=1

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "Ce script doit etre execute en root."
        exit 1
    fi
}

cleanup_old_composer() {
    local composer_packages=()
    local package

    echo "Verification des anciennes installations Composer..."

    for package in composer; do
        if dpkg -s "$package" >/dev/null 2>&1; then
            composer_packages+=("$package")
        fi
    done

    if [ ${#composer_packages[@]} -gt 0 ]; then
        echo "Suppression des anciens paquets Composer: ${composer_packages[*]}"
        DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0 -y purge "${composer_packages[@]}"
        DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0 -y autoremove
    fi

    rm -f /usr/local/bin/composer /tmp/composer-setup.php composer-setup.php
}

install_composer() {
    local setup_file="/tmp/composer-setup.php"
    local expected_signature
    local actual_signature

    echo "Installation de Composer..."

    if ! command -v php >/dev/null 2>&1; then
        echo "PHP est requis avant Composer. Lance d'abord 47-php-install.sh."
        exit 1
    fi

    expected_signature="$(curl -fsSL https://composer.github.io/installer.sig)"
    curl -fsSL \
        https://getcomposer.org/installer \
        -o "$setup_file"
    actual_signature="$(php -r "echo hash_file('sha384', '$setup_file');")"

    if [ "$expected_signature" != "$actual_signature" ]; then
        rm -f "$setup_file"
        echo "Signature invalide pour l'installeur Composer."
        exit 1
    fi

    php "$setup_file" --no-interaction --install-dir=/usr/local/bin --filename=composer
    rm -f "$setup_file"
    composer --no-interaction --version
}

require_root
cleanup_old_composer
install_composer
