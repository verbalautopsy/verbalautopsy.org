#!/usr/bin/env bash
# check.sh: check the live site from outside, the way a visitor reaches it.
#
#   - https://verbalautopsy.org/ answers 200 with the AVA page; its logo and icons load;
#   - every other form of the address (http, www, .com, .net) ends, by permanent (301) redirects,
#     at the same path on https://verbalautopsy.org;
#   - each domain's certificate is valid for at least 14 more days (Let's Encrypt renews at 30);
#   - verbalautopsy.org's mail records exist (mail servers, SPF, DKIM), and the records that
#     protect the domains from forged mail (DMARC; "no mail" on .com and .net) are noted if missing.
#
# Prints one line per check and exits 1 if any required check fails. ./publish runs it after
# every publish.

set -uo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

site=https://verbalautopsy.org
failures=0
pass() { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; failures=$((failures + 1)); }
note() { printf '  note  %s\n' "$1"; }

# expect <url> <status> [content-type prefix] [text the body must contain]
expect() {
  local url=$1 want=$2 type=${3:-} text=${4:-} got body
  body=$(mktemp)
  got=$(curl -s -m 20 -o "$body" -w '%{http_code} %{content_type}' "$url") || got="no answer"
  if [ "${got%% *}" != "$want" ]; then
    fail "$url: $got (wanted $want)"
  elif [ -n "$type" ] && [[ ${got#* } != "$type"* ]]; then
    fail "$url: type ${got#* } (wanted $type)"
  elif [ -n "$text" ] && ! grep -q -F "$text" "$body"; then
    fail "$url: the page lacks \"$text\""
  else
    pass "$url: $want${type:+ $type}"
  fi
  rm -f "$body"
}

# redirects <url> <final url>: the first answer is a 301, and the chain ends at <final url>
redirects() {
  local url=$1 final=$2 first end
  first=$(curl -s -m 20 -o /dev/null -w '%{http_code}' "$url") || first="no answer"
  end=$(curl -s -L -m 30 -o /dev/null -w '%{url_effective}' "$url") || end="no answer"
  if [ "$first" != 301 ]; then
    fail "$url: first answer $first (wanted 301)"
  elif [ "$end" != "$final" ]; then
    fail "$url: ends at $end (wanted $final)"
  else
    pass "$url -> $final"
  fi
}

# certificate <host>: valid now and for at least 14 more days
certificate() {
  local host=$1 cert
  cert=$(echo | openssl s_client -connect "$host:443" -servername "$host" 2>/dev/null)
  if ! openssl x509 -noout -checkend $((14 * 86400)) >/dev/null 2>&1 <<<"$cert"; then
    fail "$host: certificate missing, invalid or expiring within 14 days"
  else
    pass "$host: certificate valid until $(openssl x509 -noout -enddate <<<"$cert" | cut -d= -f2)"
  fi
}

echo "The page"
expect "$site/" 200 text/html "apply verbal autopsy"
expect "$site/logo.svg" 200 image/svg+xml
expect "$site/favicon.ico" 200
expect "$site/favicon.svg" 200 image/svg+xml
expect "$site/apple-touch-icon.png" 200 image/png
expect "$site/social-preview.png" 200 image/png

echo "Redirects (each to the same path on $site)"
redirects http://verbalautopsy.org/a/b "$site/a/b"
redirects https://www.verbalautopsy.org/a/b "$site/a/b"
redirects http://www.verbalautopsy.org/ "$site/"
for domain in verbalautopsy.com verbalautopsy.net; do
  for prefix in https:// http:// https://www. http://www.; do
    redirects "$prefix$domain/a/b" "$site/a/b"
  done
done

echo "Certificates"
for host in verbalautopsy.org www.verbalautopsy.org verbalautopsy.com www.verbalautopsy.com \
  verbalautopsy.net www.verbalautopsy.net; do
  certificate "$host"
done

# record <required|advised> <label> <type> <name> <text the record must contain>
# Asks the domain's own name server, which holds the current records. Resolvers cache answers,
# including "no such record", for minutes: on 2026-12-11 Tailscale's 100.100.100.100 and then
# Cloudflare's 1.1.1.1 both served stale answers while DreamHost was adding the mail records.
record() {
  local level=$1 label=$2 type=$3 name=$4 text=$5 zone ns got
  zone=$(awk -F. '{print $(NF-1) "." $NF}' <<<"$name")
  ns=$(dig +short NS "$zone" @1.1.1.1 | head -n 1)
  got=$(dig +short "$type" "$name" "@${ns:-1.1.1.1}" | tr '\n' ' ')
  if [[ $got == *"$text"* ]]; then
    pass "$label"
  elif [ "$level" = required ]; then
    fail "$label: $type $name has no \"$text\" (found: ${got:-nothing})"
  else
    note "$label: not set yet ($type $name should contain \"$text\")"
  fi
}

echo "Mail"
record required "verbalautopsy.org: mail servers (MX)" MX verbalautopsy.org "mx"
record required "verbalautopsy.org: SPF" TXT verbalautopsy.org "v=spf1"
record required "verbalautopsy.org: DKIM" TXT dreamhost._domainkey.verbalautopsy.org "v=DKIM1"
record advised "verbalautopsy.org: DMARC" TXT _dmarc.verbalautopsy.org "v=DMARC1"
for domain in verbalautopsy.com verbalautopsy.net; do
  record advised "$domain: no mail (SPF)" TXT "$domain" "v=spf1 -all"
  record advised "$domain: no mail (DMARC)" TXT "_dmarc.$domain" "p=reject"
done

if [ "$failures" -gt 0 ]; then
  echo "$failures check(s) failed."
  exit 1
fi
echo "All checks passed."
