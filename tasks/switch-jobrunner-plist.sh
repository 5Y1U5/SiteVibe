#!/bin/bash
# ジョブランナーの設定ファイルから平文の鍵を外し、server/start.sh 経由で金庫から読む形に切り替える
# 先に tasks/create-jobrunner-token-item.sh で金庫に鍵を登録しておくこと
set -euo pipefail
umask 077
P="$HOME/Library/LaunchAgents/com.istyle.sitevibe-jobrunner.plist"
L="com.istyle.sitevibe-jobrunner"
START="$HOME/01_開発/01_自社プロダクト/SiteVibe/server/start.sh"
REF="op://Automation/JobRunnerToken_SiteVibe/password"
export PATH="$HOME/bin:/opt/homebrew/bin:/usr/bin:/bin"

[ -x "$START" ] || { echo "start.sh がありません（git pull が要る）"; exit 1; }
NEW="$(secretcache get "$REF")" || { echo "金庫の鍵を読めません"; exit 1; }
OLD="$(plutil -extract EnvironmentVariables.AGENT_API_TOKEN raw "$P" 2>/dev/null || true)"
[ -z "$OLD" ] && { echo "設定ファイルに平文の鍵はもうありません"; exit 0; }
[ "$NEW" = "$OLD" ] || { echo "金庫の鍵と今の鍵が違うので止めます"; exit 1; }
[ "$(curl -s localhost:3100/health | python3 -c 'import sys,json;print(json.load(sys.stdin)["runningJobs"])')" = 0 ] \
  || { echo "実行中の依頼があるので止めます。少し待って打ち直してください"; exit 1; }

B="$(mktemp)"; cp "$P" "$B"
restore() { cp "$B" "$P"; launchctl bootout "gui/$(id -u)/$L" 2>/dev/null || true; launchctl bootstrap "gui/$(id -u)" "$P"; rm -f "$B"; echo "元に戻しました"; }
plutil -remove EnvironmentVariables.AGENT_API_TOKEN "$P"
plutil -replace ProgramArguments -json "[\"/bin/bash\",\"$START\"]" "$P"
launchctl bootout "gui/$(id -u)/$L" 2>/dev/null || true
sleep 2
launchctl bootstrap "gui/$(id -u)" "$P"
for i in $(seq 1 15); do
  sleep 2
  # /health が動き、鍵付きの窓口が 401 を返さなければ、金庫の鍵で起動できている
  code="$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $NEW" localhost:3100/jobs/key-check || true)"
  if curl -s localhost:3100/health | grep -q '"status":"ok"' && [ "$code" != 401 ] && [ "$code" != 000 ]; then
    rm -f "$B"; echo "切り替えました（ジョブランナーは動作中）"; exit 0
  fi
done
echo "起動を確かめられませんでした"; restore; exit 1
