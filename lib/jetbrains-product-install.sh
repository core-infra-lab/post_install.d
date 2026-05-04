#!/bin/bash

set -e

JETBRAINS_PRODUCT_NAME="${JETBRAINS_PRODUCT_NAME:?JETBRAINS_PRODUCT_NAME manquant}"
JETBRAINS_PRODUCT_CODE="${JETBRAINS_PRODUCT_CODE:?JETBRAINS_PRODUCT_CODE manquant}"
JETBRAINS_COMMAND="${JETBRAINS_COMMAND:?JETBRAINS_COMMAND manquant}"
JETBRAINS_DESKTOP_NAME="${JETBRAINS_DESKTOP_NAME:?JETBRAINS_DESKTOP_NAME manquant}"

USERNAME="${1:-radandri}"
DOWNLOAD_URL="${JETBRAINS_DOWNLOAD_URL:-https://data.services.jetbrains.com/products/download?platform=linux&code=${JETBRAINS_PRODUCT_CODE}}"
INSTALL_DIR="/opt/jetbrains/${JETBRAINS_COMMAND}"
TMP_DIR=""
APT_GET=(apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0)

cleanup() {
    if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
        rm -rf "$TMP_DIR"
    fi
}

find_launcher() {
    find "$INSTALL_DIR/bin" -maxdepth 1 -type f -perm /111 \
        \( -name "${JETBRAINS_COMMAND}.sh" -o -name "${JETBRAINS_COMMAND}" -o -name "*.sh" \) \
        | sort \
        | head -n 1
}

trap cleanup EXIT

if [ "$(id -u)" -ne 0 ]; then
    echo "Ce script doit etre execute en root."
    exit 1
fi

if ! id "$USERNAME" >/dev/null 2>&1; then
    echo "Utilisateur $USERNAME introuvable, installation ${JETBRAINS_PRODUCT_NAME} ignoree."
    exit 0
fi

USER_HOME="$(getent passwd "$USERNAME" | cut -d: -f6)"
if [ -z "$USER_HOME" ] || [ ! -d "$USER_HOME" ]; then
    echo "Home de $USERNAME introuvable, installation ${JETBRAINS_PRODUCT_NAME} ignoree."
    exit 0
fi

echo "Installation des dependances ${JETBRAINS_PRODUCT_NAME}..."
"${APT_GET[@]}" update
DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y install \
    ca-certificates curl fontconfig gzip libfuse2 libxi6 libxrender1 libxtst6 tar

TMP_DIR="$(mktemp -d)"
ARCHIVE="$TMP_DIR/${JETBRAINS_COMMAND}.tar.gz"

echo "Telechargement de ${JETBRAINS_PRODUCT_NAME}..."
curl -fL "$DOWNLOAD_URL" -o "$ARCHIVE"

echo "Installation de ${JETBRAINS_PRODUCT_NAME} dans $INSTALL_DIR..."
rm -rf "$INSTALL_DIR"
install -d -o "$USERNAME" -g "$USERNAME" "$INSTALL_DIR"
tar -xzf "$ARCHIVE" -C "$INSTALL_DIR" --strip-components=1
chown -R "$USERNAME:$USERNAME" "$INSTALL_DIR"

LAUNCHER="$(find_launcher)"
if [ -z "$LAUNCHER" ]; then
    echo "Lanceur ${JETBRAINS_PRODUCT_NAME} introuvable dans $INSTALL_DIR/bin."
    exit 1
fi

ln -sf "$LAUNCHER" "/usr/local/bin/${JETBRAINS_COMMAND}"

install -d -o "$USERNAME" -g "$USERNAME" "$USER_HOME/.local/share/applications"
cat > "$USER_HOME/.local/share/applications/${JETBRAINS_COMMAND}.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=${JETBRAINS_PRODUCT_NAME}
Comment=${JETBRAINS_DESKTOP_NAME}
Exec=${LAUNCHER}
Terminal=false
Categories=Development;IDE;
StartupNotify=true
EOF
chown "$USERNAME:$USERNAME" "$USER_HOME/.local/share/applications/${JETBRAINS_COMMAND}.desktop"

echo "${JETBRAINS_PRODUCT_NAME} installe. Lance-le avec: ${JETBRAINS_COMMAND}"
