#!/bin/sh
# Puts the site's nginx settings in place on a wallet server and has nginx
# read them. Run as root, from the clone at /var/www/anocloud.com:
#
#   sh /var/www/anocloud.com/scripts/install-system-files.sh
#
# Every step is safe to repeat. The nginx site is installed only once the
# site's certificate exists at /etc/anocloud.com/tls and the wallet's own
# nginx site is in, which this one leans on. Until then the script says what
# is missing and changes nothing at nginx. So at the set-up of a server it
# runs twice, before and after the certificate, and again after a pull that
# changed deploy/.
#
# It restarts nothing: nginx is asked to read its settings again, which ends
# no connection. If nginx refuses the settings, they are taken out again
# before the script ends, because settings that nginx refuses would keep it
# from starting the next time, and the wallet with it.
#
# A change of the page itself needs no run of this script: the pull is
# enough.
set -eu

if [ "$(id -u)" -ne 0 ]; then
  echo "run as root: sh scripts/install-system-files.sh" >&2
  exit 1
fi

REPO="$(cd "$(dirname "$0")/.." && pwd)"
if [ ! -f "$REPO/deploy/nginx/anocloud.conf" ] || [ ! -f "$REPO/public/index.html" ]; then
  echo "deploy/nginx/anocloud.conf or public/index.html not found at $REPO; run this script from the clone of the site's repository" >&2
  exit 1
fi
if [ "$REPO" != /var/www/anocloud.com ]; then
  echo "this clone lies at $REPO, and nginx's settings name /var/www/anocloud.com; clone the repository there" >&2
  exit 1
fi

TLS=/etc/anocloud.com/tls
ACCESS_LOG=/var/log/nginx/anocloud-access.log
AVAILABLE=/etc/nginx/sites-available/anocloud
ENABLED=/etc/nginx/sites-enabled/anocloud

# 1. The TLS folder. The key file is created empty and owner-only before any
#    certificate exists, so the key lands in a file that is already 0600.
mkdir -p "$TLS"
chmod 755 "$TLS"
if [ ! -e "$TLS/key.pem" ]; then
  touch "$TLS/key.pem"
  chmod 600 "$TLS/key.pem"
fi

# 2. The access log that the site declares, created now if it is missing.
if [ ! -e "$ACCESS_LOG" ]; then
  touch "$ACCESS_LOG"
  chown root:adm "$ACCESS_LOG"
  chmod 640 "$ACCESS_LOG"
fi

# 3. The nginx site, once the wallet's site is in and both certificate files
#    are non-empty.
if [ ! -e /etc/nginx/sites-enabled/wallet ]; then
  echo "site skipped: the wallet's nginx site is not installed on this server, and this site leans on it"
  exit 0
fi
if [ ! -s "$TLS/fullchain.pem" ] || [ ! -s "$TLS/key.pem" ]; then
  echo "site skipped: no certificate at $TLS yet; put it there, then run this script again"
  exit 0
fi
before=no
if [ -f "$AVAILABLE" ]; then
  cp "$AVAILABLE" "$AVAILABLE.before"
  before=yes
fi
install -m 0644 "$REPO/deploy/nginx/anocloud.conf" "$AVAILABLE"
ln -sf "$AVAILABLE" "$ENABLED"
if ! nginx -t; then
  if [ "$before" = yes ]; then
    mv "$AVAILABLE.before" "$AVAILABLE"
    echo "nginx refuses the site's new settings: the settings of before are back in place, and nginx goes on as it was" >&2
  else
    rm -f "$ENABLED" "$AVAILABLE"
    echo "nginx refuses the site's settings: they are taken out again, and nginx goes on as it was" >&2
  fi
  exit 1
fi
rm -f "$AVAILABLE.before"
systemctl reload nginx

# 4. What happened.
echo "Installed: nginx site anocloud, which serves $REPO/public. nginx read its settings again; nothing was restarted."
