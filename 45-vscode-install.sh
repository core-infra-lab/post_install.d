#!/bin/sh
set -eu

USERNAME="${1:-radandri}"

if [ "$(id -u)" -eq 0 ]; then
  SUDO=""
else
  SUDO="sudo"
fi

export DEBIAN_FRONTEND=noninteractive

VSCODE_EXTENSIONS="
davidanson.vscode-markdownlint
dokca.42-ft-count-line
donjayamanne.githistory
eamodio.gitlens
evilcat.norminette-42
github.copilot-chat
github.vscode-github-actions
keyhr.42-c-format
kube.42header
mariusvanwijk-joppekoers.codam-norminette-3
ms-azuretools.vscode-containers
ms-vscode.cmake-tools
ms-vscode.cpp-devtools
ms-vscode.cpptools
ms-vscode.cpptools-extension-pack
ms-vscode.cpptools-themes
ms-vscode.makefile-tools
"

install_vscode_extension() {
  extension="$1"

  if [ "$(id -u)" -eq 0 ] && id "$USERNAME" >/dev/null 2>&1; then
    su - "$USERNAME" -c "code --install-extension '$extension' --force"
  else
    code --install-extension "$extension" --force
  fi
}

if command -v code >/dev/null 2>&1; then
  echo "VS Code is already installed: $(code --version | head -n 1)"
else
  echo "Installing VS Code APT repository prerequisites..."
  $SUDO apt-get update
  $SUDO apt-get install -y --no-install-recommends \
    apt-transport-https \
    ca-certificates \
    gpg \
    wget

  echo "Installing Microsoft signing key..."
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc \
    | gpg --dearmor \
    | $SUDO install -D -o root -g root -m 644 /dev/stdin /usr/share/keyrings/microsoft.gpg

  echo "Adding VS Code APT repository..."
  $SUDO tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<'EOF'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64,arm64,armhf
Signed-By: /usr/share/keyrings/microsoft.gpg
EOF

  echo "Installing VS Code..."
  $SUDO apt-get update
  $SUDO apt-get install -y code
fi

echo "Installing VS Code extensions..."
for extension in $VSCODE_EXTENSIONS; do
  install_vscode_extension "$extension"
done

echo "VS Code installed successfully."
