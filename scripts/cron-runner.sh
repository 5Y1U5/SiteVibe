#!/bin/bash
# SiteVibe Cron Runner — 予約公開 + 解約処理
# launchd で5分間隔実行

# launchd の PATH には ~/bin（secretcache・op）も Homebrew も無い
export PATH="$HOME/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

SITE_URL="${SITEVIBE_URL:-https://sitevibe-web.com}"
# 鍵は Cloudflare Pages の JOB_RUNNER_TOKEN と同じ値。1Password の Automation 金庫から読む
TOKEN_REF="op://Automation/JobRunnerToken_SiteVibe/password"
TOKEN="${SITEVIBE_CRON_TOKEN:-$(secretcache get "$TOKEN_REF" 2>/dev/null)}"

if [ -z "$TOKEN" ]; then
  echo "$(date): ERROR - SITEVIBE_CRON_TOKEN not set（${TOKEN_REF} を読めない）" >> /tmp/sitevibe-cron.log
  exit 1
fi

# 鍵入りの URL はコマンドの引数に載せず、curl の設定として標準入力から渡す（ps に見えないように）
# ブログ予約公開チェック
printf 'url = "%s"\n' "${SITE_URL}/api/blog-cron?token=${TOKEN}" | curl -s -o /dev/null -w "%{http_code}" -K - >> /tmp/sitevibe-cron.log 2>&1
echo " blog-cron $(date)" >> /tmp/sitevibe-cron.log

# 解約自動処理チェック（1日1回で十分だが、冪等なので5分毎でもOK）
printf 'url = "%s"\n' "${SITE_URL}/api/cancel-cron?token=${TOKEN}" | curl -s -o /dev/null -w "%{http_code}" -K - >> /tmp/sitevibe-cron.log 2>&1
echo " cancel-cron $(date)" >> /tmp/sitevibe-cron.log
