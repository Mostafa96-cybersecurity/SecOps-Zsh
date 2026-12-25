# SecOps-Zsh

A portable, user-level Zsh environment installer for **Parrot OS, Kali Linux, Debian, and Ubuntu**. It installs Oh My Zsh, Powerlevel10k, useful shell plugins, and a practical set of command-line tools for system administration, scripting, and security-lab workflows.

The project does not add machine-specific settings or personal profile data to the installer.

## Features

- Zsh configured as the user's default login shell.
- The same Zsh, Oh My Zsh, Powerlevel10k, plugins, and lab shortcuts are configured independently for root; the installer backs up root startup files before replacing them and switches both login shells to Zsh after successful validation.
- Oh My Zsh framework.
- Powerlevel10k two-line prompt with a muted, high-contrast color palette and date/time display (DD-MM-YYYY HH:MM:SS) with bold dark text on a bright cyan-blue background.
- Clear lab prompt: regular users use a violet identity, root uses a strong red identity, and active lab targets appear beside the account identity.
- Lab session helpers create target-specific evidence, scan, log, and note folders and track the active target and session start time.
- Fast shell helpers for network listeners, lab navigation, timestamped notes, command-log snapshots, and session status.
- Command autosuggestions and syntax highlighting while typing.
- Optional Wave Terminal integration:
  - Zsh as the local shell.
  - Terminal font size `14`.
  - Terminal transparency `0.45`.
  - SecOps-Zsh terminal color theme and blinking bar cursor.
  - Does **not** change Wave tab/workspace backgrounds.
- Creates starter folders under `~/Projects`.
- Creates a Python virtual environment at `~/Projects/Python/.venv`.
- Backs up existing `.zshrc` and `.p10k.zsh` with private mode `0600`, writes new config through private temporary files, validates the Zsh syntax, then atomically replaces the managed files with mode `0600`. Existing symlink targets are refused. Wave JSON files are backed up before updates.
- Does not run as root and does not use `sudo pip`.

## Supported operating systems

| Operating system | Support |
|---|---|
| Parrot OS | Supported (APT-based releases) |
| Kali Linux | Supported (APT-based releases) |
| Debian | Supported (APT-based releases) |
| Ubuntu | Supported (APT-based releases) |
| Other Debian-derived distributions | Best-effort only; not part of the supported/tested target |

The installer requires `apt-get`, `apt-cache`, `sudo`, Python 3, and a working APT repository configuration. It stops on non-APT operating systems. Package names are resolved against the active repositories; for DNS tools it tries `dnsutils` first and `bind9-dnsutils` as a compatible alternative.

## Requirements

- A regular user account with `sudo` privileges.
- Internet access to APT repositories and GitHub.
- Python 3 and `sudo`.
- For Wave-specific settings: Wave Terminal installed locally, `wsh` available in `PATH`, and `~/.config/waveterm` present.
- A Nerd Font is recommended for Powerlevel10k icons. The installer does not silently install or change the system font.

## Installation

### Copy-and-paste quick start

Run these commands from a regular account, not from `sudo` or a root shell:

```bash
sudo apt-get update
sudo apt-get install -y sudo ca-certificates git python3 zsh
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
bash SecOps-Zsh.sh
```

Close the terminal and open a new session after installation. If the terminal still opens Bash,
set Zsh as that terminal application's local shell or run `chsh -s "$(command -v zsh)"`.

The installer must be run as the account that will use Zsh. Do not start it with `sudo`.
It asks for sudo authentication itself and refuses root.

Clone the repository:

```bash
git clone https://github.com/Mostafa96-cybersecurity/SecOps-Zsh.git
cd SecOps-Zsh
```

Review the script before executing it:

```bash
less SecOps-Zsh.sh
```

Run it as the account that will use Zsh:

```bash
bash SecOps-Zsh.sh
```

Run the read-only security audit later without reinstalling:

```bash
bash SecOps-Zsh.sh --audit
```

Audit installed packages for available updates and package integrity signals:

```bash
bash SecOps-Zsh.sh --audit-packages
```

Preview and approve component updates:

```bash
bash SecOps-Zsh.sh --update
```

The installer also sets up an isolated root Zsh profile with the same layout and a red/bold root
identity. Root uses its own root-owned copies of Oh My Zsh and plugins; it never sources the
regular user's writable plugin files. It backs up existing `/root/.zshrc` and `/root/.p10k.zsh`,
then changes root's login shell to Zsh only after syntax validation. The installer refuses
symlinks, unexpected checkouts, and dirty plugin trees. The root login-shell change is automatic
as requested. Root's login shell is changed before the regular user's; if the user's shell change
fails, the installer attempts to restore root's prior shell and reports if manual rollback is
needed. To roll back a completed installation, use the prior shell path printed in the installation
output, for example `sudo chsh -s /bin/bash root`, and restore the printed configuration backups.

