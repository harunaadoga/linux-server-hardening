#!/bin/bash
# Runs the check script of every episode and shows one score. Read-only. Run as root.
# Shows only what failed. For the full list, run an episode's own check.sh.

BASE=https://raw.githubusercontent.com/harunaadoga/linux-server-hardening/main
EPISODES="01-attack-surface 02-user-accounts 03-ssh 04-firewall 05-filesystem 06-kernel 07-selinux 08-auditd"

[ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo bash check-all.sh"; exit 1; }

HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

TOTAL_PASS=0
TOTAL_FAIL=0
SUMMARY=""

for ep in $EPISODES; do
    # Use the local copy if the repo is cloned, otherwise download it
    if [ -f "$HERE/$ep/check.sh" ]; then
        script="$HERE/$ep/check.sh"
    else
        script="$TMP/$ep.sh"
        if ! curl -fsSL "$BASE/$ep/check.sh" -o "$script"; then
            echo "Could not download the check for $ep"
            continue
        fi
    fi

    echo "$ep"
    out=$(bash "$script" 2>&1)
    pass=$(echo "$out" | awk '/^Score:/ {print $2}')
    fail=$(echo "$out" | awk '/^Score:/ {print $4}')

    if [ -z "$pass" ]; then
        # The check stopped before its score, so show why
        echo "$out" | sed 's/^/  /'
        SUMMARY="$SUMMARY$(printf '  %-20s did not run' "$ep")\n"
    else
        echo "$out" | grep "FAIL " || echo "  everything passed"
        TOTAL_PASS=$((TOTAL_PASS + pass))
        TOTAL_FAIL=$((TOTAL_FAIL + fail))
        SUMMARY="$SUMMARY$(printf '  %-20s %3s passed, %3s failed' "$ep" "$pass" "$fail")\n"
    fi
    echo
done

echo "Summary"
printf "%b" "$SUMMARY"
echo
echo "Total: $TOTAL_PASS passed, $TOTAL_FAIL failed"
