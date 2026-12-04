# midcli
NAS Command Line Interface

### Debian 13 (Trixie) packages

Install from the [signed APT repository](https://kramerc.github.io/midcli/):

```sh
sudo apt update
sudo apt install ca-certificates curl
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://kramerc.github.io/midcli/midcli-archive-keyring.asc | sudo tee /etc/apt/keyrings/midcli.asc > /dev/null
sudo chmod 0644 /etc/apt/keyrings/midcli.asc
curl -fsSL https://kramerc.github.io/midcli/midcli.sources | sudo tee /etc/apt/sources.list.d/midcli.sources > /dev/null
sudo apt update
sudo apt install python3-midcli
```

Signing key fingerprint: `2E45064FE0C5CD9E88BA13197BD7B82F9858F004`.
Signing identity: `midcli APT archive <114056+kramerc@users.noreply.github.com>`.
The key expires on December 3, 2028. Compare it with
`gpg --show-keys --with-fingerprint /etc/apt/keyrings/midcli.asc`.
APT trusts this key only for this repository through `Signed-By`.
Future updates install with `sudo apt upgrade`.

The **Debian 13 APT repository** GitHub Actions workflow builds and tests pushes to
`master`, then signs and deploys the repository to GitHub Pages. It can also be
started manually from Actions. Pull requests build and test without publishing
or accessing the signing key. Merge upstream changes into this fork's `master`
to publish updated midcli packages; the API client is updated by changing its
pinned commit and version in `packaging/build-debian13.sh`.

Package versions include the source commit timestamp and hash so new commits
upgrade correctly. The `apt-repository` branch retains published packages and
indexes, including older versions. Publishing is serialized to preserve history.
Only `master` may use the `github-pages` environment, which holds the private
`APT_SIGNING_KEY` secret. Only the public key is committed. Rotate the key before
expiry by replacing the environment secret and the public key and fingerprint
files, and distributing the new public key to existing clients. The private key
is kept only in the GitHub environment secret; the local bootstrap copy is deleted.

Build both midcli and its TrueNAS API client dependency in Debian 13:

```sh
docker run --rm -v "$PWD:/src" debian:13-slim sh /src/packaging/build-debian13.sh
```

The `dist/` directory contains two architecture-independent `.deb` packages and
`SHA256SUMS`. The GitHub Actions **Debian 13 APT repository** workflow builds the same
artifacts and runs the unit tests. Install both downloaded packages together:

```sh
sudo apt update
sudo apt install ./python3-truenas-api-client_*.deb ./python3-midcli_*.deb
cli --help
cli --url wss://nas.example.com/api/current --user USER
```

The build pins API client commit `1a41d6656542b69ad1be4047e587f2b3e1fd3928`
and corrects its Debian dependency separator. Other dependencies come from Debian
13 repositories; no system Python packages are installed with pip. The client
snapshot is from the upstream development branch. Server compatibility depends
on the TrueNAS version and API it exposes. Unit tests and command startup checks
do not test authentication or commands against a live NAS.

Software in ALPHA state, highly experimental.\
No bugs/features being accepted at the moment.


### Examples

Listing available commands in the current namespace.

```
root@freenas[~]# cli

> list
..
account
system
directoryservice
service
sharing
task
storage
network
jail
pool
vm
>
```


Creating a system tunable of variable "FOO", value "BAR" and of "RC" type.

```
root@freenas[~]# cli

> system
system> tunable
system tunable> create var=FOO value=BAR type=RC
system tunable>
```

Enabling root SSH and starting the service.

```
root@freenas[~]# cli

> service ssh update rootlogin=true
> service update id_or_name=ssh enable=true
> service start service=ssh
```
