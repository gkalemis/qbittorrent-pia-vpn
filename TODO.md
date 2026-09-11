# Planned improvements

## Torrent-network readiness

- Delay forwarded-port synchronization until `tun0` has a usable IPv4
  address.
- After applying PIA's forwarded port, verify that qBittorrent has an IPv4
  listening socket on that port rather than only an IPv6 link-local listener.
- Treat the synchronizer as healthy only after both the qBittorrent API update
  and IPv4 listener verification succeed.
- Keep WebUI readiness separate from torrent-engine network readiness.
- Reannounce torrents after the verified listener becomes available.

## Graceful torrent lifecycle

- Before controlled container maintenance or normal host shutdown/reboot,
  record exactly which torrents are active.
- Stop those torrents through the qBittorrent API and wait until qBittorrent
  confirms their stopped state before stopping the containers.
- After startup, wait for Gluetun, qBittorrent and the port synchronizer to be
  healthy before restoring torrent activity.
- Start only torrents recorded as active; preserve torrents that the user had
  intentionally stopped.
- Provide a maintenance command so routine Compose recreation uses the same
  lifecycle.
- Integrate normal host shutdown/reboot with carefully reviewed systemd
  ordering relative to Docker.

Unexpected power loss, a forced reset or a kernel failure cannot run a
pre-stop hook. qBittorrent's own persistent resume state remains the fallback
for those events.
