# qBittorrent through Private Internet Access

Docker Compose stack that routes qBittorrent exclusively through a Private
Internet Access (PIA) VPN using Gluetun. PIA's assigned incoming port is
automatically applied to qBittorrent, followed by a tracker reannounce.

## Architecture

- **Gluetun** provides the PIA OpenVPN connection, firewall kill switch and
  DNS resolver.
- **qBittorrent** shares Gluetun's network namespace and has no independent
  route that could bypass the VPN.
- **Port-forward synchronizer** reads Gluetun's forwarded-port file, updates
  qBittorrent through its local Web API, disables UPnP/random port selection
  and reannounces torrents when the port changes.
- Only the qBittorrent WebUI is published to the configured host address. The
  PIA peer port enters through the VPN and is not a Docker host port.

## Requirements

- Docker Engine with the Compose plugin
- A PIA subscription and PIA OpenVPN credentials
- `/dev/net/tun` on the host
- Persistent host directories for configuration and downloads

## Configuration

Create the private environment file:

```bash
cp .env.example .env
chmod 600 .env
vi .env
```

Set `QBITTORRENT_WEBUI_BIND_IP` to a trusted LAN address on the Docker host.
The example uses loopback so the WebUI is not unintentionally exposed. Set the
configuration and download paths for your host, and match `PUID`/`PGID` to the
owner of those directories.

PIA credentials may differ from the credentials used to sign in to the PIA
website. Choose a nearby PIA region supporting port forwarding; Netherlands is
only an example. Keep `.env` private and never commit it.

qBittorrent stores its WebUI credentials in its persistent configuration. The
same credentials must be placed in `.env` so the synchronizer can use the local
API. Changing `.env` alone does not change qBittorrent's stored password.

## Start and verify

```bash
docker compose config --quiet
docker compose up -d
docker compose ps
```

Verify that Gluetun assigned a port and the synchronizer applied it:

```bash
docker compose exec gluetun cat /gluetun/forwarded_port
docker compose logs --tail=20 port-forward
```

Verify that qBittorrent exits through the VPN:

```bash
docker compose exec gluetun wget -qO- https://ipinfo.io/ip
docker compose exec qbittorrent curl -fsS https://ipinfo.io/ip
```

Both commands should return the same VPN address, not the host's normal public
address.

## Storage

The complete download tree is mounted at `/downloads`; qBittorrent's persistent
configuration is mounted separately at `/config`. Configure a dedicated
incomplete directory in qBittorrent, such as
`/downloads/.incomplete-qbittorrent`, to avoid conflicts with other clients.

Do not let two torrent clients manage the same active or incomplete payload.

## Operations

Stop the stack gracefully:

```bash
docker compose stop
```

When recreating Gluetun, recreate the dependent containers because they share
its network namespace:

```bash
docker compose up -d --force-recreate gluetun qbittorrent port-forward
```

The synchronizer health check becomes unhealthy when it cannot confirm the PIA
port with qBittorrent for approximately two minutes.

## Security

- `.env` and `gluetun/` are ignored because they contain credentials or VPN
  runtime state.
- Bind the WebUI only to a trusted interface and do not forward it publicly.
- Use HTTPS or a trusted reverse proxy when accessing the WebUI across an
  untrusted network.
- qBittorrent and the synchronizer share Gluetun's network namespace, with the
  Gluetun firewall acting as the network kill switch.
