#!/usr/bin/env bash
# SecOps-Zsh: portable Zsh environment for Parrot, Kali, Debian and Ubuntu.
# Run as the target user: bash SecOps-Zsh.sh

set -Eeuo pipefail
umask 077

APP="SecOps-Zsh"
STAMP="$(date +%Y%m%d-%H%M%S)-$$"
TARGET_USER="$(id -un)"
HOME_DIR="${HOME:?HOME is not set}"
OMZ_DIR="$HOME_DIR/.oh-my-zsh"
ROOT_HOME="/root"
ROOT_OMZ_DIR="$ROOT_HOME/.oh-my-zsh"
CUSTOM_DIR="$OMZ_DIR/custom"
ZSHRC="$HOME_DIR/.zshrc"
P10K="$HOME_DIR/.p10k.zsh"
WAVE_DIR="$HOME_DIR/.config/waveterm"
PROJECTS_DIR="$HOME_DIR/Projects"

# Reviewed immutable upstream revisions. Update these explicitly after
# inspecting and approving an upstream release.
OMZ_COMMIT="85eb471f60886ff4344dc7ede65b247640ccb287"
P10K_COMMIT="00919c410b0b831044202028b0d77caa1a3a2f5a"
ZSH_AUTOSUGGESTIONS_COMMIT="85919cd1ffa7d2d5412f6d3fe437ebdbeeec4fc5"
ZSH_SYNTAX_HIGHLIGHTING_COMMIT="0c549153c86faeac6078497c9c34a4abb11da001"

log()  { printf '[%s] %s\n' "$APP" "$*"; }
warn() { printf '[%s] WARNING: %s\n' "$APP" "$*" >&2; }
die()  { printf '[%s] ERROR: %s\n' "$APP" "$*" >&2; exit 1; }
on_error() {
  local rc=$?
  trap - ERR
  local line="${BASH_LINENO[0]:-$LINENO}"
  [[ -z "${ZSHRC_TMP:-}" ]] || rm -f -- "$ZSHRC_TMP"
  [[ -z "${P10K_TMP:-}" ]] || rm -f -- "$P10K_TMP"
  printf '[%s] ERROR: failed near line %s (exit %s)\n' "$APP" "$line" "$rc" >&2
  exit "$rc"
}
trap on_error ERR

# ---------------------------------------------------------------------------
# Local privilege-escalation configuration audit.
# --audit is read-only. Installer-managed shell files are hardened separately
# after they are written (chmod 0600); the audit never changes anything.
# ---------------------------------------------------------------------------
AUDIT_ISSUES=0
AUDIT_WARNINGS=0
AUDIT_CHECKS=0
RED=$'\033[1;31m'; RED_SOFT=$'\033[31m'; GREEN=$'\033[1;32m'
YELLOW=$'\033[1;33m'; BLUE=$'\033[1;34m'; RESET=$'\033[0m'

audit_pass() {
  AUDIT_CHECKS=$((AUDIT_CHECKS + 1))
  printf '%s[PASS]%s %s\n' "$GREEN" "$RESET" "$*"
}
audit_issue() {
  AUDIT_CHECKS=$((AUDIT_CHECKS + 1)); AUDIT_ISSUES=$((AUDIT_ISSUES + 1))
  printf '%s[HIGH RISK]%s %s\n' "$RED" "$RESET" "$1"
  printf '%s         Suggested fix: %s%s\n' "$RED_SOFT" "$2" "$RESET"
}
audit_review() {
  AUDIT_CHECKS=$((AUDIT_CHECKS + 1)); AUDIT_WARNINGS=$((AUDIT_WARNINGS + 1))
  printf '%s[REVIEW]%s %s\n' "$YELLOW" "$RESET" "$1"
  printf '%s        Suggested action: %s%s\n' "$RED_SOFT" "$2" "$RESET"
}
audit_info() { printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }

