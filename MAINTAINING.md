# Maintaining verbalautopsy.org

How the website is built, published, checked and undone, and why it is set up this way. Written on
2026-12-11 by Claude with Sam, when the site was set up. Update it with every change to the set-up.

## In brief

verbalautopsy.org is the home of AVA ("apply verbal autopsy") and its family of projects. It is a
static site on DreamHost. This repository holds everything that goes on the server. Publishing
is a git push: `git publish` pushes `main` to GitHub and to a bare repository on the server, whose
hook copies the files into the web folders. It then checks every address from outside. Every
version of the site is a commit. Every file a publish replaces or deletes on the server is also
kept in a backup folder there.

## Everyday: change and publish

1. Edit the files in `site/`. To preview, open `site/index.html` in a browser (its links are
   relative, so it works from disk). For a phone-sized view, use the browser's developer tools
   (device mode).
2. Commit on `main`.
3. Run `git publish` (or `./publish`). It:
   - refuses to run off `main` or with uncommitted changes, so the live site always matches a
     commit on GitHub;
   - shows which files will change on the live site;
   - pushes to GitHub (`origin`), then to the server (`live`);
   - runs `deploy/check.sh` and reports each check.

   `./publish --dry-run` shows what would change and publishes nothing.

The server's lines in the push output start with `remote:`. In them, `>f+++++++++` is a new file,
`>fcs…` a changed one, and `*deleting` a file that a publish removed (it is kept in the backups).

## Undoing a change

- **The normal way:** `git revert <commit>`, then `git publish`. The undo is itself a commit, so the
  history stays honest and GitHub and the live site stay in step.
- **In an emergency** (put an older version live at once): `git push --force live <commit>:main`.
  The live site then differs from GitHub. Follow it with a proper revert and `git publish`.
- **Files outside git:** every publish moves the files it replaces or deletes to
  `~/site-backups/<time>/<folder>/` on the server. To restore one, copy it back with
  `ssh verbalautopsy.org cp …`. Use git for anything git holds.
- **What is live now:** `git fetch live && git log -1 live/main`, or
  `ssh verbalautopsy.org cat site-backups/deploys.log` (time and commit of every publish).

## How it works

```
this repository, on the Mac
   │  git publish   (./publish)
   ├─► origin: github.com/verbalautopsy/verbalautopsy.org      the public record
   └─► live:   ~/verbalautopsy.org.git on the server (bare repository)
                 └─ hooks/post-receive   (the file deploy/post-receive here)
                      ├─ site/      → ~/verbalautopsy.org/    https://verbalautopsy.org
                      ├─ redirect/  → ~/verbalautopsy.com/    301 to verbalautopsy.org
                      └─ redirect/  → ~/verbalautopsy.net/    301 to verbalautopsy.org
```

**The hook,** for each push to `main`:
- exports `site/` and `redirect/` from the pushed commit (`git archive`) into a temporary folder;
- copies each into its web folder with rsync;
  - rsync compares files by checksum and writes only those that differ;
  - it deletes files that are no longer in the repository;
  - it moves everything it replaces or deletes to `~/site-backups/<time>/`;
  - it never touches `.dh-diag` (DreamHost's diagnostics link) or `.well-known/` (used when the
    certificates renew);
- logs the time and commit in `~/site-backups/deploys.log`.

A push to any other branch is stored and not published; deleting a branch changes nothing live.
Run with `DRY_RUN=1` on the server, the hook shows what it would change and changes nothing.

**Why not samclark.net's one-line hook** (`git checkout -f` into the web folder)? Here, two folders
of the repository feed three web folders, and every replaced or deleted file is kept, which
`checkout -f` does not do. The idea is the same: publishing is a push.

| Path | What it is |
|---|---|
| `site/` | Everything served at https://verbalautopsy.org |
| `site/.htaccess` | One address for every page: www and http redirect to https://verbalautopsy.org, keeping the path |
| `redirect/.htaccess` | For .com and .net: every address redirects (301) to the same path on verbalautopsy.org |
| `publish` | The publish command (`git publish` runs it) |
| `deploy/post-receive` | The server hook; install changes with `deploy/setup.sh` |
| `deploy/setup.sh` | Sets up publishing: the server's repository and hook, the `live` remote and the `git publish` alias. Safe to run again |
| `deploy/check.sh` | Checks the live site from outside |

## The server

- **DreamHost shared hosting.** One DreamHost user hosts all three domains and has SSH access.
  It is separate from the samclark.net and openva.net users, so a problem in one site cannot
  touch the others. The user's name and the server's name are in the private project notes
  (`docs/decisions.md` in the private ava-dev repository), not here.
