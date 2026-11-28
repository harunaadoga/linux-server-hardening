#!/bin/bash
# Episode 07 check: SELinux. Read-only. Run as root.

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

echo "SELinux"
check "Enforcing now"                   "[ \"\$(getenforce)\" = Enforcing ]"
check "Enforcing after reboot"          "grep -qE '^SELINUX=enforcing' /etc/selinux/config"
check "Policy is targeted"              "grep -qE '^SELINUXTYPE=targeted' /etc/selinux/config"
check "Not turned off at boot"          "! grep -qE '(selinux|enforcing)=0' /proc/cmdline"
check "No relabel waiting"              "[ ! -e /.autorelabel ]"
check "No services without SELinux limits" "! ps -eZ | grep -q unconfined_service_t"

echo
UNCONF=$(ps -eZ | grep unconfined_service_t | awk '{print $NF}' | sort -u | tr '\n' ' ')
[ -n "$UNCONF" ] && echo "Running with no SELinux limits: $UNCONF"
echo "sealert: $(command -v sealert >/dev/null && echo installed || echo 'not installed (dnf install setroubleshoot-server)')"
echo "Score: $PASS passed, $FAIL failed"
