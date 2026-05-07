#!/bin/bash

set -e

export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a
export APT_LISTCHANGES_FRONTEND=none

PHP_VERSION="${PHP_VERSION:-8.4}"
APT_GET=(apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0)

require_root() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "Ce script doit etre execute en root."
        exit 1
    fi
}

cleanup_old_php() {
    local old_php_packages=()
    local package

    echo "Verification des anciennes installations PHP..."

    while IFS= read -r package; do
        if [[ "$package" != php"$PHP_VERSION"* ]]; then
            old_php_packages+=("$package")
        fi
    done < <(dpkg-query -W -f='${binary:Package}\n' 'php[0-9]*' 2>/dev/null | sort -u)

    if [ ${#old_php_packages[@]} -gt 0 ]; then
        echo "Suppression des anciens paquets PHP: ${old_php_packages[*]}"
        DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y purge "${old_php_packages[@]}"
        DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y autoremove
    fi
}

install_php_repository() {
    "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y install \
        apt-transport-https ca-certificates curl gnupg2 lsb-release unzip

    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL \
        https://packages.sury.org/php/apt.gpg \
        -o /etc/apt/keyrings/sury-php.gpg
    chmod a+r /etc/apt/keyrings/sury-php.gpg

    echo "deb [signed-by=/etc/apt/keyrings/sury-php.gpg] https://packages.sury.org/php/ $(lsb_release -sc) main" \
        > /etc/apt/sources.list.d/sury-php.list
}

install_php() {
    local required_extensions=(ctype iconv pcre session tokenizer xml)
    local extension

    echo "Installation de PHP $PHP_VERSION..."

    "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y install \
        "php$PHP_VERSION" "php$PHP_VERSION-cli" "php$PHP_VERSION-common" \
        "php$PHP_VERSION-opcache" "php$PHP_VERSION-xml" \
        "php$PHP_VERSION-bcmath" "php$PHP_VERSION-bz2" "php$PHP_VERSION-curl" \
        "php$PHP_VERSION-gd" "php$PHP_VERSION-gmp" "php$PHP_VERSION-intl" \
        "php$PHP_VERSION-mbstring" "php$PHP_VERSION-mysql" "php$PHP_VERSION-pgsql" \
        "php$PHP_VERSION-readline" "php$PHP_VERSION-sqlite3" "php$PHP_VERSION-zip"

    php -v
    for extension in "${required_extensions[@]}"; do
        if ! php -m | grep -Eiq "^${extension}$"; then
            echo "Extension PHP manquante: $extension"
            exit 1
        fi
    done
}

require_root
cleanup_old_php
install_php_repository
install_php