audit_find_command() {
  local name="$1" candidate
  candidate="$(command -v "$name" 2>/dev/null || true)"
  if [[ -n "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
  for candidate in "/usr/sbin/$name" "/sbin/$name" "/usr/bin/$name" "/bin/$name"; do
    if [[ -x "$candidate" && ! -d "$candidate" ]]; then printf '%s\n' "$candidate"; return 0; fi
  done

  return 1
}

audit_mode() { stat -Lc '%a' -- "$1" 2>/dev/null; }
audit_owner() { stat -Lc '%U' -- "$1" 2>/dev/null; }
audit_group() { stat -Lc '%G' -- "$1" 2>/dev/null; }
audit_group_has_other_member() {
  local gid="$1" entry members member user primary_gid
  entry="$(getent group "$gid" 2>/dev/null || true)"
  members="${entry##*:}"
  if [[ -n "$members" ]]; then
    IFS=, read -r -a member_list <<< "$members"
    for member in "${member_list[@]}"; do
      [[ -n "$member" && "$member" != "$(id -un)" ]] && return 0
    done
  fi
  while IFS=: read -r user _ _ primary_gid _; do
    if [[ "$user" != "$(id -un)" && "$primary_gid" == "$gid" ]]; then return 0; fi
  done < <(getent passwd)
  return 1
}

audit_has_group_other_write() {
  local m n gid
  m="$(audit_mode "$1")" || return 2
  n=$((8#$m))
  (( (n & 0002) != 0 )) && return 0
  if (( (n & 0020) != 0 )); then
    gid="$(stat -Lc '%g' -- "$1" 2>/dev/null)" || return 2
    audit_group_has_other_member "$gid"
    return $?
  fi
  return 1
}

# Return 0 only when a non-owner can plausibly traverse every parent.
# Other-execute is direct exposure; group-execute counts only if another
# account is actually a member of that group. Named ACLs are REVIEW-only.
audit_parent_access() {
  local target="$1" parent mode n owner_uid group_gid acl saw_acl=0 traversable
  parent="$(dirname -- "$target")"
  while [[ "$parent" != / && -n "$parent" ]]; do
    mode="$(audit_mode "$parent")" || return 2
    n=$((8#$mode))
    owner_uid="$(stat -Lc '%u' -- "$parent" 2>/dev/null)" || return 2
    group_gid="$(stat -Lc '%g' -- "$parent" 2>/dev/null)" || return 2
    traversable=0
    if (( owner_uid != 0 && owner_uid != EUID && (n & 0100) != 0 )); then
      traversable=1
    elif (( (n & 0001) != 0 )); then
      traversable=1
    elif (( (n & 0010) != 0 )) && audit_group_has_other_member "$group_gid"; then
      traversable=1
    fi
    if (( traversable == 0 )); then
      if command -v getfacl >/dev/null 2>&1; then
        acl="$(getfacl -cp -- "$parent" 2>/dev/null || true)"
        if grep -Eq '^(user|group):[^:]+:' <<< "$acl"; then
          saw_acl=1
        else
          return 1
        fi
      else
        return 1
      fi
    fi
    parent="$(dirname -- "$parent")"
  done
  (( saw_acl == 1 )) && return 2
  return 0
}

audit_system_file() {
  local f="$1" expected_owner="$2" expected_group="$3" expected_mode="$4"
  local owner group mode
  [[ -e "$f" ]] || return 0
  if [[ -L "$f" || ! -f "$f" ]]; then
    audit_review "Protected policy path is not a regular file or is a symlink: $f." \
      "Inspect the link/type and restore the distribution's package-managed file; do not apply chmod/chown through an unexpected symlink."
    return 0
  fi
  owner="$(audit_owner "$f" || printf unknown)"
  group="$(audit_group "$f" || printf unknown)"
  mode="$(audit_mode "$f" || printf unknown)"
  if [[ "$mode" == unknown ]]; then
    audit_review "Protected system file permissions could not be read: $f (actual=$owner:$group $mode; expected=$expected_owner:$expected_group $expected_mode)." \
      "Inspect permissions with elevated privileges (sudo stat -- '$f') and restore the package-managed baseline ($expected_owner:$expected_group $expected_mode) only if altered."
  elif [[ "$owner" != "$expected_owner" ]] ||
       (( (8#$mode & ~8#$expected_mode) != 0 )) ||
       { [[ "$group" != "$expected_group" ]] && (( (8#$mode & 070) != 0 )); }; then
    audit_issue "Protected system file differs from the security baseline: $f (actual=$owner:$group $mode; expected=$expected_owner:$expected_group $expected_mode)." \
      "After confirming this is the standard package-managed file, run: sudo chown $expected_owner:$expected_group -- '$f' && sudo chmod $(printf '%o' $((8#$mode & 8#$expected_mode))) -- '$f'"
  else
    audit_pass "Protected system file matches its expected owner/group/mode: $f ($expected_owner:$expected_group $expected_mode)."
  fi
}

audit_socket() {
  local sock="$1" owner group mode info
  [[ -S "$sock" ]] || return 1
  owner="$(stat -c '%U' -- "$sock" 2>/dev/null || printf unknown)"
  group="$(stat -c '%G' -- "$sock" 2>/dev/null || printf unknown)"
  mode="$(stat -c '%a' -- "$sock" 2>/dev/null || printf unknown)"
  info="$sock (owner=$owner, group=$group, mode=$mode)"
  if [[ "$(id -u)" -eq 0 ]]; then
    audit_info "Audit is running as root; root access to this socket is expected: $info"
  elif [[ "$owner" == root && -w "$sock" ]]; then
    audit_issue "Current account can write to a root-owned container-engine socket: $info." \
      "Restrict socket access to trusted administrators. Remove unnecessary group membership or ACL grants; do not chmod the socket blindly."
  elif [[ "$owner" == root ]]; then
    audit_pass "Root-owned container socket is not writable by this account: $info."
  elif [[ "$owner" == "$(id -un)" ]]; then
    audit_info "User-scoped container socket belongs to the current account: $info. This is not, by itself, root-daemon access."
  else
    audit_review "Container socket found with non-root owner; privilege impact depends on the daemon and ACL: $info." \
      "Verify whether the socket controls a rootful daemon and inspect its ACL and service configuration."
  fi
  return 0
}

audit_main() {
  # ERR traps inherited into command substitutions can produce misleading
  # duplicate errors for expected probe failures. Disable only during audit.
  trap - ERR
  AUDIT_ISSUES=0; AUDIT_WARNINGS=0; AUDIT_CHECKS=0
  local f owner mode n groups group path p found=0 socket_seen=0 local_access=0
  local audit_home visudo_output sudo_output cap_found=0 VISUDO_BIN GETCAP_BIN
  local -a path_items=()
  local -A seen_path=() seen_socket=()
  audit_home="$(getent passwd "$(id -u)" 2>/dev/null | cut -d: -f6)"
  [[ -n "$audit_home" ]] || audit_home="$HOME_DIR"

  printf '\n%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%s SecOps-Zsh | LOCAL SECURITY AUDIT%s\n' "$BLUE" "$RESET"
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  audit_info "Account: $(id -un) (UID $(id -u)); home: $audit_home; host: $(hostname 2>/dev/null || printf unknown)"
  audit_info "Audit mode is read-only. It does not alter files, permissions, services, or accounts."
  audit_info "Findings describe observable configuration risk; no generic audit can guarantee exploitability or absence of vulnerabilities."

  # Exact Debian-family baseline for security-critical account, sudo and loader files.
  audit_system_file /etc/passwd root root 644
  audit_system_file /etc/group root root 644
  audit_system_file /etc/shadow root shadow 640
  audit_system_file /etc/gshadow root shadow 640
  audit_system_file /etc/sudoers root root 440
  audit_system_file /etc/ld.so.preload root root 644
  audit_system_file /etc/ld.so.conf root root 644
  if [[ -d /etc/sudoers.d ]]; then
    while IFS= read -r -d '' f; do audit_system_file "$f" root root 440; done \
      < <(find /etc/sudoers.d -maxdepth 1 -type f -print0 2>/dev/null)
  fi

  # SSH host private keys must be private; public keys and sshd_config are readable.
  for f in /etc/ssh/ssh_host_*_key; do
    [[ -e "$f" ]] || continue
    audit_system_file "$f" root root 600
  done
  for f in /etc/ssh/ssh_host_*_key.pub /etc/ssh/sshd_config; do
    [[ -e "$f" ]] || continue
    audit_system_file "$f" root root 644
  done

  VISUDO_BIN="$(audit_find_command visudo || true)"
  if [[ -n "$VISUDO_BIN" ]]; then
    if [[ "$(id -u)" -eq 0 ]]; then
      if visudo_output="$("$VISUDO_BIN" -c 2>&1)"; then
        audit_pass "sudoers syntax validation passed."
      elif grep -Eiq 'syntax error|parse error|bad permissions' <<< "$visudo_output"; then
        audit_issue "visudo reported a sudoers syntax/permission error: $visudo_output" "Correct the reported file with visudo, keeping an existing administrative session open."
      else
        audit_review "visudo could not complete validation (permission or execution issue): $visudo_output" "Run '$VISUDO_BIN -c' from an authorized administrative session and inspect its output."
      fi
    else
      if visudo_output="$(sudo -n "$VISUDO_BIN" -c 2>&1)"; then
        audit_pass "sudoers syntax validation passed."
      elif grep -Eiq 'syntax error|parse error|bad permissions' <<< "$visudo_output"; then
        audit_issue "visudo reported a sudoers syntax/permission error: $visudo_output" "Correct the reported file with sudo visudo, keeping an administrative session open."
      else
        audit_review "sudoers validation could not run non-interactively: $visudo_output" "Run 'sudo $VISUDO_BIN -c' from an authorized administrative session."
      fi
    fi
  else
    audit_review "visudo is unavailable; sudoers syntax was not checked." "Install the distribution's sudo package if sudo policy validation is required."
  fi

  groups=" $(id -nG 2>/dev/null || true) "
  # Docker group is a risk only when it actually grants access to a rootful
  # daemon socket. The socket is checked below; group membership alone is not
  # treated as proof that a live root daemon is reachable.
  if [[ "$groups" == *" docker "* ]]; then
    if [[ -S /run/docker.sock || -S /var/run/docker.sock ]]; then
      audit_info "Account is in docker group; effective access is evaluated against the live socket below."
    else
      audit_review "Account is in docker group, but no standard Docker socket is currently present." \
        "Verify whether a rootful Docker daemon uses a custom socket; remove membership if it is not required."
    fi
  else
    audit_pass "Current account is not in the docker group."
  fi

  if [[ "$groups" == *" lxd "* ]]; then
    audit_issue "Current account belongs to lxd; access to a privileged LXD daemon can provide host-level control." \
      "Remove unnecessary membership or verify that the daemon is deliberately configured for restricted, unprivileged use."
  else audit_pass "Current account is not in the lxd group."; fi
  if [[ "$groups" == *" disk "* ]]; then
    audit_issue "Current account belongs to disk; raw block-device access may expose or modify sensitive host data." \
      "Remove unnecessary disk-group membership and use narrowly scoped storage permissions."
  else audit_pass "Current account is not in the disk group."; fi

  # Check known Docker/Podman sockets. Canonical paths avoid duplicate reports
  # caused by /var/run -> /run symlinks.
  for f in /run/docker.sock /var/run/docker.sock /run/podman/podman.sock "/run/user/$(id -u)/podman/podman.sock"; do
    [[ -S "$f" ]] || continue
    path="$(readlink -f -- "$f" 2>/dev/null || printf '%s' "$f")"
    [[ -n "${seen_socket[$path]:-}" ]] && continue
    seen_socket[$path]=1; socket_seen=1
    audit_socket "$f" || true
  done
  if (( socket_seen == 0 )); then
    audit_info "No standard Docker/Podman sockets were found at the inspected paths. Custom socket paths are not covered."
  fi

  if command -v sudo >/dev/null 2>&1; then
    if sudo_output="$(sudo -n -l 2>&1)"; then
      if grep -q 'NOPASSWD' <<< "$sudo_output"; then
        audit_review "A visible sudo rule grants one or more commands without a password." "Review 'sudo -l'; remove broad NOPASSWD rules and narrowly scope any required exception."
      else
        audit_pass "No NOPASSWD rule was visible in the non-interactive sudo listing."
      fi
    else
      audit_review "Sudo privileges could not be listed without an interactive prompt." "Review 'sudo -l' manually from the account's normal session."
    fi
  fi

  if [[ ! -d "$audit_home" ]]; then
    audit_review "The account home directory is missing or inaccessible: $audit_home." "Verify the passwd home path and mount availability; home permissions could not be audited."
  else
    owner="$(audit_owner "$audit_home" || printf unknown)"
    mode="$(audit_mode "$audit_home" || printf unknown)"
    if [[ "$owner" == unknown || "$mode" == unknown ]]; then
      audit_review "Home directory ownership/permissions could not be read: $audit_home." "Rerun with sufficient read access and verify the home mount."
    elif [[ "$owner" != "$(id -un)" ]]; then
      audit_issue "Home directory is not owned by the current account (owner=$owner)." "Verify the intended account/home mapping and restore correct ownership only after checking mounted/shared-home policy."
    elif (( (8#$mode & 0022) != 0 )); then
      audit_issue "Home directory is writable by group/others (mode=$mode)." "Remove unintended group/other write access after reviewing shared-home requirements."
    else audit_pass "Home directory ownership and write permissions are restrictive (owner=$owner, mode=$mode)."; fi
  fi

  # These are managed by the installer and should be private (0600). A
  # group-writable file under a private 0700 home is not a demonstrated
  # cross-account exploit, so report REVIEW rather than HIGH RISK.
  for f in "$audit_home/.zshrc" "$audit_home/.p10k.zsh"; do
    [[ -e "$f" || -L "$f" ]] || continue
    if [[ -L "$f" ]]; then
      audit_issue "Managed Zsh startup file is a symlink: $f." "Replace the symlink with a trusted regular file owned by the intended account, restore it from a trusted backup, and rerun the audit."
      continue
    fi
    owner="$(audit_owner "$f" || printf unknown)"
    mode="$(audit_mode "$f" || printf unknown)"
    if [[ "$owner" != "$(id -un)" ]]; then
      audit_issue "Managed Zsh file is not owned by the current account: $f (owner=$owner)." "Verify file provenance, then restore ownership to the intended user."
    elif [[ "$mode" != 600 ]]; then
      audit_review "Managed Zsh file is not private mode 0600: $f (current mode=$mode)." "Run: bash '$0' --fix-permissions, review the proposed changes, and approve to secure managed Zsh files and allowlisted system files."
    else audit_pass "Managed Zsh file is owned by the current user and private (0600): $f."; fi
  done

  for f in "$audit_home/.zshenv" "$audit_home/.zprofile" "$audit_home/.bashrc" "$audit_home/.profile"; do
    [[ -e "$f" || -L "$f" ]] || continue
    if [[ -L "$f" ]]; then
      audit_issue "Shell startup file is a symlink: $f." "Inspect the target and replace it with a trusted regular file owned by the intended account."
      continue
    fi
    owner="$(audit_owner "$f" || printf unknown)"
    mode="$(audit_mode "$f" || printf unknown)"
    if [[ "$owner" != "$(id -un)" ]]; then
      audit_review "Shell startup file has unexpected ownership: $f (owner=$owner)." "Inspect its provenance and ensure only the intended account can modify it."
    elif audit_has_group_other_write "$f"; then
      if audit_parent_access "$f"; then local_access=0; else local_access=$?; fi
      if (( local_access == 0 )); then
        audit_issue "Shell startup file is writable by group/others and its parent path is traversable: $f (mode=$mode)." "Remove unintended group/other write bits after reviewing the intended sharing model."
      elif (( local_access == 2 )); then
        audit_review "Shell startup file has group/other write bits but parent ACLs prevent a definitive reachability decision: $f." "Inspect ACLs with getfacl and restrict access if not intentional."
      else
        audit_pass "Shell startup file has extra mode bits but is shielded by a private parent directory: $f."
      fi
    else audit_pass "Shell startup file ownership/write permissions look safe: $f."; fi
  done

  # Deduplicate PATH entries. A writable directory is only HIGH RISK when
  # another account can traverse the complete parent path; otherwise REVIEW.
  IFS=: read -r -a path_items <<< "${PATH:-}"
  for p in "${path_items[@]}"; do
    [[ -n "$p" && -d "$p" ]] || continue
    path="$(readlink -f -- "$p" 2>/dev/null || printf '%s' "$p")"
    [[ -n "${seen_path[$path]:-}" ]] && continue
    seen_path[$path]=1
    if audit_has_group_other_write "$p"; then
      if audit_parent_access "$p"; then local_access=0; else local_access=$?; fi
      if (( local_access == 0 )); then
        audit_issue "PATH directory is group/other-writable and traversable by other accounts: $p." \
          "Restrict write access to trusted administrators; writable PATH entries can enable command hijacking."
      elif (( local_access == 2 )); then
        audit_review "PATH directory is group/other-writable, but ACLs make cross-account reachability uncertain: $p." \
          "Inspect each parent ACL with getfacl; do not assume the directory is exposed."
      else
        audit_pass "Writable PATH directory is protected by a private parent directory: $p."
      fi
      found=1
    fi
  done
  (( found != 0 )) || audit_pass "No exposed group/other-writable PATH directories were found (duplicate PATH entries ignored)."

  # Scan all matching directories without head(1), avoiding SIGPIPE under
  # pipefail. A bounded output count is deliberately not used: incomplete scans
  # must not be reported as complete.
  for p in /etc /usr/local /opt /var/spool /home /tmp /var/tmp; do
    [[ -d "$p" ]] || continue
    while IFS= read -r -d '' f; do
      mode="$(audit_mode "$f" || printf unknown)"
      [[ "$mode" != unknown ]] || continue
      if (( (8#$mode & 0002) != 0 && (8#$mode & 01000) == 0 )); then
        if audit_parent_access "$f"; then local_access=0; else local_access=$?; fi
        if (( local_access == 0 )); then
          audit_issue "World-writable directory without sticky bit is reachable by other accounts: $f." "Review required access and remove world-write permission unless explicitly justified."
        elif (( local_access == 2 )); then
          audit_review "World-writable directory has ACLs that prevent a definitive reachability decision: $f." "Inspect parent ACLs and directory ACLs with getfacl."
        fi
      fi
    done < <(find "$p" -xdev -type d -perm -0002 ! -perm -1000 -print0 2>/dev/null)
  done

  # SUID/SGID scans: no find|head pipeline, so no SIGPIPE/duplicate ERR trap.
  while IFS= read -r -d '' f; do
    owner="$(audit_owner "$f" || printf unknown)"
    mode="$(audit_mode "$f" || printf unknown)"
    if [[ "$owner" != root ]]; then
      audit_review "SUID executable is owned by a non-root account: $f (owner=$owner, mode=$mode)." "Verify package ownership and whether the SUID bit is intentional; do not remove it blindly."
    elif audit_has_group_other_write "$f"; then
      audit_issue "Root-owned SUID executable is writable by group/others: $f (mode=$mode)." "Verify package integrity and restore vendor permissions after confirming the expected mode."
    fi
  done < <(find /usr/bin /usr/sbin /bin /sbin /usr/local/bin /usr/local/sbin -xdev -type f -perm -4000 -print0 2>/dev/null)
  audit_info "SUID scan completed in standard executable directories; custom locations are not included."

  while IFS= read -r -d '' f; do
    owner="$(audit_owner "$f" || printf unknown)"
    group="$(audit_group "$f" || printf unknown)"
    mode="$(audit_mode "$f" || printf unknown)"
    if [[ "$group" == root ]] && audit_has_group_other_write "$f"; then
      audit_issue "Root-group SGID executable is writable by group/others: $f (owner=$owner, mode=$mode)." "Verify package integrity and restore vendor permissions only after confirming the expected mode."
    elif [[ "$owner" != root && "$group" == root ]]; then
      audit_review "SGID executable grants root group privileges: $f (owner=$owner, mode=$mode)." "Confirm it is required and package-managed; remove SGID only if the vendor configuration does not require it."
    fi
  done < <(find /usr/bin /usr/sbin /bin /sbin /usr/local/bin /usr/local/sbin -xdev -type f -perm -2000 -print0 2>/dev/null)
  audit_info "SGID scan completed in standard executable directories; custom locations are not included."

  GETCAP_BIN="$(audit_find_command getcap || true)"
  if [[ -n "$GETCAP_BIN" ]]; then
    while IFS= read -r line; do
      [[ -n "$line" ]] || continue
      cap_found=1
      audit_review "Linux file capability found: $line" "Compare with the owning package's vendor defaults; remove only capabilities proven unnecessary."
    done < <("$GETCAP_BIN" -r /usr/bin /usr/sbin /bin /sbin /usr/local/bin 2>/dev/null)
    (( cap_found != 0 )) || audit_pass "No file capabilities were reported in the inspected executable directories."
  else
    audit_review "getcap is unavailable; file capabilities were not inspected." "Install libcap2-bin (or the distribution equivalent) and rerun the audit."
  fi

  for p in /etc/cron.d /etc/cron.daily /etc/cron.hourly /etc/cron.weekly /etc/cron.monthly /var/spool/cron /etc/systemd/system /usr/lib/systemd/system /lib/systemd/system /etc/profile.d /etc/pam.d /etc/ld.so.conf.d; do
    [[ -d "$p" ]] || continue
    while IFS= read -r -d '' f; do
      owner="$(audit_owner "$f" || printf unknown)"
      group="$(audit_group "$f" || printf unknown)"
      mode="$(audit_mode "$f" || printf unknown)"
      # Debian-family per-user crontabs are intentionally owned by their
      # account, group crontab, and mode 0600. Treat that vendor layout as
      # valid instead of incorrectly flagging every user's crontab as HIGH.
      if [[ "$p" == /var/spool/cron ]]; then
        local cron_user="${f##*/}"
        if getent passwd "$cron_user" >/dev/null 2>&1 &&
           [[ "$owner" == "$cron_user" && "$group" == crontab && "$mode" == 600 ]]; then
          continue
        fi
      fi
      if [[ "$owner" != root ]] || audit_has_group_other_write "$f"; then
        audit_issue "Privileged startup/scheduled-task file has unexpected owner or write permissions: $f (owner=$owner, group=$group, mode=$mode)." "Verify package/vendor ownership and remove unintended group/other write access after inspecting the file."
      fi
    done < <(find "$p" -xdev -type f -print0 2>/dev/null)
  done

  printf '\n%s-------------------- AUDIT SUMMARY --------------------%s\n' "$BLUE" "$RESET"
  printf 'Checks reported: %s\n' "$AUDIT_CHECKS"
  printf '%sHigh-risk findings: %s%s\n' "$RED" "$AUDIT_ISSUES" "$RESET"
  printf '%sReview items: %s%s\n' "$YELLOW" "$AUDIT_WARNINGS" "$RESET"
  audit_info "Read-only audit completed. No remediation was applied."
  audit_info "Limitations: SUID/SGID scans cover standard executable directories; custom executable paths and custom container socket paths are not covered."
  audit_info "This is a configuration audit, not a CVE scanner, exploit test, or guarantee that the host is vulnerability-free."
  printf '%s-------------------------------------------------------%s\n\n' "$BLUE" "$RESET"
  trap on_error ERR
  return 0
}


# ----------------------------------------------
# Explicit, allowlisted permission remediation.
# This intentionally does NOT "chmod -R" system trees, alter SUID/SGID,
# remove file capabilities, change group memberships, or rewrite file contents.
fix_permissions_main() {
  [[ "$EUID" -ne 0 ]] || die "Run --fix-permissions as the target account, not with sudo. The script will request sudo itself."
  command -v sudo >/dev/null 2>&1 || die "sudo is required for system permission remediation."

  printf '\n%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%s SecOps-Zsh | PERMISSION REMEDIATION PLAN%s\n' "$BLUE" "$RESET"
  printf '%s============================================================%s\n' "$BLUE" "$RESET"
  printf '%sThis operation changes only known, allowlisted files after your approval.%s\n' "$YELLOW" "$RESET"
  printf '%sIt does not change file contents, memberships, capabilities, SUID/SGID, or unknown paths.%s\n\n' "$YELLOW" "$RESET"

  local -a system_specs=(
    "/etc/passwd|root|root|644"
    "/etc/group|root|root|644"
    "/etc/shadow|root|shadow|640"
    "/etc/gshadow|root|shadow|640"
    "/etc/sudoers|root|root|440"
    "/etc/ld.so.preload|root|root|644"
    "/etc/ld.so.conf|root|root|644"
  )
  local spec path owner group mode current_owner current_group current_mode
  local changes=0 skipped=0
  # Target = current AND baseline: permissions are only ever removed.
  tighten() { printf '%o' $((8#$1 & 8#$2)); }
  local -a targets=()

  for spec in "${system_specs[@]}"; do
    IFS='|' read -r path owner group mode <<< "$spec"
    [[ -e "$path" || -L "$path" ]] || continue
    if [[ -L "$path" || ! -f "$path" ]]; then
      warn "SKIP unsafe file type (symlink/non-regular): $path"
      ((skipped+=1))
      continue
    fi
    current_owner="$(stat -c '%U' -- "$path" 2>/dev/null || printf unknown)"
    current_group="$(stat -c '%G' -- "$path" 2>/dev/null || printf unknown)"
    current_mode="$(stat -c '%a' -- "$path" 2>/dev/null || printf unknown)"
    [[ "$current_mode" != unknown ]] || { warn "SKIP unreadable: $path"; continue; }
    mode="$(tighten "$current_mode" "$mode")"; spec="$path|$owner|$group|$mode"
    if [[ "$current_owner:$current_group:$current_mode" != "$owner:$group:$mode" ]]; then
      printf '  [FIX] %-28s %s:%s %s  ->  %s:%s %s\n' "$path" "$current_owner" "$current_group" "$current_mode" "$owner" "$group" "$mode"
      targets+=("$spec")
      ((changes+=1))
    fi
  done

  # Sudo include files: safe to normalize only regular, non-symlink files
  # directly inside sudoers.d; visudo validates policy after changes.
  if [[ -d /etc/sudoers.d ]]; then
    while IFS= read -r -d '' path; do
      [[ ! -L "$path" && -f "$path" ]] || { warn "SKIP unsafe sudoers include: $path"; ((skipped+=1)); continue; }
      current_owner="$(stat -c '%U' -- "$path" 2>/dev/null || printf unknown)"
      current_group="$(stat -c '%G' -- "$path" 2>/dev/null || printf unknown)"
      current_mode="$(stat -c '%a' -- "$path" 2>/dev/null || printf unknown)"
      [[ "$current_mode" != unknown ]] || continue
    mode="$(tighten "$current_mode" 440)"
    if [[ "$current_owner:$current_group:$current_mode" != "root:root:$mode" ]]; then
        printf '  [FIX] %-28s %s:%s %s  ->  root:root %s\n' "$path" "$current_owner" "$current_group" "$current_mode" "$mode"
        targets+=("$path|root|root|$mode")
        ((changes+=1))
      fi
    done < <(find /etc/sudoers.d -mindepth 1 -maxdepth 1 \( -type f -o -type l \) -print0 2>/dev/null)
  fi

  # SSH host keys/config: known vendor defaults only; refuse symlinks.
  for path in /etc/ssh/ssh_host_*_key; do
    [[ -e "$path" || -L "$path" ]] || continue
    if [[ -L "$path" || ! -f "$path" ]]; then warn "SKIP unsafe SSH key path: $path"; ((skipped+=1)); continue; fi
    current_owner="$(stat -c '%U' -- "$path" 2>/dev/null || printf unknown)"
    current_group="$(stat -c '%G' -- "$path" 2>/dev/null || printf unknown)"
    current_mode="$(stat -c '%a' -- "$path" 2>/dev/null || printf unknown)"
    [[ "$current_mode" != unknown ]] || continue
    mode="$(tighten "$current_mode" 600)"
    if [[ "$current_owner:$current_group:$current_mode" != "root:root:$mode" ]]; then
      printf '  [FIX] %-28s %s:%s %s  ->  root:root %s\n' "$path" "$current_owner" "$current_group" "$current_mode" "$mode"
      targets+=("$path|root|root|$mode"); ((changes+=1))
    fi
  done
  for path in /etc/ssh/ssh_host_*_key.pub /etc/ssh/sshd_config; do
    [[ -e "$path" || -L "$path" ]] || continue
    if [[ -L "$path" || ! -f "$path" ]]; then warn "SKIP unsafe SSH config path: $path"; ((skipped+=1)); continue; fi
    current_owner="$(stat -c '%U' -- "$path" 2>/dev/null || printf unknown)"
    current_group="$(stat -c '%G' -- "$path" 2>/dev/null || printf unknown)"
    current_mode="$(stat -c '%a' -- "$path" 2>/dev/null || printf unknown)"
    [[ "$current_mode" != unknown ]] || continue
    mode="$(tighten "$current_mode" 644)"
    if [[ "$current_owner:$current_group:$current_mode" != "root:root:$mode" ]]; then
      printf '  [FIX] %-28s %s:%s %s  ->  root:root %s\n' "$path" "$current_owner" "$current_group" "$current_mode" "$mode"
      targets+=("$path|root|root|$mode"); ((changes+=1))
    fi
  done

  # SecOps-Zsh-owned config files are handled separately as the current user.
  local managed_file
  for managed_file in "$ZSHRC" "$P10K"; do
    [[ -e "$managed_file" || -L "$managed_file" ]] || continue
    if [[ -L "$managed_file" || ! -f "$managed_file" ]]; then
      warn "SKIP unsafe managed config path: $managed_file"; ((skipped+=1)); continue
    fi
    if [[ "$(stat -c '%u' -- "$managed_file")" != "$(id -u)" ]]; then
      warn "SKIP managed config not owned by current user: $managed_file"; ((skipped+=1)); continue
    fi
    if [[ "$(stat -c '%a' -- "$managed_file")" != "600" ]]; then
      printf '  [FIX] %-28s current-user mode -> 600 (backup first)\n' "$managed_file"
      ((changes+=1))
    fi
  done

  if (( changes == 0 )); then
    log "No allowlisted permission changes are required."
    (( skipped > 0 )) && warn "$skipped path(s) were skipped for safety; inspect them manually."
    return 0
  fi

  printf '\nPlanned changes: %s | Skipped unsafe paths: %s\n' "$changes" "$skipped"
  printf 'Apply these permission/ownership corrections? [y/N] '
  local answer
  read -r answer
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]] || { log "No changes applied."; return 0; }

  sudo -v
  local failed=0
  for spec in "${targets[@]}"; do
    IFS='|' read -r path owner group mode <<< "$spec"
    # Recheck immediately before privileged operation to avoid following a
    # path that changed into a symlink after the preview.
    if ! sudo test -f "$path" || sudo test -L "$path"; then
      warn "Refusing changed/unsafe path at apply time: $path"
      failed=1
      continue
    fi
    if ! sudo chown "$owner:$group" -- "$path" || ! sudo chmod "$mode" -- "$path"; then
      warn "Failed to remediate: $path"
      failed=1
    else
      log "Repaired $path -> $owner:$group $mode"
    fi
  done

  # Apply user-owned Zsh config changes with private backups.
  for managed_file in "$ZSHRC" "$P10K"; do
    [[ -f "$managed_file" && ! -L "$managed_file" ]] || continue
    [[ "$(stat -c '%u' -- "$managed_file")" == "$(id -u)" ]] || continue
    if [[ "$(stat -c '%a' -- "$managed_file")" != "600" ]]; then
      cp -a -- "$managed_file" "${managed_file}.backup-${STAMP}"
      chmod 600 -- "${managed_file}.backup-${STAMP}" "$managed_file"
      log "Secured $managed_file; backup: ${managed_file}.backup-${STAMP}"
    fi
  done

  local visudo_bin
  visudo_bin="$(audit_find_command visudo || true)"
  if [[ -n "$visudo_bin" ]]; then
    if ! sudo "$visudo_bin" -c; then
      warn "visudo validation failed. Keep the current admin session open and inspect sudoers before further changes."
      failed=1
    fi
  fi

  if (( failed == 0 )); then
    log "Remediation pass completed. Run '$0 --audit' to verify."
  else
    warn "Remediation completed with errors. Review messages, then run '$0 --audit'."
    return 1
  fi
}

package_audit_main() {
  AUDIT_ISSUES=0; AUDIT_WARNINGS=0; AUDIT_CHECKS=0
  [[ "$EUID" -ne 0 ]] || die "Run --audit-packages as the target account, not with sudo."
  printf '\n============================================================\n'
  printf ' SecOps-Zsh | INSTALLED PACKAGE SECURITY AND UPDATE AUDIT\n'
  printf '============================================================\n'
  printf 'Account: %s | Host: %s | Time: %s\n\n' \
    "$(id -un)" "$(hostname 2>/dev/null || printf unknown)" "$(date '+%d-%m-%Y %H:%M:%S')"

  command -v dpkg >/dev/null 2>&1 || die "dpkg is required for package auditing."
  command -v apt >/dev/null 2>&1 || die "apt is required for package auditing."

  local installed upgradable suspicious_source=0 apt_query_failed=0 apt_output apt_rc
  installed="$(dpkg-query -W -f '${binary:Package}\n' 2>/dev/null | wc -l)"
  if apt_output="$(apt list --upgradable 2>/dev/null)"; then
    upgradable="$(printf '%s\n' "$apt_output" | awk 'NR>1 && $1 != "" {count++} END {print count+0}')"
  else
    apt_rc=$?
    upgradable="unknown"
    apt_query_failed=1
    AUDIT_WARNINGS=$((AUDIT_WARNINGS + 1))
    printf '%s[REVIEW]%s APT could not complete the upgradable-package query (exit=%s).%s\n' "$YELLOW" "$RESET" "$apt_rc" "$RESET"
    printf '%s         Suggested action: Refresh with sudo apt-get update and verify repository configuration.%s\n' "$RED_SOFT" "$RESET"
  fi
  printf 'Installed dpkg packages: %s\n' "$installed"
  printf 'Upgradable packages: %s\n\n' "$upgradable"

  if (( apt_query_failed == 1)); then
    audit_info "The package upgrade count is unknown because APT could not complete the query."
  elif (( upgradable > 0)); then
    audit_review "System package updates are available." "Run 'bash SecOps-Zsh.sh --update' and review the update preview before applying changes."
    apt list --upgradable 2>/dev/null | sed -n '1,60p'
  else
    audit_pass "No package upgrades are reported by apt."
  fi

  if command -v debsums >/dev/null 2>&1; then
    printf '\nPackage file-integrity verification (debsums):\n'
    local debsums_output
    if debsums_output="$(debsums -c 2>&1)"; then
      audit_pass "Debsums verification reported no altered installed package files."
    else
      AUDIT_WARNINGS=$((AUDIT_WARNINGS + 1))
      printf '%s[REVIEW]%s debsums reported package-file differences or unreadable files.%s\n' "$YELLOW" "$RESET" "$RESET"
      printf '%s         Suggested action: Inspect the exact package ownership and verify why each file differs before replacing it.%s\n' "$RED_SOFT" "$RESET"
      printf '%s\n' "$debsums_output" | sed -n '1,80p'
    fi
  else
    audit_info "debsums is not installed; package-file integrity verification was not performed."
  fi

  local package_os_id=unknown debsecan_output
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    package_os_id="${ID:-unknown}"
  fi
  if [[ "$package_os_id" == debian ]] && command -v debsecan >/dev/null 2>&1; then
    printf '\nDebian Security Tracker vulnerability results:\n'
    if debsecan_output="$(debsecan --format detail 2>&1)"; then
      if [[ -n "$debsecan_output" ]]; then
        audit_review "Debsecan returned Debian Security Tracker results. Review each CVE and package status below; this is not a complete security guarantee." "Check fixed package versions with apt-cache policy and apply verified security updates via --update."
        printf '%s\n' "$debsecan_output" | sed -n '1,100p'
      else
        audit_info "Debsecan returned no advisory text. This does not guarantee that the host is vulnerability-free."
      fi
    else
      AUDIT_WARNINGS=$((AUDIT_WARNINGS + 1))
      printf '%s[REVIEW]%s Debsecan could not complete its advisory query.%s\n' "$YELLOW" "$RESET" "$RESET"
      printf '%s\n' "$debsecan_output" | sed -n '1,60p'
    fi
  else
    audit_info "Debian CVE matching was not run (requires Debian and debsecan). Other distributions need their vendor-specific security advisory tooling."
  fi

  local source source_redacted
  printf '\nAPT source transport review:\n'
  while IFS= read -r source; do
    [[ -n "$source" ]] || continue
    if grep -Eiq '^[[:space:]]*(deb|deb-src|types:)[[:space:]]+[^#]*http://' <<< "$source" ||
       grep -Eiq '^[[:space:]]*URIs:[[:space:]]+[^#]*http://' <<< "$source"; then
      suspicious_source=1
      source_redacted="$(sed -E 's#(https?://)[^/@[:space:]]+(:[^/@[:space:]]*)?@#\1[REDACTED]@#Ig' <<< "$source")"
      audit_review "APT source uses plaintext HTTP: $source_redacted. APT package signatures still provide integrity verification, but repository metadata is exposed in transit." "Prefer the vendor HTTPS repository when available and keep distribution signing-key verification enabled."
    fi
  done < <({ cat /etc/apt/sources.list 2>/dev/null || true; find /etc/apt/sources.list.d -maxdepth 1 -type f -print0 2>/dev/null | xargs -0 -r cat 2>/dev/null || true; })
  if (( suspicious_source == 0)); then
    audit_pass "No plaintext HTTP APT source was found in the reviewed source files."
  fi

  local suid_count=0 cap_count=0
  while IFS= read -r -d '' _; do suid_count=$((suid_count + 1)); done \
    < <(find /usr/bin /usr/sbin /bin /sbin -xdev -type f -perm /6000 -print0 2>/dev/null)
  if command -v getcap >/dev/null 2>&1; then
    cap_count="$(getcap -r /usr/bin /usr/sbin /bin /sbin 2>/dev/null | wc -l)"
  fi
  audit_info "Standard executable directories contain $suid_count SUID/SGID file(s); $cap_count file(s) have Linux capabilities."
  audit_info "This package audit reports available vendor advisories when supported, plus update and package-integrity signals. It cannot prove that a package or host is vulnerability-free."

  printf '\nPackage audit summary: high-risk=%s review=%s checks=%s\n' \
    "$AUDIT_ISSUES" "$AUDIT_WARNINGS" "$AUDIT_CHECKS"
  printf 'No package changes or upgrades were applied.\n'
}

update_components_main() {
  [[ "$EUID" -ne 0 ]] || die "Run --update as the target account, not with sudo."
  command -v sudo >/dev/null 2>&1 || die "sudo is required for component updates."
  command -v apt-get >/dev/null 2>&1 || die "APT is required for component updates."

  printf '\n============================================================\n'
  printf ' SecOps-Zsh | COMPONENT UPDATE\n'
  printf '============================================================\n'
  printf 'This operation previews and optionally applies:\n'
  printf '  1. APT package index refresh and package upgrades\n'
  printf '  2. reapply reviewed pinned versions of Ruff and Pytest, if already installed\n\n'
  printf 'Pinned Oh My Zsh, Powerlevel10k, and Zsh plugin checkouts are intentionally\n'
  printf 'not silently replaced; install a newly reviewed SecOps-Zsh release to change pins.\n'

  sudo -v
  printf '\nRefreshing APT package indexes...\n'
  sudo apt-get update

  printf '\nAPT upgrade preview:\n'
  apt-get --simulate --with-new-pkgs upgrade

  printf '\nApply the displayed APT upgrades and reapply the reviewed pipx pins? [y/N] '
  local answer
  read -r answer
  [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]] || { log "No updates applied."; return 0; }

  sudo apt-get upgrade --with-new-pkgs -y

  if command -v pipx >/dev/null 2>&1; then
    local app_spec app version
    for app_spec in "ruff:0.17.8" "pytest:9.2.0"; do
      app="${app_spec%%:*}"
      version="${app_spec#*:}"
      if pipx list --json 2>/dev/null | python3 -c \
        'import json,sys; data=json.load(sys.stdin); sys.exit(0 if sys.argv[1] in data.get("venvs", {}) else 1)' "$app"; then
        pipx install --force "$app==$version" || warn "Could not install reviewed $app version $version."
      else
        warn "pipx component is not installed and was not added: $app"
      fi
    done
  else
    warn "pipx is unavailable; Ruff and Pytest were not upgraded."
  fi

  printf '\nUpdate pass completed. Run with --audit-packages and --audit afterward.\n'
}

WITH_ROOT=0
if [[ "${1:-}" == "--with-root" ]]; then WITH_ROOT=1; shift; fi

if [[ "${1:-}" == "--audit" ]]; then
  [[ "$#" -eq 1 ]] || die "Usage: $0 [--audit|--audit-packages|--fix-permissions|--update]"
  audit_main
  exit 0
elif [[ "${1:-}" == "--audit-packages" ]]; then
  [[ "$#" -eq 1 ]] || die "Usage: $0 --audit-packages"
  package_audit_main
  exit $?
elif [[ "${1:-}" == "--update" ]]; then
  [[ "$#" -eq 1 ]] || die "Usage: $0 --update"
  update_components_main
  exit $?
elif [[ "${1:-}" == "--fix-permissions" || "${1:-}" == "--fix-permission" ]]; then
  [[ "$#" -eq 1 ]] || die "Usage: $0 --fix-permissions"
  fix_permissions_main
  exit $?
elif [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
  printf 'Usage: %s [--audit|--audit-packages|--fix-permissions|--update]\n' "$0"
  printf '  no option       Install/configure SecOps-Zsh, then run the local security audit.\n'
  printf '  --with-root     Install and also configure the root account (off by default).\n'
  printf '  --audit         Run only the read-only local security audit; no installation or changes.\n'
  printf '  --audit-packages Read-only installed-package update and integrity audit.\n'
  printf '  --fix-permissions (or --fix-permission) Preview and optionally repair allowlisted risky system/config file permissions and secure managed Zsh configs.\n'
  printf '  --update        Preview APT upgrades and reapply reviewed pins for installed pipx components.\n'
  exit 0
elif [[ "$#" -gt 0 ]]; then
  die "Unknown option: $1 (use --help)"
fi

[[ "$EUID" -ne 0 ]] || die "Do not run as root. Run as the account that will use Zsh."
command -v sudo >/dev/null 2>&1 || die "sudo is required for package installation and chsh."
command -v apt-get >/dev/null 2>&1 || die "This installer supports APT-based systems only."
command -v python3 >/dev/null 2>&1 || die "Python 3 is required to safely merge Wave JSON settings."
[[ -r /etc/os-release ]] || die "Cannot identify the operating system."
# shellcheck disable=SC1091
. /etc/os-release

OS_ID="${ID:-unknown}"
OS_VERSION="${VERSION_ID:-unknown}"
case "$OS_ID" in
  parrot|kali|debian|ubuntu) ;;
  *)
    case " ${ID_LIKE:-} " in
      *" debian "*) warn "Debian-derived OS '$OS_ID' detected; support is best-effort, not officially tested." ;;
      *) die "Unsupported OS: ${PRETTY_NAME:-$OS_ID}. Supported: Parrot OS, Kali Linux, Debian, Ubuntu." ;;
    esac
    ;;
esac

log "OS: ${PRETTY_NAME:-$OS_ID $OS_VERSION}"
log "Target account: $TARGET_USER"
log "Home: $HOME_DIR"

# Refuse suspicious home paths and make sure sudo is usable before changing anything.
[[ -d "$HOME_DIR" && -w "$HOME_DIR" ]] || die "Home directory is missing or not writable."
sudo -v

# Back up files this installer manages. Existing user configuration is preserved
# in timestamped backups before the deterministic .zshrc and P10k config are written.
backup_file() {
  local file="$1"
  if [[ -L "$file" ]]; then
    die "Refusing to replace a symlink used as a managed config file: $file"
  fi
  if [[ -e "$file" ]]; then
    [[ -f "$file" ]] || die "Expected a regular file but found another file type: $file"
    cp -a -- "$file" "${file}.backup-${STAMP}"
    chmod 600 -- "${file}.backup-${STAMP}"
    log "Private backup created: ${file}.backup-${STAMP}"
  fi
}
backup_file "$ZSHRC"
backup_file "$P10K"

if [[ -d "$OMZ_DIR/.git" ]] && command -v git >/dev/null 2>&1; then
  [[ "$(git -C "$OMZ_DIR" rev-parse HEAD)" == "$OMZ_COMMIT" ]] \
    || die "Existing Oh My Zsh is not at the approved commit. Nothing was changed by APT."
fi
export DEBIAN_FRONTEND=noninteractive
log "Refreshing APT package indexes..."
sudo apt-get update

# Resolve package names against the active APT repositories. Debian-family
# distributions sometimes rename transitional/virtual packages (for example,
# dnsutils -> bind9-dnsutils). Required logical tools may have alternatives.
apt_candidate() {
  local package="$1"
  apt-cache policy "$package" 2>/dev/null |
    awk '/Candidate:/ {candidate=$2} END {if (candidate != "") print candidate}'
}

resolve_required() {
  local logical="$1"
  shift
  local candidate package
  for package in "$@"; do
    candidate="$(apt_candidate "$package")"
    if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
      printf '%s\n' "$package"
      return 0
    fi
  done
  die "Required component '$logical' is unavailable. Tried: $*"
}

resolve_optional() {
  local logical="$1"
  shift
  local candidate package
  for package in "$@"; do
    candidate="$(apt_candidate "$package")"
    if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
      printf '%s\n' "$package"
      return 0
    fi
  done
  warn "Optional component '$logical' unavailable; skipped (tried: $*)."
  return 1
}

CORE_LOGICAL_PACKAGES=(
  "zsh:zsh"
  "git:git"
  "curl:curl"
  "CA certificates:ca-certificates"
  "Python 3:python3"
  "Python venv:python3-venv"
  "passwd/chsh:passwd"
  "tmux:tmux"
  "Nmap:nmap"
  "Netcat:netcat-openbsd netcat-traditional"
  "tcpdump:tcpdump"
  "DNS tools:dnsutils bind9-dnsutils"
  "whois:whois"
  "traceroute:traceroute"
  "iproute2:iproute2"
  "ping:iputils-ping"
  "OpenSSL:openssl"
)

PACKAGES=()
for item in "${CORE_LOGICAL_PACKAGES[@]}"; do
  logical="${item%%:*}"
  candidates="${item#*:}"
  # Intentional word splitting: candidates is a space-separated list of package names.
  # shellcheck disable=SC2086
  selected="$(resolve_required "$logical" $candidates)"
  PACKAGES+=("$selected")
done

# Prefer btop; fall back to htop when the repository does not provide btop.
PROCESS_MONITOR="$(resolve_optional "process monitor" btop htop || true)"
[[ -n "$PROCESS_MONITOR" ]] || die "Neither btop nor htop is available."
PACKAGES+=("$PROCESS_MONITOR")

OPTIONAL_LOGICAL_PACKAGES=(
  "wget:wget"
  "fzf:fzf"
  "zoxide:zoxide"
  "ripgrep:ripgrep"
  "jq:jq"
  "file:file"
  "binutils:binutils"
  "xxd:xxd"
  "Python pip:python3-pip"
  "pipx:pipx"
  "GCC:gcc"
  "G++:g++"
  "make:make"
  "build tools:build-essential"
  "GDB:gdb"
  "Node.js:nodejs"
  "npm:npm"
  "Go:golang-go"
  "ShellCheck:shellcheck"
  "shfmt:shfmt"
  "tree:tree"
  "unzip:unzip"
  "zip:zip"
  "less:less"
  "man-db:man-db"
  "ARP scan:arp-scan"
  "SMB client:smbclient"
  "LDAP utilities:ldap-utils"
  "POSIX ACL inspection:acl"
  "Linux capabilities inspection:libcap2-bin"
  "Package file integrity checker:debsums"
)

for item in "${OPTIONAL_LOGICAL_PACKAGES[@]}"; do
  # Keep an existing Node.js (e.g. NodeSource); distro npm conflicts with it.
  if [[ "$item" == Node.js:* || "$item" == npm:* ]] && command -v node >/dev/null 2>&1; then continue; fi
  logical="${item%%:*}"
  candidates="${item#*:}"
  # shellcheck disable=SC2086
  selected="$(resolve_optional "$logical" $candidates || true)"
  [[ -z "$selected" ]] || PACKAGES+=("$selected")
done

if [[ "$OS_ID" == debian ]]; then
DEBSECAN_PACKAGE="$(resolve_optional "Debian security tracker scanner" debsecan || true)"
[[ -z "$DEBSECAN_PACKAGE" ]] || PACKAGES+=("$DEBSECAN_PACKAGE")
fi

BAT_PACKAGE="$(resolve_optional "bat file viewer" bat || true)"
[[ -z "$BAT_PACKAGE" ]] || PACKAGES+=("$BAT_PACKAGE")

log "Installing ${#PACKAGES[@]} APT packages..."
sudo apt-get install -y --no-install-recommends "${PACKAGES[@]}"

ZSH_BIN="$(command -v zsh || true)"
[[ -n "$ZSH_BIN" && -x "$ZSH_BIN" ]] || die "Zsh was not installed successfully."
ZSH_BIN="$(readlink -f "$ZSH_BIN")"

# Oh My Zsh: never delete or replace an unknown pre-existing directory.
verify_git_checkout() {
  local destination="$1" expected="$2" label="$3" actual
  [[ -d "$destination/.git" ]] || return 1
  actual="$(git -C "$destination" rev-parse HEAD 2>/dev/null || true)"
  [[ "$actual" == "$expected" ]] || die "$label at $destination is at unapproved commit $actual; expected $expected. It was preserved unchanged."
  git -C "$destination" diff --quiet -- \
    || die "$label at $destination has tracked modifications. It was preserved unchanged."
  git -C "$destination" diff --cached --quiet -- \
    || die "$label at $destination has staged modifications. It was preserved unchanged."
  [[ -z "$(git -C "$destination" ls-files --others --exclude-standard)" ]] \
    || die "$label at $destination has untracked files. It was preserved unchanged."
}

if [[ -f "$OMZ_DIR/oh-my-zsh.sh" ]]; then
  verify_git_checkout "$OMZ_DIR" "$OMZ_COMMIT" "Oh My Zsh"
  log "Oh My Zsh exists at the approved revision."
elif [[ -e "$OMZ_DIR" ]]; then
  if [[ -d "$OMZ_DIR" && -z "$(find "$OMZ_DIR" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
    rmdir "$OMZ_DIR"
  else
    die "$OMZ_DIR exists but is not a valid Oh My Zsh installation. It was not changed."
  fi
fi
if [[ ! -f "$OMZ_DIR/oh-my-zsh.sh" ]]; then
  log "Installing Oh My Zsh..."
  git clone https://github.com/ohmyzsh/ohmyzsh.git "$OMZ_DIR"
  git -C "$OMZ_DIR" checkout --detach "$OMZ_COMMIT"
  verify_git_checkout "$OMZ_DIR" "$OMZ_COMMIT" "Oh My Zsh"
fi

mkdir -p "$CUSTOM_DIR/themes" "$CUSTOM_DIR/plugins" "$HOME_DIR/.local/bin"

clone_plugin() {
  local repo="$1" destination="$2"
  local expected="$3" actual
  if [[ -d "$destination/.git" ]]; then
    actual="$(git -C "$destination" rev-parse HEAD 2>/dev/null || true)"
    [[ "$actual" == "$expected" ]] || die "Existing Git checkout ${destination##*/} is at unapproved commit $actual; expected $expected."
    git -C "$destination" diff --quiet -- \
      || die "Existing Git checkout ${destination##*/} has tracked modifications."
    git -C "$destination" diff --cached --quiet -- \
      || die "Existing Git checkout ${destination##*/} has staged modifications."
    [[ -z "$(git -C "$destination" ls-files --others --exclude-standard)" ]] \
      || die "Existing Git checkout ${destination##*/} has untracked files."
    log "Keeping approved existing Git checkout: ${destination##*/}"
  elif [[ -e "$destination" ]]; then
    die "$destination already exists and is not a Git checkout. It was preserved."
  else
    log "Cloning ${destination##*/}..."
    git clone "$repo" "$destination"
    git -C "$destination" checkout --detach "$expected"
    verify_git_checkout "$destination" "$expected" "${destination##*/}"
  fi
}
clone_plugin https://github.com/romkatv/powerlevel10k.git "$CUSTOM_DIR/themes/powerlevel10k" "$P10K_COMMIT"
clone_plugin https://github.com/zsh-users/zsh-autosuggestions.git "$CUSTOM_DIR/plugins/zsh-autosuggestions" "$ZSH_AUTOSUGGESTIONS_COMMIT"
clone_plugin https://github.com/zsh-users/zsh-syntax-highlighting.git "$CUSTOM_DIR/plugins/zsh-syntax-highlighting" "$ZSH_SYNTAX_HIGHLIGHTING_COMMIT"

if (( WITH_ROOT )); then
# Root receives independent, root-owned copies. Never source the regular
# user's writable Oh My Zsh tree from a privileged shell.
root_verify_git_checkout() {
  local destination="$1" expected="$2" label="$3" actual untracked
  sudo test -d "$destination/.git" || return 1
  actual="$(sudo git -C "$destination" rev-parse HEAD 2>/dev/null || true)"
  [[ "$actual" == "$expected" ]] || die "$label at $destination is at unapproved commit $actual; expected $expected."
  sudo git -C "$destination" diff --quiet -- \
    || die "$label at $destination has tracked modifications."
  sudo git -C "$destination" diff --cached --quiet -- \
    || die "$label at $destination has staged modifications."
  untracked="$(sudo git -C "$destination" ls-files --others --exclude-standard)"
  [[ -z "$untracked" ]] || die "$label at $destination has untracked files."
}

if sudo test -L "$ROOT_OMZ_DIR"; then
  die "Refusing root Oh My Zsh symlink: $ROOT_OMZ_DIR"
elif sudo test -f "$ROOT_OMZ_DIR/oh-my-zsh.sh"; then
  root_verify_git_checkout "$ROOT_OMZ_DIR" "$OMZ_COMMIT" "Root Oh My Zsh"
elif sudo test -e "$ROOT_OMZ_DIR"; then
  die "$ROOT_OMZ_DIR exists but is not a verified Oh My Zsh checkout. It was preserved."
else
  log "Installing an isolated pinned Oh My Zsh copy for root..."
  sudo git clone https://github.com/ohmyzsh/ohmyzsh.git "$ROOT_OMZ_DIR"
  sudo git -C "$ROOT_OMZ_DIR" checkout --detach "$OMZ_COMMIT"
  root_verify_git_checkout "$ROOT_OMZ_DIR" "$OMZ_COMMIT" "Root Oh My Zsh"
fi

for root_dir in "$ROOT_OMZ_DIR/custom" "$ROOT_OMZ_DIR/custom/themes" "$ROOT_OMZ_DIR/custom/plugins"; do
  sudo test ! -L "$root_dir" || die "Refusing root Oh My Zsh symlink: $root_dir"
done
sudo install -d -o root -g root -m 0755 \
  "$ROOT_OMZ_DIR/custom/themes" "$ROOT_OMZ_DIR/custom/plugins"

clone_root_plugin() {
  local repo="$1" destination="$2" expected="$3" actual untracked
  if sudo test -L "$destination"; then
    die "Refusing root plugin symlink: $destination"
  elif sudo test -d "$destination/.git"; then
    actual="$(sudo git -C "$destination" rev-parse HEAD 2>/dev/null || true)"
    [[ "$actual" == "$expected" ]] || die "Root plugin ${destination##*/} is at unapproved commit $actual; expected $expected."
    sudo git -C "$destination" diff --quiet -- \
      || die "Root plugin ${destination##*/} has tracked modifications."
    sudo git -C "$destination" diff --cached --quiet -- \
      || die "Root plugin ${destination##*/} has staged modifications."
    untracked="$(sudo git -C "$destination" ls-files --others --exclude-standard)"
    [[ -z "$untracked" ]] || die "Root plugin ${destination##*/} has untracked files."
  elif sudo test -e "$destination"; then
    die "$destination exists but is not a verified Git checkout. It was preserved."
  else
    log "Installing isolated root plugin ${destination##*/}..."
    sudo git clone "$repo" "$destination"
    sudo git -C "$destination" checkout --detach "$expected"
    root_verify_git_checkout "$destination" "$expected" "${destination##*/}"
  fi
}

clone_root_plugin https://github.com/romkatv/powerlevel10k.git "$ROOT_OMZ_DIR/custom/themes/powerlevel10k" "$P10K_COMMIT"
clone_root_plugin https://github.com/zsh-users/zsh-autosuggestions.git "$ROOT_OMZ_DIR/custom/plugins/zsh-autosuggestions" "$ZSH_AUTOSUGGESTIONS_COMMIT"
clone_root_plugin https://github.com/zsh-users/zsh-syntax-highlighting.git "$ROOT_OMZ_DIR/custom/plugins/zsh-syntax-highlighting" "$ZSH_SYNTAX_HIGHLIGHTING_COMMIT"

fi

# Install Ruff and Pytest only through pipx. Never use sudo pip or modify
# the distribution-managed Python environment (PEP 668 safe).
export PATH="$HOME_DIR/.local/bin:$PATH"
PYTHON_CLI_STATUS="skipped (pipx unavailable)"
if command -v pipx >/dev/null 2>&1; then
  pipx ensurepath >/dev/null 2>&1 || true
  install_or_upgrade_pipx_app() {
    local app="$1"
    local version="$2"
    if pipx list --json 2>/dev/null | python3 -c \
      'import json,sys; data=json.load(sys.stdin); sys.exit(0 if sys.argv[1] in data.get("venvs", {}) else 1)' "$app"; then
      pipx install --force "$app==$version" || warn "Could not pin $app to $version; existing pipx installation was retained."
    else
      pipx install "$app==$version" || warn "Could not install $app==$version through pipx."
    fi
  }
  install_or_upgrade_pipx_app ruff "0.17.8"
  install_or_upgrade_pipx_app pytest "9.2.0"
  PYTHON_CLI_STATUS="pipx-managed (Ruff and Pytest attempted)"
else
  warn "pipx is unavailable. Ruff and Pytest were skipped; system Python was left untouched."
fi

mkdir -p "$PROJECTS_DIR"/{Bash,C,CPP,Go,JavaScript,Pentest-Tools,Python}
if [[ ! -e "$PROJECTS_DIR/Python/.venv" ]]; then
  python3 -m venv "$PROJECTS_DIR/Python/.venv"
fi

P10K_TMP="$(mktemp "$HOME_DIR/.p10k.zsh.tmp.XXXXXX")"
cat > "$P10K_TMP" <<'P10K_CONFIG'
# SecOps-Zsh Powerlevel10k configuration.
typeset -g POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true
typeset -g POWERLEVEL9K_MODE=nerdfont-complete
typeset -g POWERLEVEL9K_PROMPT_ADD_NEWLINE=false
# Custom Powerlevel10k segment: active VPN IP (any tun*/tap*/wg*/ppp*)
prompt_vpn_ip() {
  local iface ip
  while read -r iface ip; do
    if [[ "$iface" == (tun*|tap*|wg*|ppp*) && -n "$ip" ]]; then
      p10k segment -f 45 -t "⇄ ${ip}"
      return
    fi
  done < <(ip -4 -o addr show 2>/dev/null | awk '{split($4,a,"/"); print $2, a[1]}')
}

# Custom Powerlevel10k segment: Public IP (30m cache, hideable via no-public-ip) + smart egress route toward $TARGET
prompt_egress_ip() {
  local cache="$HOME/.cache/secops-pubip" flag="$HOME/.config/secops-no-public-ip" route_out dev pub_ip

  if [[ ! -f "$flag" && "${SECOPS_HIDE_PUBIP:-0}" != "1" ]]; then
    if [[ ! -s "$cache" ]] || [[ -n "$(find "$cache" -mmin +30 2>/dev/null)" ]]; then
      mkdir -p "$HOME/.cache"
      pub_ip="$(curl -4 -fsS --max-time 2 https://api.ipify.org 2>/dev/null || curl -4 -fsS --max-time 2 https://icanhazip.com 2>/dev/null || curl -4 -fsS --max-time 2 https://ifconfig.me 2>/dev/null || true)"
      pub_ip="${pub_ip//[[:space:]]/}"
      if [[ "$pub_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf '%s\n' "$pub_ip" > "$cache"
      fi
    fi
    [[ -s "$cache" ]] && pub_ip="$(<"$cache")"

    if [[ -n "$pub_ip" ]]; then
      p10k segment -f 221 -t "PUB:${pub_ip}"
    fi
  fi

  if [[ -n "${TARGET:-}" && "$TARGET" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    route_out="$(ip -4 route get "$TARGET" 2>/dev/null | head -n1)"
    dev="$(awk '{for(i=1;i<=NF;i++) if($i=="dev") {print $(i+1); exit}}' <<< "$route_out")"
    if [[ -n "$dev" ]]; then
      if [[ "$dev" == (tun*|tap*|wg*|ppp*) ]]; then
        p10k segment -f 45 -t "via:${dev}"
      else
        p10k segment -f 221 -t "via:${dev}"
      fi
    fi
  fi
}

# Custom Powerlevel10k segment: active target set via settarget
prompt_target() {
  if [[ -n "${TARGET:-}" ]]; then
    p10k segment -f 203 -t "◎ ${TARGET}"
  fi
}

typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(os_icon context vpn_ip target dir vcs newline prompt_char)
typeset -g POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(egress_ip status command_execution_time time)

typeset -g POWERLEVEL9K_LEFT_SEGMENT_SEPARATOR=''
typeset -g POWERLEVEL9K_RIGHT_SEGMENT_SEPARATOR=''
typeset -g POWERLEVEL9K_LEFT_SUBSEGMENT_SEPARATOR=''
typeset -g POWERLEVEL9K_RIGHT_SUBSEGMENT_SEPARATOR=''
typeset -g POWERLEVEL9K_ICON_PADDING=none
typeset -g POWERLEVEL9K_WHITESPACE_BETWEEN_LEFT_SEGMENTS=' '
typeset -g POWERLEVEL9K_WHITESPACE_BETWEEN_RIGHT_SEGMENTS=' '
typeset -g POWERLEVEL9K_LEFT_SEGMENT_END_SEPARATOR=''
typeset -g POWERLEVEL9K_RIGHT_SEGMENT_START_SEPARATOR=''
typeset -g POWERLEVEL9K_LEFT_PROMPT_FIRST_SEGMENT_START_SYMBOL=''
typeset -g POWERLEVEL9K_LEFT_PROMPT_LAST_SEGMENT_END_SYMBOL=''
typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_PREFIX='%F{cyan}╭─%f '
typeset -g POWERLEVEL9K_MULTILINE_LAST_PROMPT_PREFIX='%F{green}╰─%f '
typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_SUFFIX=''
typeset -g POWERLEVEL9K_MULTILINE_LAST_PROMPT_SUFFIX=''

# Muted, readable palette (256-color terminal palette).
typeset -g POWERLEVEL9K_BACKGROUND=
typeset -g POWERLEVEL9K_OS_ICON_FOREGROUND=78
typeset -g POWERLEVEL9K_OS_ICON_BACKGROUND=
typeset -g POWERLEVEL9K_CONTEXT_TEMPLATE='%n@%m'
typeset -g POWERLEVEL9K_CONTEXT_BACKGROUND=
# User@host: vivid violet text, bold, with no background block.
typeset -g POWERLEVEL9K_CONTEXT_DEFAULT_FOREGROUND=213
typeset -g POWERLEVEL9K_CONTEXT_DEFAULT_BACKGROUND=
typeset -g POWERLEVEL9K_CONTEXT_DEFAULT_BOLD=true
# Root: strong red text, bold, with no background block.
typeset -g POWERLEVEL9K_CONTEXT_ROOT_FOREGROUND=203
typeset -g POWERLEVEL9K_CONTEXT_ROOT_BACKGROUND=
typeset -g POWERLEVEL9K_CONTEXT_ROOT_BOLD=true
typeset -g POWERLEVEL9K_DIR_FOREGROUND=75
typeset -g POWERLEVEL9K_DIR_BACKGROUND=
typeset -g POWERLEVEL9K_DIR_SHORTEN_LENGTH=3
typeset -g POWERLEVEL9K_DIR_ANCHOR_BOLD=true
typeset -g POWERLEVEL9K_VCS_FOREGROUND=221
typeset -g POWERLEVEL9K_VCS_BACKGROUND=
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_CONTENT='❯'
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_CONTENT='❯'
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_FOREGROUND=78
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_FOREGROUND=203
typeset -g POWERLEVEL9K_PROMPT_CHAR_BACKGROUND=
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_BACKGROUND=
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_BACKGROUND=
typeset -g POWERLEVEL9K_STATUS_OK_FOREGROUND=78
typeset -g POWERLEVEL9K_STATUS_ERROR_FOREGROUND=203
typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_THRESHOLD=2
typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_PRECISION=1
typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_FOREGROUND=221
typeset -g POWERLEVEL9K_TIME_FORMAT='%D{%d-%m-%Y  %H:%M:%S}'
typeset -g POWERLEVEL9K_TIME_FOREGROUND=16
typeset -g POWERLEVEL9K_TIME_BACKGROUND=81
typeset -g POWERLEVEL9K_TIME_BOLD=true
P10K_CONFIG

ZSHRC_TMP="$(mktemp "$HOME_DIR/.zshrc.tmp.XXXXXX")"
cat > "$ZSHRC_TMP" <<'ZSH_CONFIG'
# SecOps-Zsh managed configuration.
export ZSH="$HOME/.oh-my-zsh"
export PATH="$HOME/.local/bin:$PATH"
export HISTFILE="$HOME/.zsh_history"
export HISTSIZE=50000
export SAVEHIST=50000
export EDITOR="${EDITOR:-nano}"
export VISUAL="${VISUAL:-nano}"

POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true
ZSH_THEME="powerlevel10k/powerlevel10k"
plugins=(git zsh-autosuggestions zsh-syntax-highlighting)

setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY AUTO_CD INTERACTIVE_COMMENTS EXTENDED_GLOB

zstyle ':omz:update' mode disabled
source "$ZSH/oh-my-zsh.sh"
[[ -r "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"

if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
fi

if (( $+commands[fzf] )); then
  if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)
  else
    [[ -r /usr/share/doc/fzf/examples/key-bindings.zsh ]] && source /usr/share/doc/fzf/examples/key-bindings.zsh
    [[ -r /usr/share/doc/fzf/examples/completion.zsh ]] && source /usr/share/doc/fzf/examples/completion.zsh
    [[ -r /usr/share/fzf/key-bindings.zsh ]] && source /usr/share/fzf/key-bindings.zsh
    [[ -r /usr/share/fzf/completion.zsh ]] && source /usr/share/fzf/completion.zsh
  fi
fi

if (( $+commands[bat] )); then
  alias bcat='bat --paging=never --style=numbers,changes,header'
elif (( $+commands[batcat] )); then
  alias bat='batcat'
  alias bcat='batcat --paging=never --style=numbers,changes,header'
fi

alias ll='ls -lah --color=auto'
alias la='ls -A --color=auto'
alias l='ls -CF --color=auto'
alias tree='tree -C'
export LESS='-R'
export MANPAGER='less -R'

# Lab session helpers: keep evidence and commands separated by target.
lab-start() {
  if [[ -z "${1:-}" ]]; then
    printf 'Usage: lab-start <target-name>\n'
    return 2
  fi
  local valid_re='^[[:alnum:]._-]+$'
  if [[ ! "$1" =~ $valid_re || "$1" == "." || "$1" == ".." ]]; then
    printf 'Target names may contain only letters, digits, dots, underscores and hyphens.\n'
    return 2
  fi
  local target="$1"
  local session_dir="$HOME/Projects/Pentest-Tools/sessions/$target"
  local started="$(date '+%Y-%m-%d %H:%M:%S')"
  [[ -n "${LAB_OLD_UMASK:-}" ]] || export LAB_OLD_UMASK="$(umask)"
  umask 077
  mkdir -p "$session_dir"/{evidence,logs,scans,notes} || return 1
  chmod 700 "$session_dir" "$session_dir"/{evidence,logs,scans,notes} 2>/dev/null || return 1
  cd "$session_dir" || return 1
  export LAB_TARGET="$target"
  export LAB_STARTED="$started"
  typeset -g LAB_HIST_START=$HISTCMD
  export LAB_SESSION_DIR="$session_dir"
  typeset -g POWERLEVEL9K_CONTEXT_TEMPLATE="[LAB:$LAB_TARGET] %n@%m"
  (( $+functions[p10k] )) && p10k reload
  printf 'LAB_TARGET=%q\nLAB_STARTED=%q\nLAB_SESSION_DIR=%q\n' \
    "$LAB_TARGET" "$LAB_STARTED" "$LAB_SESSION_DIR" > "$HOME/.secops-lab-last"
  printf '[LAB] Target: %s\n[LAB] Started: %s\n[LAB] Workspace: %s\n' \
    "$LAB_TARGET" "$LAB_STARTED" "$LAB_SESSION_DIR"
  if [[ -n "${TMUX:-}" ]] && (( $+commands[tmux] )); then
    local tmux_log="$session_dir/logs/tmux-$(date +%Y%m%d-%H%M%S).log"
    tmux pipe-pane -o "cat >> '$tmux_log'"
    export LAB_TMUX_LOG="$tmux_log"
    printf '[LAB] tmux pane logging: %s\n' "$tmux_log"
  fi
}

lab-note() {
  [[ -n "${LAB_SESSION_DIR:-}" ]] || { printf 'Start a lab with: lab-start <target-name>\n'; return 2; }
  local stamp="$(date +%Y%m%d-%H%M%S)"
  local note="$LAB_SESSION_DIR/notes/notes-${stamp}.txt"
  local -a editor_cmd
  local sequence=1
  while ! (setopt noclobber; : > "$note") 2>/dev/null; do
    note="$LAB_SESSION_DIR/notes/notes-${stamp}-$(printf '%02d' "$sequence").txt"
    (( sequence++ ))
  done
  chmod 600 "$note"
  printf '=== %s | %s ===\nTarget: %s\n\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$LAB_TARGET" "$LAB_TARGET" >| "$note"
  editor_cmd=(${=EDITOR:-nano})
  "$editor_cmd[@]" "$note"
  printf '%s\n' "$note"
}

lab-log() {
  [[ -n "${LAB_SESSION_DIR:-}" ]] || { printf 'Start a lab with: lab-start <target-name>\n'; return 2; }
  local stamp="$(date +%Y%m%d-%H%M%S)"
  local log="$LAB_SESSION_DIR/logs/commands-${stamp}.txt"
  local sequence=1
  while ! (setopt noclobber; : > "$log") 2>/dev/null; do
    log="$LAB_SESSION_DIR/logs/commands-${stamp}-$(printf '%02d' "$sequence").txt"
    (( sequence++ ))
  done
  fc -lnL ${LAB_HIST_START:-$HISTCMD} 2>/dev/null | grep -v '^lab-' >| "$log"
  printf 'Review the log before sharing: commands may contain secrets.\n'
  chmod 600 "$log"
  printf 'Saved command history: %s\n' "$log"
}

lab-status() {
  if [[ -n "${LAB_TARGET:-}" ]]; then
    printf 'LAB TARGET: %s\nLAB STARTED: %s\nLAB WORKSPACE: %s\n' \
      "$LAB_TARGET" "$LAB_STARTED" "$LAB_SESSION_DIR"
  else
    printf 'No active lab session.\n'
  fi
  printf 'ACCOUNT: %s (%s)\n' "$USER" "$([[ $EUID -eq 0 ]] && printf root || printf user)"
  printf 'TIME: %s\n' "$(date '+%d-%m-%Y %H:%M:%S')"
}

lab-end() {
  if [[ -n "${LAB_TMUX_LOG:-}" && -n "${TMUX:-}" ]] && (( $+commands[tmux] )); then
    tmux pipe-pane
    printf '[LAB] tmux pane logging stopped: %s\n' "$LAB_TMUX_LOG"
    unset LAB_TMUX_LOG
  fi
  [[ -n "${LAB_OLD_UMASK:-}" ]] && umask "$LAB_OLD_UMASK"
  unset LAB_OLD_UMASK
  unset LAB_TARGET LAB_STARTED LAB_SESSION_DIR
  typeset -g POWERLEVEL9K_CONTEXT_TEMPLATE='%n@%m'
  (( $+functions[p10k] )) && p10k reload
  printf 'Lab session closed.\n'
}


# Pentester workflow helpers
vpnip() {
  local iface ip cache="$HOME/.cache/secops-pubip"
  while read -r iface ip; do
    if [[ "$iface" == (tun*|tap*|wg*|ppp*) && -n "$ip" ]]; then
      printf '%s\n' "$ip"
      return 0
    fi
  done < <(ip -4 -o addr show 2>/dev/null | awk '{split($4,a,"/"); print $2, a[1]}')
  ip="$(curl -4 -fsS --max-time 2 https://api.ipify.org 2>/dev/null || curl -4 -fsS --max-time 2 https://icanhazip.com 2>/dev/null || curl -4 -fsS --max-time 2 https://ifconfig.me 2>/dev/null || true)"
  ip="${ip//[[:space:]]/}"
  if [[ "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    mkdir -p "$HOME/.cache"
    printf '%s\n' "$ip" > "$cache"
    printf '%s\n' "$ip"
    return 0
  fi
  [[ -s "$cache" ]] && cat "$cache"
}

settarget() {
  if [[ -z "${1:-}" || "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    printf 'Usage: settarget <ip-or-host>\n'
    printf 'Clear with: cleartarget\n'
    [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]] && return 0
    return 2
  fi
  export TARGET="$1"
  (( $+functions[p10k] )) && p10k reload
  printf '[TARGET] %s\n' "$TARGET"
}

cleartarget() {
  unset TARGET
  (( $+functions[p10k] )) && p10k reload
  printf '[TARGET] cleared\n'
}

no-public-ip() {
  local flag="$HOME/.config/secops-no-public-ip"
  case "${1:-on}" in
    -h|--help)
      printf 'Usage: no-public-ip [on|off|status]\n'
      printf 'Hides PUB:<ip> from the prompt (persists across new shells).\n'
      printf 'Show again with: show-public-ip  (or: no-public-ip off)\n'
      return 0
      ;;
    status)
      if [[ -f "$flag" || "${SECOPS_HIDE_PUBIP:-0}" == "1" ]]; then
        printf '[PUB-IP] hidden (privacy mode ON)\n'
      else
        printf '[PUB-IP] visible\n'
      fi
      return 0
      ;;
    off)
      show-public-ip
      return $?
      ;;
    on)
      mkdir -p "$HOME/.config"
      : > "$flag"
      chmod 600 "$flag"
      export SECOPS_HIDE_PUBIP=1
      (( $+functions[p10k] )) && p10k reload
      printf '[PUB-IP] hidden (privacy mode ON)\n'
      ;;
    *)
      printf 'Usage: no-public-ip [on|off|status]\n'
      return 2
      ;;
  esac
}

show-public-ip() {
  rm -f -- "$HOME/.config/secops-no-public-ip"
  unset SECOPS_HIDE_PUBIP
  (( $+functions[p10k] )) && p10k reload
  printf '[PUB-IP] visible\n'
}

serve() {
  local port="${1:-8000}"
  local ip
  ip="$(vpnip)"
  [[ -n "$ip" ]] || ip="YOUR_IP"
  printf '\n[SERVE] Directory: %s\n' "$PWD"
  printf '[SERVE] Linux wget : wget http://%s:%s/FILE -O /tmp/FILE\n' "$ip" "$port"
  printf '[SERVE] Linux curl : curl -s http://%s:%s/FILE -o /tmp/FILE\n' "$ip" "$port"
  printf '[SERVE] Win cert   : certutil -urlcache -split -f http://%s:%s/FILE FILE\n\n' "$ip" "$port"
  python3 -m http.server "$port"
}

ports() {
  local file="${1:-}"
  if [[ -z "$file" || ! -f "$file" ]]; then
    printf 'Usage: ports <nmap-output.gnmap>\n'
    return 2
  fi
  grep -oE '[0-9]+/open' "$file" | cut -d/ -f1 | sort -nu | paste -sd, -
}

alias labcd='cd "${LAB_SESSION_DIR:-$HOME/Projects/Pentest-Tools}"'
alias labscan='labcd && cd scans'
alias labnotes='labcd && cd notes'
alias labevidence='labcd && cd evidence'
alias lablogs='labcd && cd logs'
alias netports='sudo ss -tulpn'
alias listening='sudo ss -ltnp'
alias now='date "+%d-%m-%Y %H:%M:%S"'
ZSH_CONFIG

"$ZSH_BIN" -n "$ZSHRC_TMP"
"$ZSH_BIN" -n "$P10K_TMP"
# Install validated files atomically with private permissions. This also avoids
# following a pre-existing destination symlink during redirection.
chmod 600 -- "$ZSHRC_TMP" "$P10K_TMP"
mv -f -- "$P10K_TMP" "$P10K"
mv -f -- "$ZSHRC_TMP" "$ZSHRC"
ZSHRC_TMP=""; P10K_TMP=""
rm -rf -- "$HOME_DIR"/.cache/p10k-* "$HOME_DIR"/.cache/p10k-dump-* 2>/dev/null || true

if (( WITH_ROOT )); then
# Install the same managed Zsh setup into root's private home after safe
# preflight and backups. Root's independent tree prevents sourcing user-writable code.
sudo python3 - "$ZSHRC" "$P10K" "$STAMP" <<'PY_ROOT_CONFIG'
import os
import shutil
import stat
import tempfile
from pathlib import Path

sources = [Path(os.path.abspath(os.sys.argv[1])), Path(os.path.abspath(os.sys.argv[2]))]
targets = [Path("/root/.zshrc"), Path("/root/.p10k.zsh")]
stamp = os.sys.argv[3]
pending = []

for source, target in zip(sources, targets):
    if source.is_symlink() or not source.is_file():
        raise SystemExit(f"Refusing unsafe source configuration file: {source}")
    if target.is_symlink():
        raise SystemExit(f"Refusing to replace root configuration symlink: {target}")
    if target.exists() and not target.is_file():
        raise SystemExit(f"Refusing to replace non-regular root configuration path: {target}")
    if target.exists() and target.stat().st_uid != 0:
        raise SystemExit(f"Refusing root configuration not owned by root: {target}")
    pending.append((target, source.read_bytes()))

for target, data in pending:
    if target.exists():
        backup = target.with_name(target.name + f".backup-{stamp}")
        shutil.copy2(target, backup)
        os.chown(backup, 0, 0)
        os.chmod(backup, 0o600)
        print(f"Root configuration backup: {backup}")
    fd, temp_name = tempfile.mkstemp(prefix=target.name + ".secops-", dir="/root")
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
            os.fchown(stream.fileno(), 0, 0)
            os.fchmod(stream.fileno(), 0o600)
        os.replace(temp_name, target)
    except Exception:
        try:
            os.unlink(temp_name)
        except OSError:
            pass
        raise
    print(f"Installed root-owned private configuration: {target}")
PY_ROOT_CONFIG
sudo rm -rf -- /root/.cache/p10k-* /root/.cache/p10k-dump-* 2>/dev/null || true

fi

"$ZSH_BIN" -n "$ZSHRC"
"$ZSH_BIN" -n "$P10K"
if (( WITH_ROOT )); then
  sudo "$ZSH_BIN" -n /root/.zshrc
  sudo "$ZSH_BIN" -n /root/.p10k.zsh
fi

# Register Zsh, then set it as the login shell for both accounts.
if ! grep -Fxq "$ZSH_BIN" /etc/shells; then
  printf '%s\n' "$ZSH_BIN" | sudo tee -a /etc/shells >/dev/null
fi
CURRENT_SHELL="$(getent passwd "$TARGET_USER" | cut -d: -f7 || true)"
ROOT_CURRENT_SHELL=""
if (( WITH_ROOT )); then
  ROOT_CURRENT_SHELL="$(getent passwd root | cut -d: -f7 || true)"
  if [[ -z "$ROOT_CURRENT_SHELL" ]]; then
    die "Could not determine root's current login shell."
  fi
fi

ROOT_SHELL_CHANGED=0
if (( WITH_ROOT )) && [[ "$ROOT_CURRENT_SHELL" != "$ZSH_BIN" ]]; then
  log "Changing root login shell from $ROOT_CURRENT_SHELL to $ZSH_BIN."
  if sudo chsh -s "$ZSH_BIN" root; then
    ROOT_SHELL_CHANGED=1
  else
    die "Could not change root's login shell. The regular user's login shell was not changed."
  fi
  log "If rollback is needed: sudo chsh -s '$ROOT_CURRENT_SHELL' root"
fi

if [[ "$CURRENT_SHELL" != "$ZSH_BIN" ]]; then
  if ! sudo chsh -s "$ZSH_BIN" "$TARGET_USER"; then
    if (( ROOT_SHELL_CHANGED )); then
      if sudo chsh -s "$ROOT_CURRENT_SHELL" root; then
        warn "Restored root's original login shell after the regular user's shell change failed."
      else
        warn "Could not roll back root's login shell automatically. Restore it with: sudo chsh -s '$ROOT_CURRENT_SHELL' root"
      fi
    fi
    die "Could not change the regular user's login shell."
  fi
fi

# Wave is optional and is only configured when both its helper and local
# configuration directory exist. JSON is validated and atomically replaced.
if command -v wsh >/dev/null 2>&1 && [[ -d "$WAVE_DIR" ]]; then
  log "Wave detected: applying global defaults for non-overridden terminal blocks."
  for file in "$WAVE_DIR/settings.json" "$WAVE_DIR/termthemes.json"; do
    backup_file "$file"
  done

  python3 - "$WAVE_DIR" "$ZSH_BIN" <<'PY_WAVE'
import json
import os
import sys
import tempfile
from pathlib import Path

root = Path(sys.argv[1])
zsh_path = sys.argv[2]
settings_path = root / "settings.json"
themes_path = root / "termthemes.json"

def load_object(path):
    if not path.exists():
        return {}
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise SystemExit(f"Refusing to modify invalid JSON file {path}: {exc}")
    if not isinstance(value, dict):
        raise SystemExit(f"Refusing to modify {path}: top-level JSON must be an object")
    return value

def atomic_json_write(path, value):
    fd, temp_name = tempfile.mkstemp(prefix=path.name + ".", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            json.dump(value, stream, indent=2, ensure_ascii=False)
            stream.write("\n")
        os.replace(temp_name, path)
    except Exception:
        try:
            os.unlink(temp_name)
        except OSError:
            pass
        raise

settings = load_object(settings_path)
settings.update({
    "term:localshellpath": zsh_path,
    "term:theme": "secops-zsh",
    "term:transparency": 0.45,
    "term:fontsize": 16,
    "term:cursor": "bar",
    "term:cursorblink": True,
})
atomic_json_write(settings_path, settings)

themes = load_object(themes_path)
themes["secops-zsh"] = {
    "display:name": "SecOps-Zsh",
    "display:order": 1,
    "black": "#151a22",
    "red": "#e87983",
    "green": "#8fcf9b",
    "yellow": "#e6c77a",
    "blue": "#83aee6",
    "magenta": "#c49be8",
    "cyan": "#79cbd0",
    "white": "#d8dee9",
    "brightBlack": "#697586",
    "brightRed": "#f09a9f",
    "brightGreen": "#a8ddb0",
    "brightYellow": "#edd493",
    "brightBlue": "#9bbce8",
    "brightMagenta": "#d1b0ed",
    "brightCyan": "#91d9dc",
    "brightWhite": "#f4f6fa",
    "gray": "#aab4c3",
    "cmdtext": "#e5eaf1",
    "foreground": "#d8dee9",
    "background": "#1117228c",
    "selectionBackground": "#34465f99",
    "cursorAccent": "#111722",
}
atomic_json_write(themes_path, themes)
print("Wave settings and SecOps-Zsh terminal theme saved.")
PY_WAVE

  # CLI application confirms each setting is supported by the installed Wave version.
  wsh setconfig "term:localshellpath=$ZSH_BIN"
  wsh setconfig "term:theme=secops-zsh"
  wsh setconfig "term:transparency=0.45"
  wsh setconfig "term:fontsize=16"
  wsh setconfig "term:cursor=bar"
  wsh setconfig "term:cursorblink=true"
  log "Wave global terminal defaults saved. Existing block-level overrides may take precedence."
else
  log "Wave not detected; Wave-only preferences were skipped."
fi

log "Installation summary:"
report_command() {
  local cmd="$1" path=""
  path="$(command -v "$cmd" 2>/dev/null || true)"
  if [[ -z "$path" ]]; then
    for candidate in "/usr/bin/$cmd" "/usr/sbin/$cmd" "/bin/$cmd" "/sbin/$cmd"; do
      if [[ -x "$candidate" && ! -d "$candidate" ]]; then
        path="$candidate"
        break
      fi
    done
  fi
  if [[ -n "$path" ]]; then
    printf '  [available] %-14s %s\n' "$cmd" "$path"
  else
    printf '  [not found] %-14s optional or unavailable\n' "$cmd"
  fi
}

for cmd in zsh git curl wget fzf zoxide rg jq tmux btop htop nmap nc tcpdump dig whois traceroute ping openssl arp-scan smbclient ldapsearch getfacl getcap python3 pipx ruff pytest gcc g++ gdb node npm go shellcheck shfmt tree file xxd bat batcat; do
  report_command "$cmd"
done
log "Process monitor selected: $PROCESS_MONITOR"
log "Python CLI tools: $PYTHON_CLI_STATUS"
log "Pentest baseline: nmap, nc, tcpdump, dig, whois, traceroute, ping, openssl"
log "Project directories created under: $PROJECTS_DIR"
log "Default login shell: $(getent passwd "$TARGET_USER" | cut -d: -f7)"
log "Done. Close and reopen the terminal session."
log "If Powerlevel10k icons appear as boxes, select an installed Nerd Font in your terminal."
log "Starting read-only local security audit..."
audit_main

if [[ -t 0 && -t 1 && -x "$ZSH_BIN" ]]; then
  printf '\n[%s] Switch this terminal into your new Zsh session now? [Y/n] ' "$APP"
  read -r _secops_switch_zsh || true
  if [[ -z "${_secops_switch_zsh:-}" || "${_secops_switch_zsh}" =~ ^([yY]|[yY][eE][sS])$ ]]; then
    log "Launching Zsh login shell ($ZSH_BIN -l)..."
    exec "$ZSH_BIN" -l
  fi
fi
