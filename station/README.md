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
| `aws/s3-media.yaml` | CloudFormation for the private S3 music bucket and a least-privilege IAM user |
| `aws/deploy.sh` | Deploys that stack and prints the values to paste into AzuraCast |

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
4. **Upload music.** If your library is on S3, set that up first (see [Music library on Amazon S3](#music-library-on-amazon-s3)). Use **Music Files** in the station's panel for a few tracks. For a whole library, use SFTP on port 2022 (create an SFTP user under the station first).
5. **Build playlists.** A default rotation playlist plus any scheduled blocks (for example, a Friday night show). Rotation, weighting and time slots are all set per playlist.
6. **Start the station** and play the public page to test it.

## Music library on Amazon S3

The station's media lives in a private S3 bucket instead of the server's disk. `aws/s3-media.yaml` is a CloudFormation template that creates:

- **The bucket**, with all public access blocked, encryption on, and HTTPS required. It also keeps old versions of replaced or deleted files for 30 days, so a mistaken delete can be undone. The bucket is kept even if the stack is deleted.
- **An IAM user, `azuracast-<bucket>`,** that can only list, read, write and delete files in that one bucket.
- **An access key for that user,** stored in Secrets Manager instead of being printed in stack outputs.

### 1. Create the bucket

You need the AWS CLI v2, signed in with permission to create stacks, buckets, IAM users and secrets.

```bash
cd station/aws
./deploy.sh <globally-unique-bucket-name> <region>
# e.g. ./deploy.sh wayl-station-media us-east-2
```

It prints the six values AzuraCast asks for. Run it again any time to print them again.

### 2. Point AzuraCast at it

1. Go to **Administration → Storage Locations** (`https://<domain>/admin/storage_locations`).
2. Edit the **Station Media** location for your station (or add one). Choose **Remote: S3 Compatible**.
3. Paste in the Access Key ID, Secret Key, Endpoint, Region and Bucket Name, set API Version to `latest`, and save.
4. If you added a new location instead of editing, open the station's settings and select it as the media storage location.

### 3. Upload music

- **A few files:** use **Music Files** in the station's panel as usual. They go to the bucket.
- **A whole library:** sync it straight to the bucket, then let AzuraCast pick it up on its next media scan.

  ```bash
  aws s3 sync ~/Music/station s3://<bucket>/ --exclude ".DS_Store"
  ```

### Cost notes

- **Storage:** S3 Standard is about $0.023 per GB-month, so 10,000 songs (~100 GB) is about $2–3 a month.
- **Data transfer:** AzuraCast downloads tracks from S3 to process and play them. If the server runs **outside AWS**, that's internet egress at roughly $0.09/GB, which can come to several dollars or more a month for a busy rotation. Running AzuraCast on an EC2 instance **in the same region** makes that transfer free.
- **Secrets Manager:** about $0.40 a month for the stored key.

### Rotating the key

Rotate the key if it leaks or once a year. Create a new key for the IAM user, update the storage location in AzuraCast, then delete the old key in IAM. The copy in Secrets Manager is only a convenience. Update it or ignore it.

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
