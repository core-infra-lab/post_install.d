# sudo ./rename-user-host.sh olduser newuser newhostname
#!/usr/bin/env bash
set -euo pipefail

OLD_USER="$1"
NEW_USER="$2"
NEW_HOSTNAME="$3"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0 olduser newuser newhostname"
  exit 1
fi

if [[ "$OLD_USER" == "$NEW_USER" ]]; then
  echo "Old and new username are the same."
  exit 1
fi

if id "$NEW_USER" &>/dev/null; then
  echo "User '$NEW_USER' already exists."
  exit 1
fi

if ! id "$OLD_USER" &>/dev/null; then
  echo "User '$OLD_USER' does not exist."
  exit 1
fi

echo "Stopping sessions for $OLD_USER..."
loginctl terminate-user "$OLD_USER" 2>/dev/null || true
pkill -u "$OLD_USER" 2>/dev/null || true
sleep 2

echo "Renaming user..."
usermod -l "$NEW_USER" "$OLD_USER"

echo "Renaming home directory..."
usermod -d "/home/$NEW_USER" -m "$NEW_USER"

if getent group "$OLD_USER" >/dev/null; then
  echo "Renaming primary group..."
  groupmod -n "$NEW_USER" "$OLD_USER"
fi

echo "Fixing ownership..."
chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER"

echo "Changing hostname..."
hostnamectl set-hostname "$NEW_HOSTNAME"

echo "Updating /etc/hosts..."
cp /etc/hosts /etc/hosts.bak

if grep -q "127.0.1.1" /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1	$NEW_HOSTNAME/" /etc/hosts
else
  echo -e "127.0.1.1\t$NEW_HOSTNAME" >> /etc/hosts
fi

echo "Done."
echo "Old user: $OLD_USER"
echo "New user: $NEW_USER"
echo "New hostname: $NEW_HOSTNAME"
echo
echo "Reboot now:"
echo "  reboot"
