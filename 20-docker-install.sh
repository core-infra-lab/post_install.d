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

docker_install() {
    local legacy_packages=()
    local package

    for package in docker.io docker-compose docker-doc podman-docker docker-buildx containerd runc; do
        if dpkg -s "$package" >/dev/null 2>&1; then
            legacy_packages+=("$package")
        fi
    done

    if [ ${#legacy_packages[@]} -gt 0 ]; then
        DEBIAN_FRONTEND=noninteractive "${APT_GET[@]}" -y remove "${legacy_packages[@]}"
    fi

    DEBIAN_FRONTEND=noninteractive run_step 180 "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive run_step 240 "${APT_GET[@]}" -y install ca-certificates curl

    install -m 0755 -d /etc/apt/keyrings
    run_step 60 curl -fsSL --connect-timeout 10 --max-time 45 \
        https://download.docker.com/linux/debian/gpg \
        -o /etc/apt/keyrings/docker.asc
    chmod a+r /etc/apt/keyrings/docker.asc

    cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

    DEBIAN_FRONTEND=noninteractive run_step 180 "${APT_GET[@]}" update
    DEBIAN_FRONTEND=noninteractive run_step 420 "${APT_GET[@]}" -y install \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

    groupadd -f docker
    if id "$USERNAME" >/dev/null 2>&1; then
        usermod -aG docker "$USERNAME"
    fi
}

echo "Installation de Docker..."

set +e
docker_install
rc=$?
set -e

if [ "$rc" -ne 0 ]; then
    echo "Installation Docker ignoree (exit $rc)."
    exit 0
fi
