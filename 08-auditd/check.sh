#!/bin/bash
# Episode 08 check: auditd. Read-only. Run as root.

PASS=0
FAIL=0
check() {
    if eval "$2" >/dev/null 2>&1; then
        echo "  PASS  $1"; PASS=$((PASS+1))
    else
        echo "  FAIL  $1"; FAIL=$((FAIL+1))
    fi
}

[ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo bash check.sh"; exit 1; }

RULES=$(auditctl -l 2>/dev/null)

echo "auditd"
check "auditd running"                  "systemctl is-active auditd"
check "auditd enabled at boot"          "systemctl is-enabled auditd"
check "Rules file in /etc/audit/rules.d" "[ -f /etc/audit/rules.d/99-hardening.rules ]"

echo "Rules loaded (one per tag)"
for path in /etc/passwd /etc/sudoers /etc/pam.d /etc/ssh/sshd_config /etc/firewalld /etc/sysctl.d /etc/selinux /etc/crontab /etc/audit; do
    check "Watching $path"              "echo \"\$RULES\" | grep -q -- '-w $path '"
done
check "Kernel module loading watched"   "echo \"\$RULES\" | grep -q init_module && echo \"\$RULES\" | grep -q finit_module"

echo "Locked"
check "Rules locked (enabled 2)"        "auditctl -s | grep -q '^enabled 2'"
check "-e 2 is the last line"           "[ \"\$(grep -v '^[[:space:]]*\(#\|\$\)' /etc/audit/rules.d/99-hardening.rules | tail -1)\" = '-e 2' ]"

echo
echo "Rules loaded: $(echo "$RULES" | grep -c '^-')"
echo "Score: $PASS passed, $FAIL failed"
