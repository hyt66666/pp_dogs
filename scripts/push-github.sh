#!/bin/sh
# 推到 GitHub 个人公开仓库（作者信息里不能有公司邮箱）：
#  1. 把 master 复制成 gh-main，所有提交的作者 / 提交者换成 GitHub 身份；保留 GitHub 网页建仓时那个带签名的初始提交（改写会丢签名、推送就不是快进了）
#  2. 检查 gh-main 里只剩 GitHub 身份的邮箱
#  3. 在一个临时的空仓库里只放 gh-main 再推 —— 本地主仓库里有公司 AI 追踪工具的 notes（refs/notes/ai，里面有公司邮箱），
#     那个工具会在推送后把 notes 同步到刚推过的远程；临时仓库里没有 notes，就不会被带上去。顺手删掉远程上的 refs/notes/*
#  4. 推完再查一遍远程：只能有 main，不能有 notes
# 主仓库不配 github 远程（免得哪次直接 git push github 把 notes 带上去）。本机配置（只存在 .git/config，不进仓库）：
#   git config pp.githubUrl   https://github.com/<用户名>/<仓库>.git
#   git config pp.githubName  <GitHub 用户名>
#   git config pp.githubEmail <GitHub 账号邮箱>
#   git config pp.githubKeep  <GitHub 上原有的初始提交>
set -e
cd "$(dirname "$0")/.."
REPO=$(pwd)
URL=$(git config pp.githubUrl || true)
NAME=$(git config pp.githubName || true)
EMAIL=$(git config pp.githubEmail || true)
KEEP=$(git config pp.githubKeep || true)
if [ -z "$URL" ] || [ -z "$NAME" ] || [ -z "$EMAIL" ]; then echo "先配置 pp.githubUrl / pp.githubName / pp.githubEmail（见脚本开头）"; exit 1; fi

git branch -f gh-main master
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f --env-filter "
case \"\$GIT_AUTHOR_EMAIL\" in *noreply*|$EMAIL) ;; *) GIT_AUTHOR_NAME='$NAME'; GIT_AUTHOR_EMAIL='$EMAIL';; esac
case \"\$GIT_COMMITTER_EMAIL\" in *noreply*|$EMAIL) ;; *) GIT_COMMITTER_NAME='$NAME'; GIT_COMMITTER_EMAIL='$EMAIL';; esac
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL" -- gh-main ${KEEP:+^$KEEP} >/dev/null
git update-ref -d refs/original/refs/heads/gh-main 2>/dev/null || true

LEFT=$(git log gh-main --format='%ae%n%ce' | sort -u | grep -v -e noreply -e "^$EMAIL\$" || true)
if [ -n "$LEFT" ]; then echo "gh-main 里还有别的邮箱，没推："; echo "$LEFT"; exit 1; fi
if [ -n "$KEEP" ] && ! git merge-base --is-ancestor "$KEEP" gh-main; then echo "gh-main 没接上 GitHub 原有的提交，推了会被拒，没推"; exit 1; fi
echo "gh-main 里的作者邮箱："; git log gh-main --format='%ae%n%ce' | sort -u
[ "$1" = "--dry-run" ] && { echo "（--dry-run，没推）"; exit 0; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git init -q --bare --template= "$TMP/pub"
cd "$TMP/pub"
git fetch -q --no-tags "$REPO" refs/heads/gh-main:refs/heads/main
if [ -n "$(git for-each-ref refs/notes)" ]; then echo "临时仓库里出现了 notes，没推"; exit 1; fi
DEL=$(git ls-remote "$URL" 'refs/notes/*' | awk '{print ":"$2}')
git push "$URL" main:main $DEL
sleep 5
cd "$REPO"
REFS=""
for i in 1 2 3 4; do REFS=$(git ls-remote "$URL" 2>/dev/null) && [ -n "$REFS" ] && break; REFS=""; sleep 5; done
if [ -z "$REFS" ]; then echo "⚠️ 推送已完成，但连不上 GitHub 复查远程，请稍后再跑一次本脚本确认"; exit 1; fi
EXTRA=$(echo "$REFS" | awk '{print $2}' | grep -v -e '^HEAD$' -e '^refs/heads/main$' || true)
if [ -n "$EXTRA" ]; then echo "⚠️ 远程上还有这些引用，请检查："; echo "$EXTRA"; exit 1; fi
echo "✅ 推好了，远程只有 main"
