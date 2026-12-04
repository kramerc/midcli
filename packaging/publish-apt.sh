#!/bin/sh
set -eu
packages=$(realpath "${1:?package directory required}")
site=$(realpath "${2:?repository directory required}")
script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
fingerprint=$(cat "$script_dir/apt-key.fingerprint")
gpg --batch --list-secret-keys "$fingerprint" >/dev/null
mkdir -p "$site/pool/main/m/midcli" "$site/dists/trixie/main/binary-all"
for deb in "$packages"/*.deb; do
    target="$site/pool/main/m/midcli/$(basename "$deb")"
    if [ -f "$target" ]; then
        cmp "$deb" "$target" || { echo 'Package changed without a version bump' >&2; exit 1; }
    else
        cp "$deb" "$target"
    fi
done
cp "$script_dir/apt-key.asc" "$site/midcli-archive-keyring.asc"
cp "$script_dir/midcli.sources" "$site/midcli.sources"
cp "$script_dir/apt-index.html" "$site/index.html"
touch "$site/.nojekyll"
cd "$site"
apt-ftparchive packages pool > dists/trixie/main/binary-all/Packages
gzip -n -9 -c dists/trixie/main/binary-all/Packages > dists/trixie/main/binary-all/Packages.gz
architectures='all amd64 arm64 armel armhf i386 ppc64el riscv64 s390x'
for arch in $architectures; do
    [ "$arch" = all ] && continue
    mkdir -p "dists/trixie/main/binary-$arch"
    cp dists/trixie/main/binary-all/Packages "dists/trixie/main/binary-$arch/Packages"
    cp dists/trixie/main/binary-all/Packages.gz "dists/trixie/main/binary-$arch/Packages.gz"
done
rm -f dists/trixie/Release dists/trixie/InRelease dists/trixie/Release.gpg
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin='kramerc midcli' \
    -o APT::FTPArchive::Release::Label='Unofficial midcli Debian 13 packages' \
    -o APT::FTPArchive::Release::Suite=trixie \
    -o APT::FTPArchive::Release::Codename=trixie \
    -o APT::FTPArchive::Release::Architectures="$architectures" \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Description='TrueNAS midcli for Debian 13' \
    release dists/trixie > dists/trixie/Release
gpg --batch --yes --local-user "$fingerprint" --digest-algo SHA256 \
    --clearsign --output dists/trixie/InRelease dists/trixie/Release
gpg --batch --yes --local-user "$fingerprint" --digest-algo SHA256 \
    --armor --detach-sign --output dists/trixie/Release.gpg dists/trixie/Release
gpgv --keyring "$GNUPGHOME/pubring.kbx" dists/trixie/InRelease
