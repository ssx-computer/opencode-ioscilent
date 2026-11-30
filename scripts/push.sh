#!/usr/bin/env bash
# 把本地仓库推送到 GitHub，并触发 Actions 编译。
#
# 用法：
#   GH_TOKEN=ghp_xxxxxxxx ./scripts/push.sh                 # 默认推到 ssx-computer/opencode-ioscilent
#   GH_TOKEN=ghp_xxxxxxxx ./scripts/push.sh owner/repo      # 指定仓库
#
# Token 需要具备（classic PAT：勾 repo + workflow；fine-grained PAT：Contents 读写 + Workflows 读写，
# 因为仓库里包含 .github/workflows/ios.yml）。
set -euo pipefail

REPO="${1:-ssx-computer/opencode-ioscilent}"
BRANCH="${BRANCH:-main}"

if [ -z "${GH_TOKEN:-}" ]; then
  echo "缺少 GH_TOKEN。示例：" >&2
  echo "  GH_TOKEN=ghp_xxx ./scripts/push.sh" >&2
  exit 1
fi

cd "$(dirname "$0")/.."

if [ ! -d .git ]; then
  git init -q -b "$BRANCH"
  git config user.name  "${GIT_AUTHOR_NAME:-ssx-computer}"
  git config user.email "${GIT_AUTHOR_EMAIL:-ssx-computer@users.noreply.github.com}"
  git add -A
  git commit -q -m "opencode iOS 客户端"
fi

echo "→ 推送到 ${REPO} (${BRANCH})"
git push --set-upstream \
  "https://x-access-token:${GH_TOKEN}@github.com/${REPO}.git" "HEAD:${BRANCH}"

echo "✓ 已推送。Actions 会在这个地址开始编译："
echo "  https://github.com/${REPO}/actions/workflows/ios.yml"
