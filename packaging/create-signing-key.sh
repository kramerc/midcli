#!/bin/sh
# One-time bootstrap, run in an ephemeral Debian container with /out mounted
# outside the checkout. Only public files belong in the source repository.
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends gnupg >/dev/null
export GNUPGHOME=$(mktemp -d)
chmod 700 "$GNUPGHOME"
trap 'gpgconf --kill gpg-agent; rm -rf "$GNUPGHOME"' EXIT
gpg --batch --pinentry-mode loopback --passphrase '' \
    --quick-generate-key 'midcli APT archive <41898282+kramerc@users.noreply.github.com>' ed25519 sign 2y
fingerprint=$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1 == "fpr" { print $10; exit }')
printf '%s\n' "$fingerprint" > /out/apt-key.fingerprint
gpg --batch --export-options export-minimal --armor --export "$fingerprint" > /out/apt-key.asc
gpg --batch --pinentry-mode loopback --passphrase '' --armor --export-secret-keys "$fingerprint" > /out/private.asc
