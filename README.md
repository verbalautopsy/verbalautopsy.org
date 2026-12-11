# verbalautopsy.org

The website of AVA ("apply verbal autopsy") and its family of projects, hosted at DreamHost.

| Folder | Served at | Server folder |
|---|---|---|
| `site/` | https://verbalautopsy.org | `~/verbalautopsy.org/` |
| `redirect/` | verbalautopsy.com and verbalautopsy.net, which redirect every address to the same path on verbalautopsy.org | `~/verbalautopsy.com/`, `~/verbalautopsy.net/` |

The server is reached over SSH with a key kept on the maintainer's Mac. Every address has a Let's
Encrypt certificate, which DreamHost renews.

`site/.htaccess` makes https://verbalautopsy.org the one address for every page: www and plain
http redirect there permanently (301), keeping the path.

## Changing the site

Publishing is a git push, as for samclark.net. The repository has two remotes: `origin` (GitHub)
and `live`, a bare repository on the server whose hook publishes every push to `main`.

1. Edit the files in `site/` (one page for now: `site/index.html`). To preview, open
   `site/index.html` in a browser.
2. Commit, then push to GitHub: `git push`.
3. Publish: `git push live main`. To see first what will change on the live site:
   `git fetch live && git diff --stat live/main main`.

The hook (`deploy/post-receive`) copies `site/` to verbalautopsy.org and `redirect/` to .com and
.net. It never loses a file: everything a push replaces or deletes on the server is moved to
`~/site-backups/<time>/` there, and `~/site-backups/deploys.log` records which commit went live
when. Pushes to other branches are stored, not published.

Setting up a new Mac, or changing the hook: run `deploy/install-hook.sh`. It makes the server's
repository if it is missing, installs the hook and adds the `live` remote. It needs the
`verbalautopsy.org` entry in `~/.ssh/config` and its key.

## Licence

The page text is copyright Samuel J. Clark. The logo files (`site/logo.svg`, the icons and
`site/social-preview.png`) are under the AVA logo terms, not an open licence:
https://github.com/verbalautopsy/applyverbalautopsy/blob/main/brand/LICENSE.md

