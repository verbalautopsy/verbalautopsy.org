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

1. Edit the files in `site/`; preview by opening `site/index.html` in a browser.
2. Commit on `main`.
3. `git publish`: pushes to GitHub and to the server, whose hook puts the files live, then checks
   every address. `./publish --dry-run` shows what would change.

Everything else (how publishing works, undoing a change, the server, the domains, certificates,
setting up a new Mac, checks, history) is in [MAINTAINING.md](MAINTAINING.md).

## Licence

The page text is copyright Samuel J. Clark. The logo files (`site/logo.svg`, the icons and
`site/social-preview.png`) are under the AVA logo terms, not an open licence:
https://github.com/verbalautopsy/applyverbalautopsy/blob/main/brand/LICENSE.md

