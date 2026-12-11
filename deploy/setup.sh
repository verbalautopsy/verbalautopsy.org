#!/usr/bin/env bash
# setup.sh: set up publishing, on the server and on this Mac. Safe to run again; run it on a new
# Mac and after every change to deploy/post-receive.
#
# On the server: makes the bare repository ~/verbalautopsy.org.git if it is missing, installs
# deploy/post-receive as its hook, and makes ~/site-backups.
# Here: adds the remote "live" (that repository) and the command "git publish" (runs ./publish).
#
# Needs the "verbalautopsy.org" entry in ~/.ssh/config and its key (MAINTAINING.md, "A new Mac").

set -euo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"  # editors run scripts without the login PATH
cd "$(dirname "$0")/.."

host=verbalautopsy.org  # the entry in ~/.ssh/config
ssh "$host" 'test -d verbalautopsy.org.git || {
  git init -q --bare verbalautopsy.org.git &&
  git --git-dir=verbalautopsy.org.git symbolic-ref HEAD refs/heads/main; }
mkdir -p site-backups'
rsync -c --chmod=F755 deploy/post-receive "$host:verbalautopsy.org.git/hooks/post-receive"
git remote get-url live >/dev/null 2>&1 || git remote add live "$host:verbalautopsy.org.git"
git config alias.publish '!./publish'
echo "Set up. Publish with: git publish   (or ./publish; ./publish --dry-run to preview)"
