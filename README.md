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

1. Edit the files in `site/` (one page for now: `site/index.html`). To preview, open
   `site/index.html` in a browser.
2. Commit and push to GitHub.
3. Run `./deploy.sh`. It shows what would change on the server and asks before copying. It never
   deletes a file there; every file it replaces is kept in `~/site-backups/<time>/` on the server, and
   `~/site-backups/deploys.log` records which commit went live when. It refuses to deploy files that
   are not committed and pushed, so the live site always matches a commit on GitHub.

## Licence

The page text is copyright Samuel J. Clark. The logo files (`site/logo.svg`, the icons and
`site/social-preview.png`) are under the AVA logo terms, not an open licence:
https://github.com/verbalautopsy/applyverbalautopsy/blob/main/brand/LICENSE.md

