#!/usr/bin/env bash
set -eu

locker="$HOME/.local/bin/slim-locker.py"
"$locker" -n -d --no-detailed-logs

# Like swaylock -f, return once the compositor confirms the lock, not merely
# once the application starts. There is no fallback or fixed waiting period.
while true; do
  secure=$("$locker" ipc call locker isSecure) || exit 1
  [[ "$secure" == "true" ]] && exit 0
  sleep 0.05
done
