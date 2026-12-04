#!/bin/sh
set -eu
# Run inside debian:13-slim as root; the checkout is mounted at /src.
export DEBIAN_FRONTEND=noninteractive
git config --global --add safe.directory /src
build_stamp=$(git -C /src show -s --format=%cd --date=format:%Y%m%d%H%M%S HEAD)
build_commit=$(git -C /src rev-parse --short=12 HEAD)
export SOURCE_DATE_EPOCH=$(git -C /src show -s --format=%ct HEAD)
apt-get update
apt-get install -y --no-install-recommends build-essential debhelper dh-python \
  pybuild-plugin-pyproject python3-all python3-setuptools python3-wheel \
  python3-argparse-manpage python3-websocket python3-click python3-prompt-toolkit \
  python3-prettytable python3-pyparsing python3-requests python3-yaml python3-pytest git ca-certificates
mkdir -p /build /src/dist
git clone https://github.com/truenas/api_client.git /build/api_client
git -C /build/api_client checkout --detach 1a41d6656542b69ad1be4047e587f2b3e1fd3928
cd /build/api_client
# Fix the missing comma in upstream's runtime dependency list.
sed -i 's/Depends: python3-websocket$/Depends: python3-websocket,/' debian/control
sed -i 's/debhelper-compat (= 12)/debhelper-compat (= 13)/' debian/control
dch_version="28.0.0~dev0+git20261204.1a41d66-1~deb13u1+git${build_stamp}.${build_commit}"
sed -i "1s/(.*)/($dch_version)/" debian/changelog
dpkg-buildpackage -us -uc -b
apt-get install -y /build/python3-truenas-api-client_*.deb
mkdir /build/midcli
cp -a /src/. /build/midcli/
cd /build/midcli
rm -rf .git dist
sed -i "1s/(.*)/(0.0+git${build_stamp}.${build_commit}-1~deb13u1)/" debian/changelog
dpkg-buildpackage -us -uc -b
# Exercise the installed packages from outside the source tree.
cd /tmp
apt-get install -y /build/python3-midcli_*.deb
cli --help
midclt --help
python3 -c 'import midcli.__main__, truenas_api_client'
cd /build/midcli
FAKE_ENV=1 python3 -m pytest -q tests/
cp /build/*.deb /src/dist/
cd /src/dist
sha256sum ./*.deb > SHA256SUMS
