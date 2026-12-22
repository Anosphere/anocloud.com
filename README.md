# anocloud.com

The public site of the anoSphere, https://anocloud.com: one page that says what the anoSphere is, what is in the wallet and how to join, and that leads to the wallet. Two more pages hold the wallet's Terms of Service and its Privacy Policy, at https://anocloud.com/terms/ and https://anocloud.com/privacy/: the wallet links to them, and so does the foot of the first page. The wallet itself is only ever at https://wallet.anocloud.com.

## What is here

- `public/index.html`: the page. It is one file, with its style rules and its logo inside it. It runs no script and loads nothing from another server. The wallet screens on it are drawings with made-up content.
- `public/terms/index.html` and `public/privacy/index.html`: the wallet's Terms of Service and its Privacy Policy. Each is one file like the page, with its style rules and the logo inside it, and it runs no script and loads nothing from another server. A document's words are changed in its file. The date under its title is the date from which it is in force. The two documents carry one date: a change of either document gets a new date on both pages.
- `public/favicon.ico`: the icon that a browser shows in its tab. It is the wallet's own icon.
- `deploy/nginx/anocloud.conf`: nginx's settings for the site, for the two wallet servers. The comment at its top says what each part is for.
- `scripts/install-system-files.sh`: puts those settings in place on a wallet server.

Everything in `public/` is served as it is. Nothing outside `public/` is served.

## How it is served

nginx on the two wallet servers, wallet1 and wallet2, serves the folder `public/` of a clone of this repository. The clone lies at `/var/www/anocloud.com` on each server. No program runs for the site, and no request of it reaches the wallet's programs. https://www.anocloud.com is sent on to https://anocloud.com.

The site shares the servers' nginx with the wallet, and nothing else. Its settings are a file of their own, which nginx reads beside the wallet's; the wallet's file is `deploy/nginx/wallet.conf` of the wallet's repository, `Anosphere/anoswallet`. The comment at the top of `deploy/nginx/anocloud.conf` names the three things of that file that the site leans on. The wallet's repository holds nothing of the site.

The site has a certificate of its own on each server, for anocloud.com and www.anocloud.com, at `/etc/anocloud.com/tls/fullchain.pem` and `/etc/anocloud.com/tls/key.pem`. acme.sh, the program that renews the wallet's certificate on each server, renews this one too.

With every answer nginx sends a content policy: a browser runs no script on the site, and takes style rules, pictures and fonts only from the site itself and from the page. A page that needs more needs that line of `deploy/nginx/anocloud.conf` changed first.

## Changing the page

Change the files in `public/`, commit, and bring the commit onto GitHub's `main`. Then, as root on wallet1 and on wallet2:

    git -C /var/www/anocloud.com pull --ff-only

Nothing is built and nothing is restarted. A browser keeps a page for ten minutes, so a change reaches every visitor within ten minutes of the second pull.

## Changing nginx's settings

After a pull that changed `deploy/nginx/anocloud.conf`, as root on each server:

    sh /var/www/anocloud.com/scripts/install-system-files.sh

The script has nginx test the settings before nginx reads them. If nginx refuses them, the script puts the settings of before back and says so. It restarts nothing.

## Setting up a server

As root, once. First the clone, and the script, which makes the certificate's folder and says that the site is skipped until the certificate is there:

    git clone https://github.com/Anosphere/anocloud.com.git /var/www/anocloud.com
    sh /var/www/anocloud.com/scripts/install-system-files.sh

Then the certificate, from Let's Encrypt with acme.sh, proved through a record at deSEC as the wallet's is. The deSEC token that acme.sh uses on the server has to be allowed to write the TXT records `_acme-challenge` and `_acme-challenge.www` of the domain.

    /root/.acme.sh/acme.sh --issue --dns dns_desec --dnssleep 180 -d anocloud.com -d www.anocloud.com
    /root/.acme.sh/acme.sh --install-cert -d anocloud.com --ecc --key-file /etc/anocloud.com/tls/key.pem --fullchain-file /etc/anocloud.com/tls/fullchain.pem --reloadcmd "chmod 600 /etc/anocloud.com/tls/key.pem && systemctl reload nginx"

Then the script once more. It installs the site's settings and has nginx read them:

    sh /var/www/anocloud.com/scripts/install-system-files.sh

The wallet's own nginx site has to be on the server before that, because the site leans on it.