After successful completion, close the terminal session and open a new one. If the current terminal application keeps launching Bash, configure that terminal application's local shell path to the installed Zsh binary. Wave users have this setting configured automatically when Wave detection succeeds.

## Installed components and how to use them

The package list is repository-dependent. The script installs its core packages only when APT reports an installable candidate; it stops if a required package is unavailable. It selects `btop` as the process monitor when available, otherwise falls back to `htop`, and stops if neither is available. Optional packages are installed only when APT reports an installable candidate. Therefore, the final installation summary is authoritative for a particular machine.

### Shell and prompt

| Component | Purpose | Example |
|---|---|---|
| Zsh | Interactive shell with advanced completion and customization | `zsh` |
| Oh My Zsh | Manages Zsh themes, plugins, and configuration | Edit `~/.zshrc` |
| Powerlevel10k | Fast, customizable multi-line prompt | Edit `~/.p10k.zsh` |
| zsh-autosuggestions | Suggests commands from shell history while typing | Press `→` to accept a suggestion |
| zsh-syntax-highlighting | Colors valid/invalid command syntax while typing | Type a command in Zsh |

### Navigation, search, and terminal productivity

| Tool | Purpose | Example |
|---|---|---|
| `fzf` | Fuzzy finder; history search and file selection | `Ctrl+R`, `Ctrl+T` |
| `zoxide` | Learns frequently visited directories | `z projects` |
| `ripgrep` (`rg`) | Fast recursive text search | `rg -n "password" ./config` |
| `tree` | Displays directory structure | `tree -L 2` |
| `tmux` | Keeps terminal sessions alive and splits terminal panes | `tmux new -s lab` |
| `btop` / `htop` | Live process, CPU, RAM, swap, and system resource monitor (`btop` preferred) | `btop` or `htop` |
| `bat` / `batcat` | Syntax-highlighted file viewer | `bat file.py` or `bcat file.py` |
| `less` | Paged text viewer | `less /var/log/syslog` |

### Data, files, and inspection

| Tool | Purpose | Example |
|---|---|---|
| `jq` | Parses, formats, and filters JSON | `jq '.' response.json` |
| `file` | Identifies file types | `file suspicious.bin` |
| `xxd` | Hexadecimal dump and reverse dump | `xxd -l 128 sample.bin` |
| `binutils` | Binary inspection utilities such as `strings`, `readelf`, and `objdump` | `strings sample.bin` |
| `git` | Source control and repository management | `git status` |
| `curl`, `wget` | HTTP requests and file retrieval | `curl -I https://example.com` |

### Lightweight penetration-testing and network troubleshooting tools

These are practical reconnaissance and diagnostics utilities, not a full exploitation framework. Use them only on systems and networks you own or are explicitly authorized to test.

| Tool | Purpose | Example |
|---|---|---|
| Nmap | Host discovery, port scanning, and basic service/version detection | `nmap -sV 192.0.2.10` |
| Netcat (`nc`) | Basic TCP/UDP connectivity checks and simple client/listener testing | `nc -vz 192.0.2.10 22` |
| tcpdump | Packet capture and traffic troubleshooting | `sudo tcpdump -ni any host 192.0.2.10` |
| `dig` (dnsutils) | DNS record queries and troubleshooting | `dig example.com A` |
| whois | Domain and IP registration lookup | `whois example.com` |
| traceroute | Network path diagnostics | `traceroute 192.0.2.10` |
| `ping` | Basic reachability and latency checks | `ping -c 4 192.0.2.10` |
| OpenSSL | TLS certificate and protocol inspection | `openssl s_client -connect example.com:443 -servername example.com` |
| arp-scan (optional) | Local network host discovery using ARP | `sudo arp-scan --localnet` |
| smbclient (optional) | SMB share listing and access diagnostics | `smbclient -L //192.0.2.10 -N` |
| ldap-utils (optional) | LDAP query and directory connectivity diagnostics | `ldapsearch -x -H ldap://192.0.2.10 -s base` |

### Development and scripting tools (optional)

