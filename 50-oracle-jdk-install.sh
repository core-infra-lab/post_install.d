#!/bin/bash

set -e

# a mettre dans .env INSTALL_ORACLE_JDK=1
INSTALL_ORACLE_JDK="${INSTALL_ORACLE_JDK:-1}"
ORACLE_JDK_VERSION="${ORACLE_JDK_VERSION:-25}"
ORACLE_JDK_DEB_URL="${ORACLE_JDK_DEB_URL:-https://download.oracle.com/java/${ORACLE_JDK_VERSION}/latest/jdk-${ORACLE_JDK_VERSION}_linux-x64_bin.deb}"
DEB_FILE="/tmp/jdk-${ORACLE_JDK_VERSION}_linux-x64_bin.deb"
APT_GET=(apt-get -o Acquire::Retries=3 -o Dpkg::Use-Pty=0)

if [ "$INSTALL_ORACLE_JDK" != "1" ]; then
    echo "Installation Oracle JDK ignoree. Definis INSTALL_ORACLE_JDK=1 pour l'activer."
    exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
    echo "Ce script doit etre execute en root."
    exit 1
fi

echo "Installation optionnelle Oracle JDK ${ORACLE_JDK_VERSION}..."

"${APT_GET[@]}" update
DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y install ca-certificates wget

wget -O "$DEB_FILE" "$ORACLE_JDK_DEB_URL"
DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y install "$DEB_FILE"
rm -f "$DEB_FILE"

java -version
javac -version

echo "Oracle JDK installe. Choisis la version active avec:"
echo "  update-alternatives --config java"
echo "  update-alternatives --config javac"
