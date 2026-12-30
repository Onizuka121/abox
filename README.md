# abox

Run a coding agent (Claude Code, Codex, OpenCode…) that can **only see your project folder**.
It is a single bash script built on [bubblewrap](https://github.com/containers/bubblewrap): no containers, no images to download, and it uses the agents already installed on your machine.

## Install

Requires Ubuntu (tested on 24.04 with Claude Code).

```sh
git clone https://github.com/Onizuka121/abox.git
bash abox/install.sh
```

The installer copies `abox` to `~/.local/bin`. It asks for `sudo` only when needed, to:

- install `bubblewrap`;
- add an AppArmor profile that lets `bwrap` create user namespaces (`/etc/apparmor.d/abox-bwrap`). This applies to every program that uses `bwrap`, not just abox;
- disable TIOCSTI, which lets a program type commands into its host terminal (`/etc/sysctl.d/60-abox.conf`).

## Usage

```sh
cd ~/projects/my-project
abox claude                       # only sees this folder
abox -r ../library claude         # add a folder, read-only
abox -w ~/data claude             # add a folder, read-write
abox -e ANTHROPIC_API_KEY claude  # pass an environment variable
abox -p client1 claude            # separate box home
abox bash                         # a shell in the box, to look around
```

## What the agent can see

| What | Access |
|---|---|
| Current folder | read-write |
| `/usr`, `/etc`, `/opt` and programs installed in your home (nvm, `~/.local/bin`…) | read-only |
| Box home, stored in `~/.local/share/abox/PROFILE` | read-write |
| Rest of your home, `~/.ssh`, Docker socket, other environment variables (except basics such as `PATH`, `TERM` and proxy settings) | not visible |

The box home keeps logins and sessions, so you need to log in to your agent again the first time.

## Limitations

- **The network is open.** The agent can send out anything it can see, and can reach services on `localhost`.
- **Project files stay writable.** Scripts and git hooks changed by the agent affect your real machine if you run them outside the box.
- **`git push` over SSH** must be done outside the box, because your keys are not visible.
- **Sessions are shared** between projects using the same profile, and the names of previously opened folders remain visible (as empty folders).
- **Update your agents outside the box.**
- **It is not a virtual machine.** It shares your kernel, so it does not protect against kernel exploits.

## Uninstall

```sh
rm ~/.local/bin/abox
rm -r ~/.local/share/abox        # also deletes the box logins and sessions
sudo rm -f /etc/sysctl.d/60-abox.conf
[ ! -e /etc/apparmor.d/abox-bwrap ] || { sudo apparmor_parser -R /etc/apparmor.d/abox-bwrap; sudo rm /etc/apparmor.d/abox-bwrap; }
```

`bubblewrap` stays installed, and TIOCSTI returns to its default after a reboot.

## Credits

Inspired by [agent-box](https://github.com/morrolinux/agent-box) by morrolinux, which also makes you approve every network connection.

## License

MIT, see [LICENSE](LICENSE).
