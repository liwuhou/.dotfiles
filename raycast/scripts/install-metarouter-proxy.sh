#!/bin/sh
set -eu

label="com.awu.raycast-metarouter"
service="gui/$(id -u)/$label"
target_dir="$HOME/Library/LaunchAgents"
target_plist="$target_dir/$label.plist"
node_path=$(node -p process.execPath)
proxy_script="$HOME/.dotfiles/raycast/scripts/metarouter-proxy.mjs"

mkdir -p "$target_dir"
plutil -create xml1 "$target_plist"
/usr/libexec/PlistBuddy -c "Add :Label string $label" "$target_plist"
/usr/libexec/PlistBuddy -c 'Add :ProgramArguments array' "$target_plist"
/usr/libexec/PlistBuddy -c "Add :ProgramArguments:0 string $node_path" "$target_plist"
/usr/libexec/PlistBuddy -c "Add :ProgramArguments:1 string $proxy_script" "$target_plist"
/usr/libexec/PlistBuddy -c 'Add :RunAtLoad bool true' "$target_plist"
/usr/libexec/PlistBuddy -c 'Add :KeepAlive bool true' "$target_plist"
/usr/libexec/PlistBuddy -c 'Add :StandardOutPath string /dev/null' "$target_plist"
/usr/libexec/PlistBuddy -c 'Add :StandardErrorPath string /dev/null' "$target_plist"
plutil -lint "$target_plist"

# Ignore only the expected absent-service case; surface other bootout failures.
if launchctl print "$service" >/dev/null 2>&1; then
  launchctl bootout "$service"
else
  :
fi
launchctl bootstrap "gui/$(id -u)" "$target_plist"
launchctl kickstart -k "$service"

attempt=0
while [ "$attempt" -lt 10 ]; do
  if curl --silent --fail http://127.0.0.1:8787/health >/dev/null; then
    echo "installed $label"
    exit 0
  fi
  attempt=$((attempt + 1))
  sleep 1
done

echo "failed to start $label; health check did not succeed" >&2
exit 1
