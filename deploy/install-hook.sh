#!/usr/bin/env bash
# install-hook.sh: set up, or update, the server side of publishing by git push.
#
# On the server: makes the bare repository ~/verbalautopsy.org.git if it is missing and installs
# deploy/post-receive as its hook. Here: adds the remote "live" if it is missing. Safe to run again;
# run it after every change to deploy/post-receive.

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
echo "Hook installed. Publish with: git push live main"
