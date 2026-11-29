#!/usr/bin/env bash
# Prints a "Contributors" markdown section for the release at TAG, covering everything
# since the latest published release. Usage: release-contributors.sh OWNER/REPO TAG
set -euo pipefail

repo=$1
tag=$2
owner=${repo%%/*}

prev=$(gh api "repos/$repo/releases/latest" --jq .tag_name)
since=$(gh api "repos/$repo/releases/latest" --jq .published_at)

# The repo owner and bots are left out: the section thanks other people.
others() { grep -v -x -i -e "$owner" -e '.*\[bot\]' | sort -fu || true; }

# shortcut: compare returns at most 250 commits, page it if a release ever gets bigger
code=$(gh api "repos/$repo/compare/$prev...$tag" --jq '.commits[].author.login // empty' | others)

reports=$({
  gh api --paginate "repos/$repo/issues?state=all&since=$since" \
    --jq ".[] | select(.pull_request == null and .created_at >= \"$since\") | .user.login"
  gh api --paginate "repos/$repo/issues/comments?since=$since" --jq '.[].user.login'
  gh api --paginate "repos/$repo/pulls/comments?since=$since" --jq '.[].user.login'
} | others)

avatars() {
  local line=""
  for login in $1; do
    # width/height because GitHub ignores ?size= for default (identicon) avatars
    line+="<a href=\"https://github.com/$login\" title=\"@$login\"><img src=\"https://github.com/$login.png?size=64\" width=\"64\" height=\"64\" alt=\"@$login\"></a> "
  done
  echo "${line% }"
}

[ -z "$code$reports" ] && exit 0

echo "## Contributors"
echo
echo "Thank you to everyone who contributed to this release."
if [ -n "$code" ]; then
  printf '\n**Code**\n\n%s\n' "$(avatars "$code")"
fi
if [ -n "$reports" ]; then
  printf '\n**Requests and reports**\n\n%s\n' "$(avatars "$reports")"
fi
