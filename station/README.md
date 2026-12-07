# Station engine (AzuraCast)

This folder runs the radio station itself: one shared stream that every listener hears, built from the playlists and schedule you set up. It uses [AzuraCast](https://www.azuracast.com/), which bundles Icecast (the stream server), Liquidsoap (the AutoDJ), playlists, scheduling, a web player, listener stats and a public "now playing" API.

## What's here

| File | Purpose |
|---|---|
| `docker-compose.yml` | AzuraCast's official compose file, **unmodified**, so updates can replace it cleanly |
| `docker-compose.override.yml` | Our changes: only the ports one station needs (not the 150+ the official file opens) |
| `.env.example` | Ports and release channel (pinned to `stable`) |
| `azuracast.env.example` | AzuraCast app settings |
| `setup.sh` | Creates the real env files, generates a random DB password, and starts everything |

The real `.env` and `azuracast.env` are git-ignored. Never commit them.

## Server requirements

- Linux x86_64 or arm64, 2+ GB RAM (4 GB is comfortable), and enough disk for your music library
- Docker with Compose v2.24 or newer
- A domain name (for example `radio.yourdomain.com`) pointed at the server
- Ports open in the firewall: 80, 443, 2022 (SFTP), and 8000/8005/8006

## Bring it up

```bash
git clone https://github.com/WhatAreYouListeningTo/WhatAreYouListeningTo.git
cd WhatAreYouListeningTo/station
./setup.sh
```

Then open `http://<server>/` and go through the setup wizard:

1. **Create the admin account.**
2. **Create the station.** Name it, choose Icecast as the broadcast server and Liquidsoap as the AutoDJ. The station's base port is 8000. Keep it there, because that's the port the override publishes.
3. **System settings.** Enter your domain as the site's base URL, then turn on Let's Encrypt with that domain. AzuraCast gets and renews the certificate on its own.
4. **Upload music.** Use **Music Files** in the station's panel for a few tracks. For a whole library, use SFTP on port 2022 (create an SFTP user under the station first).
5. **Build playlists.** A default rotation playlist plus any scheduled blocks (for example, a Friday night show). Rotation, weighting and time slots are all set per playlist.
6. **Start the station** and play the public page to test it.

## Where listeners connect

- **Public player page:** `https://<domain>/public/<station_short_name>`
- **Stream URL (through the web server, works behind most firewalls):** `https://<domain>/listen/<station_short_name>/radio.mp3`
- **Now-playing API (for our own frontend):** `https://<domain>/api/nowplaying/<station_short_name>`

## Operations

```bash
docker compose logs -f web      # logs
docker compose pull && docker compose up -d   # manual update
```

- **Updates:** the bundled `updater` container lets you update from the web UI. It has access to the Docker socket, so it can manage containers. If you'd rather not allow that, remove it in the override and update by hand with the commands above.
- **Backups:** set up automatic backups under **Administration → Backups**. They're stored in the `backups` volume. Copy them off the server regularly.
- **Adding a second station:** it will be assigned base port 8010. Add 8010/8015/8016 to the override, or listen only through the `/listen/...` URL on 443.

## Before going public

Streaming music publicly in the US needs licenses from SoundExchange (for the recordings) and from ASCAP, BMI, SESAC and GMR (for the compositions), unless every track is your own or under a license that allows it. AzuraCast's listener reports can help with the royalty reports you'll owe.