| Tool | Purpose | Example |
|---|---|---|
| Python 3, `venv`, `pipx` | Python runtime, isolated virtual environments, and CLI app installs | `python3 -m venv .venv` |
| Ruff | Python linting and formatting (installed through pipx when available) | `ruff check .`; `ruff format .` |
| Pytest | Python test runner (installed through pipx when available) | `pytest -q` |
| GCC / G++ / Make | C/C++ compilation and build tools | `gcc main.c -o main` |
| GDB | Native program debugger | `gdb ./program` |
| Node.js / npm | JavaScript runtime and package manager | `node --version`; `npm --version` |
| Go | Go compiler and toolchain | `go version`; `go build` |
| ShellCheck | Static analysis for shell scripts | `shellcheck script.sh` |
| shfmt | Shell script formatter | `shfmt -w script.sh` |

### Basic examples

Search files for a string:

```bash
rg -n --hidden "TODO|FIXME" .
```

Inspect a file with syntax colors:

```bash
bat /etc/ssh/sshd_config
```

Search command history:

```text
Ctrl+R
```

Jump to a frequently used directory:

```bash
z projects
```

Create and activate a Python environment:

```bash
cd ~/Projects/Python
source .venv/bin/activate
python -m pip install --upgrade pip
```

Compile a C program:

```bash
gcc main.c -Wall -Wextra -O2 -o main
./main
```

## Wave Terminal behavior and limitations

Wave settings are changed only when all of the following are true:

1. `wsh` is available in the current environment.
2. `~/.config/waveterm` exists.

The installer updates the global defaults `term:localshellpath`, `term:theme`, `term:transparency`, `term:fontsize`, `term:cursor`, and `term:cursorblink`. It merges JSON rather than replacing unrelated settings, and creates timestamped backups first. It does not attempt to force a theme onto the current block with an unsupported or version-dependent `wsh setmeta` command.

**Important:** Wave documents these global terminal settings as defaults for terminals that have not been manually overridden. A block-level override or a remote connection's own terminal settings can take precedence. The installer does not enumerate or forcibly rewrite every existing block. It does not change `tab:background`, workspace wallpapers, or window background settings.

The terminal theme uses an alpha channel in its background color so a Wave tab background can remain visible. Actual appearance can vary with Wave version, operating system compositor, and the selected tab background.

## Files and changes

| Path | Action |
|---|---|
| `~/.zshrc` | Backed up, then written with the SecOps-Zsh managed configuration |
| `~/.p10k.zsh` | Backed up, then written with the SecOps-Zsh prompt configuration |
| `~/.oh-my-zsh/` | Installed if missing; an unknown/incomplete existing directory is preserved and causes a safe stop |
| `~/.config/waveterm/settings.json` | Backed up and merged when Wave is detected |
| `~/.config/waveterm/termthemes.json` | Backed up and merged when Wave is detected |
| `~/Projects/` | Starter project folders are created |

Backups use a timestamp suffix such as `.backup-20261117-120000`.

## Uninstallation / rollback

The installer does not include an automatic destructive uninstaller. To roll back the shell configuration:

1. Find the desired timestamped backup of `~/.zshrc` and `~/.p10k.zsh`.
2. Restore them manually.
3. Change the login shell back to Bash if desired, using the path shown by `getent passwd "$USER"`.
4. Remove installed packages only after reviewing dependencies; the installer intentionally does not run `apt autoremove`.
5. Restore Wave JSON backups manually if you want to revert Wave settings.

Example shell rollback:

```bash
cp -a ~/.zshrc.backup-<TIMESTAMP> ~/.zshrc
cp -a ~/.p10k.zsh.backup-<TIMESTAMP> ~/.p10k.zsh
chsh -s /bin/bash
```

Use the actual backup timestamp and Bash path on your system.

## Local security audit and configuration hardening

The installer runs a local security audit after a successful installation. Run it independently at any time:

```bash
bash SecOps-Zsh.sh --audit
```

