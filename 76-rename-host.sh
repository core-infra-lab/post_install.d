#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat << EOF
USAGE: sudo $0 <new_hostname>

DESCRIPTION:
  Change the system hostname and keep /etc/hosts in sync.

PARAMETERS:
  new_hostname   - New system hostname

EXAMPLE:
  sudo $0 inception

REQUIREMENTS:
  - Must run as root (use sudo)
  - Hostname must contain only letters, numbers, dots, or hyphens

AFTER EXECUTION:
  Reboot your system: sudo reboot

EOF
}

if [[ $# -ne 1 ]]; then
  echo "ERROR: Invalid number of arguments (got $#, expected 1)"
  echo ""
  usage
  exit 1
fi

NEW_HOSTNAME="$1"

if [[ $EUID -ne 0 ]]; then
  echo "ERROR: Run as root"
  echo ""
  usage
  exit 1
fi

if [[ ! "$NEW_HOSTNAME" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$ ]]; then
  echo "ERROR: Invalid hostname '$NEW_HOSTNAME'."
  echo "Usage: sudo $0 <new_hostname>"
  exit 1
fi

echo "Changing hostname..."
hostnamectl set-hostname "$NEW_HOSTNAME"

echo "Updating /etc/hosts..."
cp /etc/hosts /etc/hosts.bak

if grep -q "^127\.0\.1\.1" /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1	$NEW_HOSTNAME/" /etc/hosts
else
  echo -e "127.0.1.1\t$NEW_HOSTNAME" >> /etc/hosts
fi

echo "Done."
echo "New hostname: $NEW_HOSTNAME"
echo
echo "Reboot now:"
echo "  reboot"
