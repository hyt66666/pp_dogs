#!/bin/sh
# 推到 GitHub 个人仓库：把 master 复制成 gh-main，所有提交的作者 / 提交者换成 GitHub 身份（不带公司邮箱），检查后推到 github 的 main。
# master 本身不动（公司 GitLab 照常推 origin）。每次重建结果一样（提交时间不变），所以推送都是快进，不用 --force。
# 首次使用先在本机设置身份（只存在本机 .git/config，不进仓库）：
#   git config pp.githubName  <GitHub 用户名>
#   git config pp.githubEmail <GitHub 账号邮箱>
#   git config pp.githubKeep  <GitHub 上原有的初始提交>   （网页建仓时 GitHub 签名的提交，改写会丢签名、hash 变，推送就不是快进了，所以原样保留）
set -e
cd "$(dirname "$0")/.."
NAME=$(git config pp.githubName || true)
EMAIL=$(git config pp.githubEmail || true)
if [ -z "$NAME" ] || [ -z "$EMAIL" ]; then echo "先设置 GitHub 身份：git config pp.githubName ... ; git config pp.githubEmail ..."; exit 1; fi
KEEP=$(git config pp.githubKeep || true)
git branch -f gh-main master
FILTER_BRANCH_SQUELCH_WARNING=1 git filter-branch -f --env-filter "
case \"\$GIT_AUTHOR_EMAIL\" in *noreply*|$EMAIL) ;; *) GIT_AUTHOR_NAME='$NAME'; GIT_AUTHOR_EMAIL='$EMAIL';; esac
case \"\$GIT_COMMITTER_EMAIL\" in *noreply*|$EMAIL) ;; *) GIT_COMMITTER_NAME='$NAME'; GIT_COMMITTER_EMAIL='$EMAIL';; esac
export GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL" -- gh-main ${KEEP:+^$KEEP} >/dev/null
git update-ref -d refs/original/refs/heads/gh-main 2>/dev/null || true
LEFT=$(git log gh-main --format='%ae%n%ce' | sort -u | grep -v -e noreply -e "^$EMAIL\$" || true)
if [ -n "$LEFT" ]; then echo "gh-main 里还有别的邮箱，没推："; echo "$LEFT"; exit 1; fi
echo "gh-main 里的作者邮箱："; git log gh-main --format='%ae%n%ce' | sort -u
if [ -n "$KEEP" ] && ! git merge-base --is-ancestor "$KEEP" gh-main; then echo "gh-main 没接上 GitHub 原有的提交，推了会被拒，没推"; exit 1; fi
[ "$1" = "--dry-run" ] && { echo "（--dry-run，没推）"; exit 0; }
git push github gh-main:main