- **Reached as `ssh verbalautopsy.org`,** an entry in `~/.ssh/config` with its own key (below).
- **Home folder:**

  | Folder | What it is |
  |---|---|
  | `~/verbalautopsy.org/`, `~/verbalautopsy.com/`, `~/verbalautopsy.net/` | The web folders (written only by the hook) |
  | `~/verbalautopsy.org.git/` | The bare repository that `git publish` pushes to |
  | `~/site-backups/` | Files replaced or deleted by each publish, by time, and `deploys.log` |
  | `~/logs/<domain>/http/`, `~/logs/<domain>/https/` | DreamHost's access and error logs |

- **Tools on the server:** git 2.43 and rsync 3.2 (checked 2026-12-11).

## The domains

- **verbalautopsy.org, .com and .net** were registered at DreamHost on 2026-12-10, with the
  registrar lock on and DreamHost's name servers. Keep auto-renew on for all three (check in the
  panel).
- **All three are fully hosted**, each with its own certificate. Only .org serves pages; .com and
  .net redirect.
- **One canonical address:** https://verbalautopsy.org, without www. Everything else gets a
  permanent (301) redirect to the same path there. On .com and .net a plain http address takes two
  steps: DreamHost first sends it to https on the same domain, then `redirect/.htaccess` sends it
  on to .org.
- **Why .com and .net are fully hosted rather than set to DreamHost's "Redirect":** a redirect-only
  domain has no certificate of its own. On 2026-12-11, https://verbalautopsy.com showed DreamHost's
  generic certificate, which browsers reject with a warning.
- **The www setting** in DreamHost's panel is not needed: `site/.htaccess` handles www.
- **Certificates:** Let's Encrypt, issued and renewed by DreamHost for all six names (each domain
  with and without www). Each lasts 90 days and is renewed automatically before it expires; the
  first ones expire on 2027-03-11. `deploy/check.sh` fails if any has less than 14 days left,
  which would mean renewal has failed.
- **Mail:** only verbalautopsy.org has mail; see "Mail" below.

## Mail

- **Three mailboxes** at DreamHost (Sam chose separate mailboxes over one inbox with aliases, for
  the cleanest separation; his DreamHost plan includes unlimited mailboxes):

  | Address | For | On the page |
  |---|---|---|
  | help@verbalautopsy.org | General help with AVA | Yes |
  | info@verbalautopsy.org | General information about AVA and its related projects | Yes |
  | issue@verbalautopsy.org | Reporting an issue (a problem, a mistake or a suggestion) | Yes |

  Each is a mailbox with its own password, made in the panel under Mail, Manage Email. The
  passwords are Sam's, kept in his password manager. When the issue system exists, it can take over
  issue@ by reading that mailbox.
- **Reading and sending:** in Apple Mail, one account per address (Mail, Add Account, Other Mail
  Account), with the full address as the user name:
  - incoming: `imap.dreamhost.com`, IMAP, SSL, port 993;
  - outgoing: `smtp.dreamhost.com`, SSL, port 465.
- **DNS records, added by DreamHost when the first mailbox was made:**
  - the mail servers (MX): `mx1.dreamhost.com` and `mx2.dreamhost.com`;
  - SPF: `v=spf1 mx include:netblocks.dreamhost.com include:relay.mailchannels.net -all`, which
    lists the servers allowed to send as verbalautopsy.org;
  - DKIM: the key at `dreamhost._domainkey`, which lets receivers check a signature on each message.

  For several minutes after the mailboxes were made, DreamHost rewrote the domain's DNS more than
  once, and SPF and DKIM briefly disappeared. Wait for its name servers to agree before testing.
