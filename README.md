# midcli
NAS Command Line Interface

### Debian 13 (Trixie) packages

Build both midcli and its TrueNAS API client dependency in Debian 13:

```sh
docker run --rm -v "$PWD:/src" debian:13-slim sh /src/packaging/build-debian13.sh
```

The `dist/` directory contains two architecture-independent `.deb` packages and
`SHA256SUMS`. The GitHub Actions **Debian 13 packages** workflow builds the same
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
