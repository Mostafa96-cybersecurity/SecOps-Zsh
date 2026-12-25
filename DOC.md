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

```bash
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
bash SecOps-Zsh.sh
```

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

The result is not a CVE report. `apt` and `debsums` signals do not prove absence or presence of every application vulnerability.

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
6. upgrades already-installed pipx `ruff` and `pytest` applications.

Oh My Zsh, Powerlevel10k, and Zsh plugins stay at reviewed commit pins. They are not silently replaced. Use a reviewed new SecOps-Zsh release to advance those pins deliberately.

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
