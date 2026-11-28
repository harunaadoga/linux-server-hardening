#!/bin/bash
# Episode 06 check: kernel hardening. Read-only. Run as root.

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

echo "Kernel settings in effect"
while read -r key want; do
    check "$key = $want"                "[ \"\$(sysctl -n $key)\" = \"$want\" ]"
done << 'LIST'
net.ipv4.conf.all.accept_redirects 0
net.ipv4.conf.default.accept_redirects 0
net.ipv6.conf.all.accept_redirects 0
net.ipv6.conf.default.accept_redirects 0
net.ipv4.conf.all.send_redirects 0
net.ipv4.conf.default.send_redirects 0
net.ipv4.conf.all.secure_redirects 0
net.ipv4.conf.default.secure_redirects 0
net.ipv4.conf.all.accept_source_route 0
net.ipv4.conf.default.accept_source_route 0
net.ipv6.conf.all.accept_source_route 0
net.ipv6.conf.default.accept_source_route 0
net.ipv4.conf.all.rp_filter 1
net.ipv4.conf.default.rp_filter 1
net.ipv4.icmp_echo_ignore_broadcasts 1
net.ipv4.icmp_ignore_bogus_error_responses 1
net.ipv4.conf.all.log_martians 1
net.ipv4.conf.default.log_martians 1
net.ipv4.tcp_syncookies 1
kernel.randomize_va_space 2
fs.suid_dumpable 0
kernel.dmesg_restrict 1
kernel.kptr_restrict 2
LIST
check "Settings saved in /etc/sysctl.d" "[ -f /etc/sysctl.d/99-hardening.conf ]"

echo "Boot"
check "GRUB password set"               "[ -f /boot/grub2/user.cfg ] && grep -q GRUB2_PASSWORD /boot/grub2/user.cfg"
check "Ctrl+Alt+Del masked"             "[ \"\$(systemctl is-enabled ctrl-alt-del.target)\" = masked ]"

echo "Kernel modules"
for m in cramfs squashfs udf dccp sctp tipc usb-storage; do
    check "$m can't be loaded"          "modprobe -n -v $m | grep -q '/bin/false'"
    check "$m blacklisted"              "grep -rqE '^blacklist[[:space:]]+$m\b' /etc/modprobe.d/"
done

echo
echo "IP forwarding: $(sysctl -n net.ipv4.ip_forward) (CIS wants 0, but leave it 1 if this server runs containers or routes traffic)"
LOADED=$(lsmod | awk '{print $1}' | grep -xE 'cramfs|squashfs|udf|dccp|sctp|tipc|usb_storage' | tr '\n' ' ')
[ -n "$LOADED" ] && echo "Already loaded, blocked from the next reboot: $LOADED"
echo "Core dumps (extra): $([ -f /etc/systemd/coredump.conf.d/99-hardening.conf ] && echo blocked || echo not blocked)"
echo "Score: $PASS passed, $FAIL failed"
