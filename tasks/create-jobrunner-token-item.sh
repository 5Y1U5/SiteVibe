#!/bin/bash
# SiteVibe のジョブランナー鍵を 1Password の Automation 金庫に登録する（値は画面に出さない）
# 元の値: launchd com.istyle.sitevibe-jobrunner の AGENT_API_TOKEN（Cloudflare の JOB_RUNNER_TOKEN と同じ値）
set -euo pipefail
umask 077
T="$(mktemp)"; trap 'rm -f "$T"' EXIT
python3 - "$T" <<'PY'
import plistlib, json, os, sys
p = plistlib.load(open(os.path.expanduser("~/Library/LaunchAgents/com.istyle.sitevibe-jobrunner.plist"), "rb"))
v = p["EnvironmentVariables"]["AGENT_API_TOKEN"]
json.dump({"title": "JobRunnerToken_SiteVibe", "category": "PASSWORD", "fields": [
  {"id": "password", "type": "CONCEALED", "purpose": "PASSWORD", "label": "password", "value": v},
  {"id": "notesPlain", "type": "STRING", "purpose": "NOTES", "label": "notesPlain",
   "value": "SiteVibe のジョブランナー鍵。Cloudflare Pages の JOB_RUNNER_TOKEN と launchd com.istyle.sitevibe-jobrunner の AGENT_API_TOKEN と同じ値。scripts/cron-runner.sh が secretcache で読む。2026-11-28 登録"}]},
  open(sys.argv[1], "w"))
PY
op item create --vault Automation --template "$T" --format json >/dev/null
echo "登録しました: op://Automation/JobRunnerToken_SiteVibe/password"
