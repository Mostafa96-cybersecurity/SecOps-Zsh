# SecOps-Zsh

A portable, hardened, and deterministic **Zsh** environment built for cybersecurity professionals, penetration testers, and network engineers on Debian-family distributions (**Parrot OS, Kali Linux, Debian, Ubuntu**).

> **Author:** `Mostafa Mohamed`\
> **Reference Release:** `SecOps-Zsh v1`

---

## Table of Contents

 1. [Overview & Design Philosophy](#1-overview--design-philosophy)
 2. [Compatibility & Requirements](#2-compatibility--requirements)
 3. [Quick Installation](#3-quick-installation)
 4. [CLI Modes](#4-cli-modes)
 5. [Built-in Security & Hardening](#5-built-in-security--hardening)
 6. [Installed Packages & Tools](#6-installed-packages--tools)
 7. [Local Security Audit (`--audit`)](#7-local-security-audit---audit)
 8. [Permission Remediation (`--fix-permissions`)](#8-permission-remediation---fix-permissions)
 9. [Package & Update Audit (`--audit-packages` & `--update`)](#9-package--update-audit---audit-packages----update)
10. [Zsh Environment & Lab Session Helpers (`lab-*`)](#10-zsh-environment--lab-session-helpers-lab-)
11. [Wave Terminal Integration](#11-wave-terminal-integration)
12. [Troubleshooting](#12-troubleshooting)
13. [Rollback](#13-rollback)

---

## 1. Overview & Design Philosophy

`SecOps-Zsh` is not just a shell theming script—it is a **complete environment provisioner and local security auditor** built on three core principles:

* **Deterministic & Hardened Installation:** Pins Oh My Zsh, Powerlevel10k, and Zsh plugins to immutable, reviewed *Commit Hashes*, using atomic writes and private file permissions (`0600`).
* **Workspace Isolation:** Provides built-in `lab-*` helpers to separate scans, notes, evidence, and command logs per target inside isolated session directories.
* **Safe, Read-Only Auditing:** Inspects system configurations and file permissions for potential privilege-escalation risks without applying unauthorized changes.

---

## 2. Compatibility & Requirements

* **Officially Supported OS:**
  * Parrot OS
  * Kali Linux
  * Debian
  * Ubuntu
  * *(Other Debian-derived distributions run on a best-effort basis).*
* **Requirements:**
  * Run as a standard user with `sudo` privileges (**do not run the script directly with `sudo`**).
  * `apt-get` and `python3` available.
  * Active internet connection to fetch packages and Zsh repositories.

---

## 3. Quick Installation

```bash
# 1. Make the script executable (optional)
chmod +x SecOps-Zsh-v3.sh

# 2. Run the installer for the current user
bash SecOps-Zsh-v3.sh
```

Once installation and the local security audit finish, the script prompts you to switch directly into your new shell:

```text
[SecOps-Zsh] Switch this terminal into your new Zsh session now? [Y/n]
```

Press **Enter** or `y` to immediately launch your new **Zsh** login session (`exec "$ZSH_BIN" -l`) with Powerlevel10k and all `lab-*` helpers ready to use.

---

## 4. CLI Modes

| Command | Description |
| :--- | :--- |
| `bash SecOps-Zsh-v3.sh` | Full installation, private backups of existing configs, read-only security audit, and optional switch to Zsh. |
| `bash SecOps-Zsh-v3.sh --with-root` | Same installation plus an **isolated, root-owned** setup under `/root`. |
| `bash SecOps-Zsh-v3.sh --audit` | Runs only the read-only local security audit (modifies nothing). |
| `bash SecOps-Zsh-v3.sh --fix-permissions` | Previews and optionally repairs an allowlist of risky system and managed config file permissions. |
| `bash SecOps-Zsh-v3.sh --audit-packages` | Read-only audit of installed packages, upgrades, file integrity (`debsums`), CVEs (`debsecan` on Debian), and APT source transport. |
| `bash SecOps-Zsh-v3.sh --update` | Previews (`--simulate`) APT upgrades and reapplies pinned `ruff` and `pytest` versions via `pipx` after confirmation. |
| `bash SecOps-Zsh-v3.sh --help` | Displays quick usage information. |

---

## 5. Built-in Security & Hardening

* **Strict Execution:** Uses `set -Eeuo pipefail`, `umask 077`, and an `ERR` trap to clean up temporary files on failure.
* **Commit Pinning:** Oh My Zsh, Powerlevel10k, `zsh-autosuggestions`, and `zsh-syntax-highlighting` are pinned to explicit commit hashes. Existing checkouts that are modified or on unapproved commits are preserved and rejected.
* **Symlink Protection:** Refuses to follow or replace symlinks for managed configuration files and allowlisted system targets.
* **Atomic Writes & Syntax Validation:** Writes `.zshrc` and `.p10k.zsh` to temporary files, validates them with `zsh -n`, applies mode `0600`, and replaces targets atomically (`mv -f` / `os.replace`).
* **Root Isolation:** With `--with-root`, root gets its own root-owned Oh My Zsh tree and plugins so a privileged shell never sources user-writable code.
* **PEP 668 Compliant Python:** Never uses `sudo pip`; installs `ruff` and `pytest` strictly via `pipx` and creates an isolated virtualenv at `~/Projects/Python/.venv`.

---

## 6. Installed Packages & Tools

### A. Core Packages (Required)

* **Shell & System:** `zsh`, `git`, `curl`, `ca-certificates`, `passwd`, `tmux`, `btop` (falls back to `htop`).
* **Python:** `python3`, `python3-venv`.
* **Networking & Security Baseline:** `nmap`, `netcat-openbsd` (or `netcat-traditional`), `tcpdump`, `dnsutils` / `bind9-dnsutils`, `whois`, `traceroute`, `iproute2`, `iputils-ping`, `openssl`.

### B. Optional Packages (Skipped Gracefully if Unavailable)

* **Productivity:** `wget`, `fzf`, `zoxide`, `ripgrep`, `jq`, `tree`, `unzip`, `zip`, `less`, `man-db`, `bat`.
* **Development & Analysis:** `python3-pip`, `pipx` (`ruff`, `pytest`), `gcc`, `g++`, `make`, `build-essential`, `gdb`, `nodejs`, `npm`, `golang-go`, `shellcheck`, `shfmt`, `file`, `binutils`, `xxd`.
* **Auditing & Recon:** `arp-scan`, `smbclient`, `ldap-utils`, `acl` (`getfacl`), `libcap2-bin` (`getcap`), `debsums`, and `debsecan` (Debian only).

### C. Project Directory Layout

Automatically created under your home directory:

```text
~/Projects/
├── Bash/
├── C/
├── CPP/
├── Go/
├── JavaScript/
├── Pentest-Tools/
│   └── sessions/          # Isolated lab-start workspaces live here
└── Python/
    └── .venv/             # Ready-to-use Python virtual environment
```

---

## 7. Local Security Audit (`--audit`)

```bash
bash SecOps-Zsh-v3.sh --audit
```

A read-only configuration audit covering:

* **Sensitive System Files:** `/etc/passwd`, `/etc/group`, `/etc/shadow`, `/etc/gshadow`, `/etc/sudoers`, `/etc/sudoers.d/*`, `/etc/ld.so.preload`, `/etc/ld.so.conf`, and SSH host keys/config.
* **Sudo Policy:** Syntax validation via `visudo -c` and detection of non-interactive `NOPASSWD` rules.
* **Privileged Groups & Sockets:** Membership in `docker`, `lxd`, and `disk`, plus effective write access checks on `/run/docker.sock` and `/run/podman/podman.sock`.
* **Home, Startup Files & `PATH`:** Ownership and write permissions on `$HOME`, `.zshrc`, `.p10k.zsh`, `.zshenv`, `.bashrc`, `.profile`, deduplicated `PATH` entries, and world-writable directories without sticky bits—evaluating the **entire parent directory chain** and POSIX ACLs.
* **SUID / SGID & File Capabilities:** Scans standard executable directories for risky SUID/SGID binaries and Linux capabilities (`getcap`).
* **Scheduled Tasks & Services:** Audits `cron.*`, `/var/spool/cron` (respecting valid per-user crontabs), `systemd`, `profile.d`, `pam.d`, and `ld.so.conf.d`.

---

## 8. Permission Remediation (`--fix-permissions`)

```bash
bash SecOps-Zsh-v3.sh --fix-permissions
```

* Displays a full preview before making any change (`[FIX] path owner:group mode -> expected`).
* **Tighten-only:** Computes `current & baseline`, so it only removes excessive permissions and never grants new ones.
* Skips symlinks and non-regular files, re-validating paths immediately before applying changes.
* Creates private backups of `.zshrc` and `.p10k.zsh` before setting them to `0600`.
* Runs `visudo -c` after applying changes to verify sudo policy integrity.

---

## 9. Package & Update Audit (`--audit-packages` & `--update`)

```bash
# Read-only package, integrity, and APT transport audit
bash SecOps-Zsh-v3.sh --audit-packages

# Preview and apply APT upgrades + pinned pipx tools
bash SecOps-Zsh-v3.sh --update
```

`--audit-packages` reports:

* Installed (`dpkg`) and upgradable (`apt`) package counts.
* File integrity mismatches via `debsums -c` (if installed).
* Debian Security Tracker CVEs via `debsecan` (on Debian systems).
* Plaintext `http://` APT sources across `sources.list` and `sources.list.d/*` (including deb822 `URIs:` entries).

---

## 10. Zsh Environment & Lab Session Helpers (`lab-*`)

### A. Daily Productivity & Aliases

* **Powerlevel10k:** Clean, high-contrast 256-color prompt (violet for standard user, red for `root`) displaying exit status, command execution time, and timestamp.
* **Plugins:** `git`, `zsh-autosuggestions`, `zsh-syntax-highlighting`, `zoxide`, `fzf`.
* **Aliases:**
  * `ll`, `la`, `l`, `tree`
  * `bcat` (syntax-highlighted file viewer via `bat` / `batcat`)
  * `netports` (`sudo ss -tulpn`)
  * `listening` (`sudo ss -ltnp`)
  * `now` (formatted date and time)

### B. Lab Session Helpers (`lab-*`)

| Command | Purpose |
| :--- | :--- |
| `lab-start <target>` | Creates an isolated session at `~/Projects/Pentest-Tools/sessions/<target>/` (`0700`), sets `umask 077`, prefixes the prompt with `[LAB:<target>]`, and marks history start. |
| `lab-note` | Opens a timestamped note file (`0600`) inside `notes/` with `$EDITOR`. |
| `lab-log` | Exports commands executed since `lab-start` (excluding `lab-*`) to a private file (`0600`) inside `logs/`. |
| `lab-status` | Displays the active target, start time, workspace path, and account. |
| `lab-end` | Closes the session, restores the original `umask`, and resets the prompt. |
| `labcd` / `labscan` / `labnotes` / `labevidence` / `lablogs` | Quick navigation shortcuts inside the active lab session. |

### C. Example Workflow

```zsh
# 1. Start an isolated session for a target
lab-start dc01-ad

# 2. Jump to the scans directory and run Nmap
labscan
nmap -sC -sV -oA initial 10.10.10.10

# 3. Record findings during the engagement
lab-note

# 4. Save session command history for reporting
lab-log

# 5. Check session status or close it
lab-status
lab-end
```

---

## 11. Wave Terminal Integration

If `wsh` and `~/.config/waveterm` are detected, the installer automatically:

* Creates backups of `settings.json` and `termthemes.json`.
* Adds the **`secops-zsh`** terminal theme via atomic JSON writes.
* Sets Zsh as the default shell path, transparency to `0.45`, font size to `14`, and cursor to a blinking `bar`.

---

## 12. Troubleshooting

* **`lab-start: command not found`:**
  * Confirm you are running `zsh` and not `bash` (`echo $SHELL` or run `zsh`).
  * Reload your configuration with `source ~/.zshrc` or open a new terminal.
* **Powerlevel10k icons appear as boxes:**
  * Install a **Nerd Font** (e.g., *MesloLGS NF* or *JetBrainsMono Nerd Font*) and select it in your terminal settings.
* **`lab-start` rejects the target name:**
  * Target names may contain only letters, digits, dots (`.`), underscores (`_`), and hyphens (`-`), and cannot be `.` or `..`.

---

## 13. Rollback

* Private backups (`0600`) are saved alongside modified files:
  * `~/.zshrc.backup-<TIMESTAMP>`
  * `~/.p10k.zsh.backup-<TIMESTAMP>`
  * `/root/.zshrc.backup-<TIMESTAMP>` *(when using `--with-root`)*
* To revert your default login shell (e.g., back to `bash`):

  ```bash
  sudo chsh -s /bin/bash "$USER"
  ```
