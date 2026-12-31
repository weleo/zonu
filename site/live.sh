#!/bin/bash
# Looks at the website as browsers and search engines get it, and changes nothing: codes, forwarding, headers, addresses.
#
#   ./site/live.sh                          after every publication
#   ./site/live.sh --old                    also the old address, once it forwards: releases/old-address
#   ./site/live.sh --other zonu.vercel.app  also that this copy stays out of search engines
#
# site/rehearse.sh asks the same of a copy on this Mac, before anything is published.
set -uo pipefail
cd "$(dirname "$0")/.."
old=; other=; via=${ZONU_VIA:-}
while [ $# -gt 0 ]; do case $1 in
  --old) old=1 ;;
  --other) shift; other=${1:?which address?} ;;
  *) echo "usage: ./site/live.sh [--old] [--other HOST]" >&2; exit 2 ;;
esac; shift; done

work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
bad=0 count=0
wrong() { echo "WRONG $1" >&2; bad=$((bad + 1)); }
same() { if [ "$2" = "$3" ]; then count=$((count + 1)); else wrong "$1: \"$2\", not \"$3\""; fi; }

# Asks once, follows nothing: ask ADDRESS. Then $code, head NAME and $work/body are what came back.
ask() {
  local host=${1#https://} path; path=/${host#*/}; host=${host%%/*}
  if [ -n "$via" ]; then set -- -H "Host: $host" "http://$via$path"; else set -- "$1"; fi
  code=$(curl -sS --max-time 60 -A "zonu-live-check" -D "$work/head" -o "$work/body" -w '%{http_code}' "$@") || code=000
}
head() { tr -d '\r' < "$work/head" | awk -v name="$1" 'BEGIN { IGNORECASE = 1 } { at = index($0, ":") } at && tolower(substr($0, 1, at - 1)) == name { sub(/^ +/, "", $0); print substr($0, at + 2) }' | tail -1; }
forwarded() { # Check the answer to the last request.
  same "$1 forwards for good" "$code" 308; same "$1 leads" "$(head location)" "$2"; same "$1 may be read by robots" "$(head x-robots-tag)" ""
}
leads() { ask "$1"; forwarded "$1" "$2"; }
fresh() { case $(head cache-control) in *immutable*) wrong "$1 may be kept although it changes" ;; *max-age=0*must-revalidate*|*no-cache*) count=$((count + 1)) ;; *) wrong "$1 has the cache rule \"$(head cache-control)\"" ;; esac; }

home=https://zo.nu
echo "Looking at $home${via:+ on this Mac}"

# ---- Pages ----

ask "$home/sitemap.xml"; same "sitemap" "$code" 200; fresh sitemap; cp "$work/body" "$work/sitemap"
pages=$(xmllint --xpath '//*[local-name()="url"]/*[local-name()="loc"]/text()' "$work/sitemap" 2>/dev/null) || wrong "the sitemap can't be read"
[ -n "$pages" ] || wrong "the sitemap is empty"
for page in $pages; do
  ask "$page"; same "$page" "$code" 200; same "$page is" "$(head content-type)" "text/html; charset=utf-8"; fresh "$page"
  same "$page may be found" "$(head x-robots-tag)$(grep -ciE '<meta name="[a-z]*(robots|bot)" content="[^"]*(noindex|none)' "$work/body")" 0
  same "canonical address of $page" "$(sed -n 's/.*<link rel="canonical" href="\([^"]*\)".*/\1/p' "$work/body")" "$page"
  for name in content-security-policy x-content-type-options referrer-policy; do [ -n "$(head $name)" ] || wrong "$page lacks $name"; done
  ask "$page?v=1"; fresh "$page?v=1"
  leads "${page}index.html?a=1" "${page#"$home"}?a=1"
  [ "$page" = "$home/" ] || leads "${page%/}?a=1" "${page#"$home"}?a=1"
done
# Without an ending or a / it would be forwarded to the address with a / first.
ask "$home/there-is-no-such-page/"; same "an address that doesn't exist" "$code" 404
same "and its page" "$(grep -c '<meta name="robots" content="noindex">' "$work/body")" 1

# ---- Files ----

# Old links may arrive on zo.nu unchanged, including a version stamp.
while read -r from to; do
  leads "$home$from" "$to"
  ask "$home$to"; same "$to" "$code" 200
  case $(head cache-control) in *immutable*) wrong "$to without a stamp is immutable" ;; esac
  query="?v=0123456789&from=ding"
  leads "$home$from$query" "$to$query"
  ask "$home$to$query"; same "$to$query" "$code" 200
  case $(head cache-control) in *max-age=31536000*immutable*) ;; *) wrong "$to$query isn't kept" ;; esac
