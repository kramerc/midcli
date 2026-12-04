#!/bin/sh
set -eu
repo=${1:?repository URL required}
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends ca-certificates curl
install -d -m 0755 /etc/apt/keyrings
if [ "$repo" = file:/repository ]; then
    cp /repository/midcli-archive-keyring.asc /etc/apt/keyrings/midcli.asc
else
    curl -fsSL "$repo/midcli-archive-keyring.asc" -o /etc/apt/keyrings/midcli.asc
fi
checks=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cmp "$checks/apt-key.asc" /etc/apt/keyrings/midcli.asc
chmod 0644 /etc/apt/keyrings/midcli.asc
cat > /etc/apt/sources.list.d/midcli.sources <<EOF
Types: deb
URIs: $repo
Suites: trixie
Components: main
Signed-By: /etc/apt/keyrings/midcli.asc
EOF
apt-get update
apt-cache policy python3-midcli python3-truenas-api-client
apt-get install -y python3-midcli
cd /tmp
cli --help
midclt --help
python3 -c 'import midcli.__main__, truenas_api_client'
