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