`--audit` is read-only. It checks critical account/sudo/loader file ownership and write permissions; sudoers syntax when `visudo` can run non-interactively; Docker/LXD/disk group exposure; standard Docker and Podman socket ownership and effective write access; home and shell-startup permissions; duplicate PATH entries and writable PATH directories; world-writable directories in selected system paths; SUID/SGID executables in standard executable directories; Linux file capabilities; cron/systemd/PAM/profile startup file permissions (including Debian's user-owned 0600 crontab spool files); and visible `NOPASSWD` sudo rules.

### Installed-package audit

```bash
bash SecOps-Zsh.sh --audit-packages
```

This read-only report lists installed package count, available APT upgrades, package-file integrity differences when `debsums` is available, plaintext HTTP APT sources, SUID/SGID counts, and Linux capabilities. On Debian, when `debsecan` is available, it also prints Debian Security Tracker advisory results for installed packages. It does not claim that a clean result proves packages are vulnerability-free.

Interpret `REVIEW` as a signal to investigate, not proof of compromise. APT upgrades can include security fixes, but an installed package without an available upgrade is not thereby proven free of known or unknown vulnerabilities. Package-file checksums can reveal some changes but do not prove a system is uncompromised. CVE matching is only integrated for Debian via `debsecan`; Kali, Parrot, and Ubuntu require their own vendor advisory tooling and are not CVE-scanned by this command.

### Component updates

```bash
bash SecOps-Zsh.sh --update
```

The update mode refreshes APT indexes, prints an upgrade simulation, asks for explicit approval, and then upgrades APT packages. It also reapplies the reviewed pinned versions of `ruff` and `pytest` if they are already installed. Oh My Zsh, Powerlevel10k, Zsh plugins, Ruff, and Pytest do not silently move to mutable upstream versions; future SecOps-Zsh releases review and advance those pins explicitly.

A writable PATH directory is classified as high risk only when another account can plausibly traverse its parent path. Private parent directories such as a mode-`0700` home directory prevent other accounts from reaching the child directory. If named ACL entries make reachability uncertain, the audit reports a review item rather than claiming a confirmed exposure. Docker access is evaluated against the live standard socket, not group membership alone. Podman sockets are evaluated separately; a user-scoped rootless socket is not treated as root-daemon access.

For `.zshrc` and `.p10k.zsh`, the audit recommends the approval-based `--fix-permissions` command. That command creates private timestamped backups before changing either managed file.

Findings are red, review items yellow, and passing checks green. The audit never applies fixes or changes permissions. It does not stop services, edit sudoers, remove SUID bits, install packages, or quarantine files.

The installer itself protects the two managed startup files: it backs them up, creates validated temporary replacements, atomically installs them with mode `0600`, and refuses to overwrite symlinks. Use `--fix-permissions` when you explicitly want the administrator-approved remediation workflow.

**Scope limits:** socket checks cover standard Docker/Podman paths, not custom daemon endpoints. SUID/SGID checks cover standard executable directories, not arbitrary application paths or other mounted filesystems. Some checks may be incomplete when protected paths cannot be read. This is a configuration audit, not a CVE database scanner, exploit test, malware scanner, or proof that the host is vulnerability-free. A clean report does not guarantee absence of vulnerabilities.

## Security and operational notes

- Review the script before running it; it downloads Oh My Zsh, Powerlevel10k, and plugins from their upstream Git repositories.
- APT packages are installed from the machine's configured repositories.
- The script does not install a proxy, daemon, remote-access service, or background monitoring service. `btop`/`htop` are interactive process monitors; they run only when launched by the user.
- It does not modify SSH configuration, firewall rules, or system security policies.
- It does not use `sudo pip` or install Python packages into the system-managed Python environment.
- The installer uses full-output APT candidate parsing to remain compatible with `set -o pipefail`. Audit scans avoid `find | head` pipelines, which can trigger `SIGPIPE` under `pipefail`. A static Bash syntax check is part of the release review. ShellCheck and clean-install testing on every supported distribution remain outstanding unless a release note explicitly states otherwise.

## License

MIT License. See [LICENSE](LICENSE).



## Permission remediation (explicit administrator approval)

Run as the target user, **without** prefixing the script with `sudo`:

```bash
bash SecOps-Zsh.sh --fix-permissions
```

The command previews proposed changes and asks for confirmation before applying them. It uses `sudo` internally and only repairs a conservative allowlist of known Debian-family security files (`/etc/passwd`, `/etc/group`, shadow/gshadow, sudoers, loader config, sudoers includes, and SSH host keys/config), plus the project's own `.zshrc` and `.p10k.zsh` files. It refuses symlinks and non-regular files and validates sudoers with `visudo -c`.

It deliberately does **not** automatically change arbitrary files discovered in cron/systemd/PAM/profile directories, SUID/SGID bits, Linux capabilities, Docker/Podman group membership, or unknown/custom paths. Those require package/vendor-specific review; a generic `chmod` or `chown` could break the system or weaken security. After remediation, verify with:

```bash
bash SecOps-Zsh.sh --audit
```

`--audit` remains strictly read-only. The canonical spelling is `--fix-permissions`; the singular spelling `--fix-permission` is accepted as a compatibility alias.