done <<'ASSETS'
/ding.js /zonu.js
/img/ding.m4a /img/done.m4a
ASSETS

ask "$home/robots.txt"; same robots.txt "$code" 200; same "robots.txt names the sitemap" "$(grep -c "^Sitemap: $home/sitemap.xml$" "$work/body")" 1
ask "$home/changelog.xml"; same feed "$code" 200; same "feed is" "$(head content-type)" "application/atom+xml; charset=utf-8"; fresh feed
ask "$home/"; for file in $(grep -oE '/(img|fonts)?/?[a-z0-9.-]+\.(css|js|webp|woff2)\?v=[0-9a-f]{10}' "$work/body" | sort -u | sed -n '1p;$p'); do
  ask "$home$file"; same "$file" "$code" 200; case $(head cache-control) in *max-age=31536000*immutable*) ;; *) wrong "$file isn't kept: \"$(head cache-control)\"" ;; esac
done
ask "$home/releases.json"; same releases.json "$code" 200; fresh releases.json; cp "$work/body" "$work/releases.json"
jq -r '.latest as $l | (([$l | {stable, nightly} | to_entries[] | select(.value) | [.key, .value]] - [.releases[] | [.channel, .version]])[] | error("latest \(.[0]) names \(.[1]), which is not listed as one")), (.releases[] | select(.version == $l[.channel]) | . as $r | (.url | sub("https://[^/]*"; "")), (if .channel == "stable" then "/Zonu.dmg" else "/Zonu-Nightly.dmg" end) | "\(.) \($r.sizeBytes)")' "$work/releases.json" > "$work/images" || wrong "releases.json can't be followed to every disk image"
[ -s "$work/images" ] || wrong "releases.json leads to no disk image"
while read -r file size; do
  ask "$home$file"; same "$file" "$code" 200; same "$file has its size" "$(stat -f %z "$work/body")" "$size"; same "$file is" "$(head content-type)" application/x-apple-diskimage
  case $file in /downloads/*) ;; *) fresh "$file" ;; esac
done < "$work/images"

# ---- Other addresses ----

if [ -z "$via" ]; then
  code=$(curl -sS --max-time 60 -o /dev/null -w '%{http_code} %{redirect_url}' http://zo.nu/); same "http" "$code" "308 $home/"
  code=$(curl -sS --max-time 60 -o /dev/null -w '%{http_code} %{redirect_url}' https://www.zo.nu/releases/); same "www, set at Vercel under Domains" "$code" "308 $home/releases/"
fi
if [ -n "$other" ]; then
  for path in / /releases/ /changelog.xml /there-is-no-such-page/; do ask "https://$other$path"; same "$other$path stays out" "$(head x-robots-tag)" noindex; done
fi
if [ -n "$old" ]; then
  before=https://ding-gules.vercel.app list=releases/old-address/vercel.json
  # Rehearse the one-step rules strictly. The existing host also forwards paths
  # verbatim. In that case verify the exact second hop, never an arbitrary chain.
  jq -r '.redirects[] | [.source, .destination] | @tsv' $list > "$work/redirects" && [ -s "$work/redirects" ] || wrong "$list can't be read"
  while IFS=$'\t' read -r from to; do
    ask "$before$from"
    if [ -z "$via" ] && [ "$home$from" != "$to" ] && [ "$(head location)" = "$home$from" ]; then
      forwarded "$before$from" "$home$from"
      leads "$home$from" "${to#"$home"}"
    else
      forwarded "$before$from" "$to"
    fi
    ask "$to"; same "$to" "$code" 200
  done < "$work/redirects"
  leads "$before/?a=1" "$home/?a=1"
  ask "$before/Ding.dmg"; same Ding.dmg "$code" 200; same "Ding.dmg is the original" "$(shasum -a 256 "$work/body" | cut -d ' ' -f 1)" "${ZONU_OLD_SUM:-bab7ac9cbc9bf573f9575923f011cda91bccca861609fd809cea6372f008ddf1}"
  for path in /there-is-no-such-page /releases/other /img/other.webp /Ding.dmg/x; do
    ask "$before$path"
    if [ -z "$via" ] && [ "$code" = 308 ]; then
      forwarded "$before$path" "$home$path"
      ask "$home$path"
      if [ "$code" = 308 ]; then forwarded "$home$path" "$path/"; ask "$home$path/"; fi
    fi
    same "$before$path ends in 404" "$code" 404
  done
fi

[ $bad = 0 ] || { echo "$bad of $((count + bad)) are wrong." >&2; exit 1; }
echo "ok: $count things are as they should be"