- **DMARC (to add):** a TXT record `_dmarc` with `v=DMARC1; p=quarantine;`. It tells receivers to
  treat mail that fails SPF and DKIM while claiming to be from verbalautopsy.org as spam. Any other
  service that will send as verbalautopsy.org (for example, the issue system's notifications) must
  be set up for SPF and DKIM first, or its mail will be marked as spam.
- **.com and .net send no mail.** Two TXT records on each say so, and stop forged senders:
  `v=spf1 -all` on the domain, and `v=DMARC1; p=reject;` on `_dmarc` (to add).
- **Tested 2026-12-11:**
  - messages from one new address to all three, and from work@samclark.net to all three, all
    arrived;
  - still to test: delivery to an outside provider such as Gmail, with SPF, DKIM and DMARC shown
    as PASS ("Show original").
- **Spam:** the addresses are on the public page, so they will get spam. DreamHost filters it
  (each address's junk settings are in the panel).

## SSH, and setting up a new Mac

1. Make a key, with a passphrase:
   `ssh-keygen -t ed25519 -f ~/.ssh/verbalautopsy_org -C "verbalautopsy.org (<which Mac>)"`
2. Add this entry to `~/.ssh/config`, with the DreamHost user from the private notes:
   ```
   Host verbalautopsy.org
   	HostName verbalautopsy.org
   	User <DreamHost user>
   	PreferredAuthentications publickey
   	IdentityFile ~/.ssh/verbalautopsy_org
   	IdentitiesOnly yes
   	UseKeychain yes
   	AddKeysToAgent yes
   ```
   `IdentitiesOnly` makes ssh offer only this key. `UseKeychain` keeps the passphrase in the macOS
   keychain, so scripts and Claude can connect without seeing the key or the passphrase.
3. Put the key on the server, once, with the DreamHost user's password (the `-o` part is needed
   because the entry allows only keys):
   `ssh-copy-id -i ~/.ssh/verbalautopsy_org.pub -o PreferredAuthentications=password,keyboard-interactive verbalautopsy.org`
4. Test: `ssh verbalautopsy.org 'echo connected'`.
5. Clone this repository and run `deploy/setup.sh`.

To let another person or machine publish, add its public key as a line in `~/.ssh/authorized_keys`
on the server; to stop it, delete that line.

## The page

- **One page,** `site/index.html`. It's plain HTML and CSS, with no scripts and nothing loaded
  from other sites (no web fonts, analytics or trackers), so it is fast, private and has nothing
  to update.
- **Light and dark colours** follow the visitor's setting. It was checked at desktop and phone widths
  in both.
- **The images are AVA's logo files,** from the `brand/` folder of
  `verbalautopsy/applyverbalautopsy`:
  - `logo.svg` (the full sticker, `ava-gates-full.svg`);
  - `favicon.ico`, `favicon.svg` and `apple-touch-icon.png`;
  - `social-preview.png`, the image shown when the link is shared (`og:image`).

  They are under the AVA logo terms, not an open licence.
- **Links:** relative, so the page previews from disk. The canonical address and `og:image` are
  absolute, as they must be.
- **The wording** was agreed with Sam on 2026-12-11. The footer calls him "leader of the openVA
  Team". On 2026-12-12 Sam asked for the page to say that AVA is coming in 2027 (the opening
  paragraph, the heading over the list, and both descriptions).

## Checks

`deploy/check.sh` (run by every publish; run it any time):
- the page answers 200 and contains "apply verbal autopsy";
- the logo, icons and social image load, with the right types;
- 11 other forms of the address end, each by a 301 first, at the same path on
  https://verbalautopsy.org;
- the certificates of all six names have at least 14 days left;
- verbalautopsy.org's mail records (MX, SPF, DKIM) exist. DMARC and the "no mail" records of .com
  and .net are shown as notes while missing. These checks ask each domain's own name server,
  because resolvers can serve stale answers for minutes (Tailscale's and Cloudflare's both did on
  2026-12-11).

By hand, after a change people will see:
- open the site on a computer and a phone, in light and dark mode;
- paste the link into a message or post composer, to see the preview card;
- read the error log:
  `ssh verbalautopsy.org tail ~/logs/verbalautopsy.org/https/error.log`.

## History

- **2026-12-10:** verbalautopsy.org, .com and .net registered at DreamHost.
- **2026-12-11:**
  - the three domains hosted under one new DreamHost user with SSH, with Let's Encrypt
    certificates;
  - the SSH key and `~/.ssh/config` entry made;
  - the redirects written;
  - this repository created;
  - the first page made;
  - publishing set up as a git push (bare repository and hook), with `git publish` and
    `deploy/check.sh`;
  - first publish at 18:53 UTC (commit `61acb20`), with every check passing;
  - mailboxes help@, info@ and issue@verbalautopsy.org made, tested, and listed on the page under
    Contact.
- **2026-12-12:** the page says AVA is coming in 2027, and that 0.0.1 is a first release that sets
  up AVA's code and package repositories (Sam).

## Still to do

- **Mail records:** DMARC for verbalautopsy.org, and the "no mail" records for .com and .net (see
  "Mail"); then the outside delivery test.
- **HSTS and other security headers.** HSTS tells browsers to use https for this domain always,
  even when someone types http. Explain it to Sam and let him decide before adopting it: once
  sent, browsers remember it for the time it names.
- **The GitHub organisation's website field:** set it to https://verbalautopsy.org (organisation
  settings, Profile).
- **Later, as AVA grows:** downloads, the manual, the update manifest for the program, and the
  issue system. The issue system needs server-side code, and where it is hosted is decided in phase
  1.
