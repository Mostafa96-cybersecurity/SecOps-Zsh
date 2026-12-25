# SecOps-Zsh Documentation

## Publisher

SecOps-Zsh is published through the GitHub owner
[`Mostafa96-cybersecurity/SecOps-Zsh`](https://github.com/Mostafa96-cybersecurity/SecOps-Zsh).
Use is limited to systems and networks that you own or are explicitly authorized to test.

## Purpose

SecOps-Zsh installs a portable Zsh laboratory environment on supported Debian-family systems.
It combines a prompt, shell productivity tools, a small security-tool baseline, project folders,
read-only host auditing, and an explicit permission-remediation workflow.

## Supported systems

- Parrot OS
- Kali Linux
- Debian
- Ubuntu
- Other Debian-derived distributions: best effort, without an installation guarantee

## Requirements

- A regular account, not a root shell
- `sudo` access for package and login-shell changes
- `apt-get`, `apt-cache`, and Python 3
- Internet access to configured APT repositories and GitHub
- A Nerd Font for the complete Powerlevel10k icon set

## Installation

Open a terminal as the regular account that will use the shell. Do not prefix the installer
command with `sudo`; the installer requests sudo authentication only for the system operations
that require it.

```bash
sudo apt-get update
sudo apt-get install -y sudo ca-certificates git python3 zsh
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
bash SecOps-Zsh.sh
```

The install can take several minutes because it refreshes APT metadata, installs shell and
productivity packages, obtains separate pinned upstream shell components for both the regular
account and root, writes private shell configs for both accounts, and changes both login shells
through sudo.

Review the source before execution. The script creates backups before replacing managed files,
uses private temporary files, validates Zsh syntax, and refuses symlinks at managed paths.

### Audit only

```bash
bash SecOps-Zsh.sh --audit
```

Audit mode is read-only. It reports account, sudo, startup-file, container socket, PATH,
capability, startup, and protected-file configuration risks.

### Installed-package audit

```bash
bash SecOps-Zsh.sh --audit-packages
```

The package audit is read-only and requires no package changes. It reports:

- installed package count;
- packages with APT upgrades available;
- altered package files if `debsums` is installed;
- plaintext HTTP APT repository entries;
- standard SUID/SGID and Linux-capability exposure counts.
- Debian Security Tracker advisories through `debsecan` on Debian when the tool is available.

Interpret `REVIEW` as a signal that needs an administrator to investigate. The result is not a
CVE report. `apt` and `debsums` signals do not prove absence or presence of every application
vulnerability, and a clean result does not guarantee that the host is uncompromised.

On Debian, `debsecan` maps installed packages to Debian Security Tracker advisories when installed.
The installer offers `debsecan` as an optional component on Debian. On Kali, Parrot, Ubuntu, and
other derivatives, this command does not map installed versions to the distribution's CVE feed;
use the distribution's security advisory tooling there. No scanner can prove that a machine is
free from known or unknown vulnerabilities.

### Component update

```bash
bash SecOps-Zsh.sh --update
```

The command:

1. requires a normal account and asks for `sudo`;
2. refreshes APT indexes;
3. prints an exact simulation of proposed package upgrades;
4. asks `[y/N]`;
5. upgrades APT packages only after approval;
6. reapplies the reviewed pinned versions of already-installed pipx `ruff` and `pytest` applications.

Oh My Zsh, Powerlevel10k, Zsh plugins, Ruff, and Pytest stay at reviewed commit/version pins. They are not silently replaced with mutable latest versions. Use a reviewed new SecOps-Zsh release to advance those pins deliberately.

### Root shell setup and red prompt

The regular installer sets up root Zsh automatically after the regular user's configuration is
validated. Root receives its own root-owned pinned Oh My Zsh, Powerlevel10k, and plugin checkouts;
it never sources code from the regular user's writable home. Root's `.zshrc` and `.p10k.zsh` are
backed up, validated, and installed with private permissions before `chsh` switches root's login
shell to Zsh. The user and root prompt layouts match, while root identity is bold red. Root's login
shell is switched before the regular user's; if the regular user's `chsh` fails, the installer
attempts to restore root's previous shell and emits a manual recovery command if that rollback
fails.

The root login-shell switch can affect all interactive root login sessions. The installer prints
the previous shell path to support rollback, for example:

```bash
sudo chsh -s /bin/bash root
```

Restore the root configuration backups printed during installation if you need to revert the
prompt and shell setup. The installer does not grant root access or enable remote root login.

If installation reports an existing Oh My Zsh checkout at an unapproved commit, it stops without
replacing that checkout. Check it first:

```bash
git -C ~/.oh-my-zsh status --short
git -C ~/.oh-my-zsh remote get-url origin
```

Only if the worktree is clean and `origin` is the official Oh My Zsh repository, move it to the
exact approved commit printed by the error, then rerun the installer. Do not discard local
modifications or use `git reset --hard`.

### Permission remediation

```bash
bash SecOps-Zsh.sh --fix-permissions
```

The remediation command previews an allowlist of known paths and waits for explicit approval.
It does not alter arbitrary files, remove SUID bits, remove capabilities, or change memberships.

## Prompt behavior

The prompt is a two-line Powerlevel10k layout:

```text
<lab target> <account>@<host>  <directory>  <git status>
<result/status> ... <elapsed time> <date and time>
```

- Regular-account context is violet.
- Root context is red and bold.
- Status and command outcome use red or green.
- Date and time use `DD-MM-YYYY HH:MM:SS`.
- When a lab is active, the target name appears in the identity segment.

## Lab commands

| Command | Description |
|---|---|
| `lab-start <target>` | Starts a named lab and creates an isolated workspace. |
| `lab-status` | Prints target, start time, workspace, account class, and current time. |
| `lab-note` | Opens a timestamped note file in the active lab notes folder. |
| `lab-log` | Saves the latest shell command history snapshot to the lab log folder. |
| `lab-end` | Clears active lab variables without deleting workspace files. |
| `labcd` | Changes to the active lab workspace or the default pentest folder. |
| `labscan` | Changes to the active scan-results folder. |
| `labnotes` | Changes to the active notes folder. |
| `labevidence` | Changes to the active evidence folder. |
| `lablogs` | Changes to the active command-log folder. |
| `netports` | Runs `sudo ss -tulpn`. |
| `listening` | Runs `sudo ss -ltnp`. |
| `now` | Prints the current date and time. |

Example:

```bash
lab-start corp-lab
lab-status
lab-note
nmap -sV 192.0.2.10
lab-end
```

Only use target addresses and hostnames for which authorization is documented.

## Main installed tool groups

- Shell: Zsh, Oh My Zsh, Powerlevel10k, autosuggestions, syntax highlighting
- Productivity: fzf, zoxide, ripgrep, jq, tmux, tree, less
- System: git, curl, wget, file, xxd, binutils, process monitors
- Network: Nmap, Netcat, tcpdump, DNS tools, whois, traceroute, ping, OpenSSL
- Optional network tools: arp-scan, smbclient, LDAP utilities
- Development: Python venv/pipx, Ruff, Pytest, GCC/G++, Make, GDB, Node.js, Go, ShellCheck, shfmt

Optional packages are skipped when the active APT repositories do not provide a candidate.

## Security model

- The installer refuses to run as root.
- Passwordless `sudo` is not configured or granted.
- Package installation uses APT and `--no-install-recommends`.
- Python CLI tools use pipx and do not modify the distribution-managed Python environment.
- Managed shell files are backed up and written privately.
- Symlinks at managed shell paths are refused.
- External Git repositories and PyPI packages should be pinned to reviewed versions in releases.
- The audit is a configuration-risk tool, not a CVE scanner or exploit test.

## Uninstallation

SecOps-Zsh has no automatic destructive uninstaller. Restore a timestamped `.zshrc` or
`.p10k.zsh` backup, change the login shell back when necessary, and review packages before removal.
Wave JSON backups are also retained for manual rollback.

## License

SecOps-Zsh is released under the [MIT License](LICENSE).

Copyright (c) 2026 Scorpion.Mostafa

The MIT License permits use, modification, distribution, sublicensing, and private/commercial use,
provided the copyright and license notice are retained.
