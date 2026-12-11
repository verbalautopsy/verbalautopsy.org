#!/usr/bin/env bash
# deploy.sh: copy the website to DreamHost over SSH.
#
#   site/      ->  ~/verbalautopsy.org/                          https://verbalautopsy.org
#   redirect/  ->  ~/verbalautopsy.com/ and ~/verbalautopsy.net/  (redirect to verbalautopsy.org)
#
# It shows what would change, then asks. It never deletes a file on the server: every file it
# replaces is kept in ~/site-backups/<time>/ there, and each deploy is logged in
# ~/site-backups/deploys.log with the commit it came from. Only committed, pushed files go live.
#
# Usage:
#   ./deploy.sh             show the changes, then ask
#   ./deploy.sh --dry-run   show the changes only
#   ./deploy.sh --yes       deploy without asking
#
# Needs the "verbalautopsy.org" entry in ~/.ssh/config and its key (on the maintainer's Mac).

set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"  # editors run scripts without the login PATH
cd "$(dirname "$0")"

host=verbalautopsy.org
mode=ask
case "${1:-}" in
  "") ;;
  --dry-run) mode=dry ;;
  --yes) mode=yes ;;
  *) echo "usage: $0 [--dry-run | --yes]" >&2; exit 2 ;;
esac

# The live site must match a commit that is on GitHub.
problem=""
if [ -n "$(git status --porcelain -- site redirect)" ]; then
  problem="site/ or redirect/ has uncommitted changes"
elif [ "$(git rev-list --count '@{upstream}..HEAD' 2>/dev/null || echo 1)" != 0 ]; then
  problem="this commit is not on GitHub yet (push it first)"
fi
if [ -n "$problem" ]; then
  if [ "$mode" = dry ]; then
    echo "Note: $problem; a real deploy would stop here."
  else
    echo "deploy.sh: $problem." >&2
    exit 1
  fi
fi

commit="$(git rev-parse --short HEAD)"
stamp="$(date -u +%Y%m%d-%H%M%SZ)"
targets=("site/:verbalautopsy.org" "redirect/:verbalautopsy.com" "redirect/:verbalautopsy.net")

sync() {  # sync <source folder> <server folder> [extra rsync options]
  local src="$1" dest="$2"
  shift 2
  rsync -rlpc --itemize-changes --chmod=D755,F644 --exclude=.DS_Store \
    --backup --backup-dir="../site-backups/$stamp/$dest" "$@" "$src" "$host:$dest/"
}

echo "Changes for commit $commit:"
for t in "${targets[@]}"; do
  echo "--- ${t#*:}"
  sync "${t%%:*}" "${t#*:}" --dry-run | sed 's/^/  /'
done

[ "$mode" = dry ] && exit 0
if [ "$mode" = ask ]; then
  read -r -p "Deploy these changes? [y/N] " answer
  case "$answer" in y | Y | yes) ;; *) echo "Nothing deployed."; exit 0 ;; esac
fi

for t in "${targets[@]}"; do
  sync "${t%%:*}" "${t#*:}" >/dev/null
done
# shellcheck disable=SC2029  # $stamp and $commit are meant to expand here, on the Mac
ssh "$host" "mkdir -p ~/site-backups && echo '$stamp $commit' >> ~/site-backups/deploys.log"

echo "Deployed commit $commit ($stamp). Files it replaced are in ~/site-backups/$stamp/ on the server."
for url in https://verbalautopsy.org/ https://verbalautopsy.com/ https://verbalautopsy.net/; do
  printf '  %-30s %s\n' "$url" "$(curl -s -o /dev/null -m 20 -w '%{http_code} %{redirect_url}' "$url" || echo failed)"
done
