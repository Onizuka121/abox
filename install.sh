#!/usr/bin/env bash
# Install abox for the current user. Uses sudo only for the system steps.
set -euo pipefail
((EUID)) || { echo "Run it as a normal user, without sudo." >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)

command -v bwrap >/dev/null || { sudo apt-get update; sudo apt-get install -y bubblewrap; }

works() { bwrap --unshare-user --unshare-pid --ro-bind / / --proc /proc --dev /dev true 2>/dev/null; }
if ! works; then
  # Ubuntu 23.10+ restricts user namespaces: allow them for bwrap only.
  if [[ $(sysctl -n kernel.apparmor_restrict_unprivileged_userns 2>/dev/null || echo 0) != 1 ]]; then
    echo "bwrap does not start and AppArmor is not the cause. Error:" >&2
    bwrap --unshare-user --unshare-pid --ro-bind / / --proc /proc --dev /dev true || exit 1
  fi
  if grep -lsE '^[^#]*/usr/bin/bwrap' /etc/apparmor.d/* ; then
    echo "An AppArmor profile for bwrap already exists (above), leaving it alone." >&2; exit 1
  fi
  echo "Adding an AppArmor profile for /usr/bin/bwrap (needs sudo)."
  sudo tee /etc/apparmor.d/abox-bwrap >/dev/null <<'P'
abi <abi/4.0>,
include <tunables/global>

profile abox-bwrap /usr/bin/bwrap flags=(unconfined) {
  userns,
}
P
  sudo apparmor_parser -r /etc/apparmor.d/abox-bwrap
  works || { echo "bwrap still does not start." >&2; exit 1; }
fi

# With TIOCSTI enabled a program can type commands into its host terminal.
# If it stays enabled abox still protects itself, but the agent will not adapt
# when you resize the window.
if [[ $(cat /proc/sys/dev/tty/legacy_tiocsti 2>/dev/null || echo 0) == 1 ]]; then
  echo "Disabling TIOCSTI in the kernel (needs sudo)."
  echo 'dev.tty.legacy_tiocsti = 0' | sudo tee /etc/sysctl.d/60-abox.conf >/dev/null
  sudo sysctl -q -p /etc/sysctl.d/60-abox.conf
fi

mkdir -p ~/.local/bin
install -m 755 "$here/abox" ~/.local/bin/abox
echo "Done: ~/.local/bin/abox"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "Log out and back in: ~/.local/bin is not in your PATH yet." ;; esac
