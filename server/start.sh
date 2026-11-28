#!/bin/bash
# ジョブランナーの起動台本（launchd com.istyle.sitevibe-jobrunner から呼ぶ）
# 鍵は設定ファイルに平文で書かず、1Password の Automation 金庫から読む
export PATH="$HOME/bin:$HOME/.bun/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
AGENT_API_TOKEN="$(secretcache get op://Automation/JobRunnerToken_SiteVibe/password)"
if [ -z "$AGENT_API_TOKEN" ]; then
  echo "$(date): 鍵を読めないため起動しません（op://Automation/JobRunnerToken_SiteVibe/password）" >&2
  exit 1
fi
export AGENT_API_TOKEN
exec bun run "$(dirname "$0")/index.ts"
