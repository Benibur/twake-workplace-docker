# Twake POC Repository

This repository contains the infrastructure and services for Twake POC. The system is composed of several modular components, each managed via its own `docker-compose` file.

## Architecture Overview

The POC is split into the following operational layers:

### 1. Database Layer (`twake_db`)

Centralized data storage services used by other components.

- **PostgreSQL**: Main relational database for Linshare and Meet.
- **MongoDB**: Document store for LinShare.
- **CouchDB**: Database for Cozy Stack.
- **OpenLDAP**: Directory service for user management.
- **Valkey (Redis)**: In-memory data store

### 2. Authentication & Proxy Layer (`twake_auth`)

Handles entry points and security.

- **Traefik**: Reverse proxy. Handles routing to all services via `twake-network` and manages SSL.
- **LemonLDAP::NG**: Web Single Sign-On (SSO).
- **Docker Socket Proxy**: Securely exposes the Docker socket to Traefik.

### 3. Meet Application (`meet_app`)

The video conferencing component.

- **LiveKit**: Real-time video and audio server.
- **Django Backend**: APIs and logic for meetings.
- **Frontend**: Web interface for video calls.

### 4. LinShare Application (`linshare_app`)

Secure file sharing and storage.

- **Backend**: Tomcat-based server.
- **UI User**: Web interface for general users.
- **UI Admin**: Administration web interface.
- **UI Upload Request**: Interface for external upload requests.
- **ClamAV**: Antivirus scanning for uploaded files.

### 5. Cozy Stack (`cozy_stack`)

- **Cozy Stack**: Personal cloud platform server.

### 6. OnlyOffice Application (`onlyoffice_app`)

- **OnlyOffice**: Document editing and collaboration.

### 7. Calendar Application (`calendar_app`)

- **Calendar**: Calendar application.

### 8. TMail Application (`tmail_app`)

- **TMail**: Email application.

### 9. Chat Application (`chat_app`)

Matrix-based real-time messaging.

- **Synapse**: Matrix homeserver (the protocol server).
- **Twake Chat (Tom)**: Twake's messaging frontend wrapper.
- **Federation Gateway (Fed)**: Inter-server federation bridge.
- **Chat Frontend**: Web interface.

### Component's Structure

Each component (application) in the PoC repository is defined as a separate Docker Compose project.

Every application includes:

- a docker-compose.yml file that defines its services.
- a wrapper script responsible for generating the required configuration files for those services.

The wrapper generates configuration files dynamically based on the domain specifications defined in the root .env file of the project.

## Prerequisites

### System Requirements

| Requirement | Minimum | Recommended | Verify Command |
|-------------|---------|-------------|----------------|
| Docker Engine | 20.10+ | latest | `docker --version` |
| Docker Compose | v2.0+ (plugin) | latest | `docker compose version` |
| RAM | 16 GB | 32 GB | `free -h` |
| Disk space | 30 GB free | 50 GB free | `df -h .` |
| CPU cores | 4 | 8 | `nproc` |
| openssl | any | - | `openssl version` |
| envsubst (gettext) | any | - | `envsubst --version` |

If `envsubst` is not installed:

```bash
# Ubuntu/Debian
sudo apt install gettext-base

# Fedora/RHEL
sudo dnf install gettext
```

### Kernel Configuration

OpenSearch (used by the TMail service) requires a kernel parameter increase. Set it now to avoid a failure later:

```bash
# Set for current session
sudo sysctl -w vm.max_map_count=262144

# Make permanent (survives reboot)
echo "vm.max_map_count=262144" | sudo tee -a /etc/sysctl.conf
```

Verify: `sysctl vm.max_map_count` should output `vm.max_map_count = 262144` or higher. If the value is already above 262144 (e.g. `1048576`), no change is needed.

### Docker Permissions (sudo)

`wrapper.sh` uses `sudo docker compose` for all operations. Before proceeding, ensure one of the following:

- You have passwordless sudo configured, OR
- You are prepared to enter your password when prompted, OR
- You are a member of the `docker` group (note: `wrapper.sh` still calls `sudo`, so sudo must be available)

Verify: `sudo docker info` must complete without error.

### Environment Variables

Copy the example environment file and adjust if needed:

```bash
cp .env.example .env
```

The default values work out of the box for local development with `twake.local`. Three main variables configure the domain:

- `BASE_DOMAIN` — the root domain for all services (default: `twake.local`)
- `LDAP_BASE_DN` — LDAP distinguished name, must match `BASE_DOMAIN` (e.g., `dc=twake,dc=local`)
- `MAIL_DOMAIN` — mail domain for TMail, typically the same as `BASE_DOMAIN`

If you use a custom domain, update all three values to stay consistent.

Two additional variables override Traefik's host ports (only change them if 80/443 are already in use — see [Step 2.2](#22-start-authentication--proxy-layer)):

- `TRAEFIK_HTTP_PORT` (default: `80`)
- `TRAEFIK_HTTPS_PORT` (default: `443`)

### /etc/hosts Configuration

All services run on localhost behind a reverse proxy. Add the following entries to `/etc/hosts` (requires sudo):

```
# Twake Workplace — add all lines below to /etc/hosts
# sudo nano /etc/hosts  (or your preferred editor)

# Auth, SSO, and reverse proxy
127.0.0.1  auth.twake.local
127.0.0.1  oauthcallback.twake.local
127.0.0.1  manager.twake.local
127.0.0.1  traefik.twake.local

# Account management
127.0.0.1  account.twake.local
127.0.0.1  contacts.twake.local

# Meet (video conferencing)
127.0.0.1  meet.twake.local

# LinShare (file sharing)
127.0.0.1  linshare.twake.local
127.0.0.1  admin-linshare.twake.local
127.0.0.1  upload-request-linshare.twake.local

# OnlyOffice (document editing)
127.0.0.1  onlyoffice.twake.local

# Calendar
127.0.0.1  calendar.twake.local
127.0.0.1  excal.twake.local
127.0.0.1  calendar-ng.twake.local
127.0.0.1  tcalendar-side-service.twake.local
127.0.0.1  sabre-dav.twake.local

# TMail (email)
127.0.0.1  mail.twake.local
127.0.0.1  jmap.twake.local

# Chat (Matrix-based messaging)
127.0.0.1  chat.twake.local
127.0.0.1  matrix.twake.local
127.0.0.1  tom.twake.local
127.0.0.1  fed.twake.local

# Cozy Stack — user workspaces (user1, user2, user3)
127.0.0.1  user1.twake.local
127.0.0.1  user1-home.twake.local
127.0.0.1  user1-linshare.twake.local
127.0.0.1  user1-drive.twake.local
127.0.0.1  user1-settings.twake.local
127.0.0.1  user1-mail.twake.local
127.0.0.1  user1-chat.twake.local
127.0.0.1  user1-notes.twake.local
127.0.0.1  user1-dataproxy.twake.local
127.0.0.1  user2.twake.local
127.0.0.1  user2-home.twake.local
127.0.0.1  user2-linshare.twake.local
127.0.0.1  user2-drive.twake.local
127.0.0.1  user2-settings.twake.local
127.0.0.1  user2-mail.twake.local
127.0.0.1  user2-chat.twake.local
127.0.0.1  user2-notes.twake.local
127.0.0.1  user2-dataproxy.twake.local
127.0.0.1  user3.twake.local
127.0.0.1  user3-home.twake.local
127.0.0.1  user3-linshare.twake.local
127.0.0.1  user3-drive.twake.local
127.0.0.1  user3-settings.twake.local
127.0.0.1  user3-mail.twake.local
127.0.0.1  user3-chat.twake.local
127.0.0.1  user3-notes.twake.local
127.0.0.1  user3-dataproxy.twake.local
```

Verify that `/etc/hosts` is configured correctly:

```bash
# Verify /etc/hosts is configured correctly
ping -c1 auth.twake.local
# Expected: PING auth.twake.local (127.0.0.1)
```

### Prerequisites Quick Check

Run these commands to confirm everything is set before proceeding:

```bash
# Quick prerequisite check
docker compose version        # v2.0+
openssl version               # any
envsubst --version            # any
sysctl vm.max_map_count       # 262144
sudo docker info > /dev/null  # no error
ping -c1 auth.twake.local     # 127.0.0.1
```

## SSL Certificates & CA Trust

Twake uses a self-signed Certificate Authority (CA) to issue SSL certificates for all `*.twake.local` services. The repository ships with pre-generated certificates in `twake_auth/traefik/ssl/`. When `twake_auth` starts for the first time, `compose-wrapper.sh` checks for missing certs and runs `generate-cert.sh` automatically — no manual step is needed.

Because the CA is self-signed, browsers will reject HTTPS connections unless you explicitly trust the CA **before** starting services. If you skip this step, you will encounter `NET::ERR_CERT_AUTHORITY_INVALID` errors and embedded iframes (Mail, LinShare, Chat) inside Cozy will be silently blocked.

### About the Certificates

- Cert files live in `twake_auth/traefik/ssl/`
- The root CA (`root-ca.pem`) signs a wildcard server certificate covering `*.twake.local`
- On first `twake_auth` startup, `compose-wrapper.sh` checks for missing cert files and runs `generate-cert.sh` automatically — no manual step needed
- If certs were regenerated, `compose-wrapper.sh` also restarts the reverse-proxy automatically to pick up the new certs

### Certificate Options

Choose one of the following before proceeding to the browser trust step:

**Option A: Use the pre-existing certificates**

The repository ships with valid certificates (signed March 2026, valid until June 2028). No action needed. Proceed to [Trust the CA in Your Browser](#trust-the-ca-in-your-browser) below.

**Option B: Regenerate certificates**

If you want fresh certificates, delete the existing ones. They will be regenerated automatically when `twake_auth` starts:

```bash
rm twake_auth/traefik/ssl/*.pem \
   twake_auth/traefik/ssl/*.key \
   twake_auth/traefik/ssl/*.crt \
   twake_auth/traefik/ssl/*.csr
```

After regeneration, you must redo the browser trust step below with the newly generated `root-ca.pem`.

### Trust the CA in Your Browser

Import `twake_auth/traefik/ssl/root-ca.pem` into your browser's certificate store. Do this now, before starting any services.

#### Chrome on Linux

```
Settings > Privacy and security > Security > Manage certificates
> Authorities tab > Import > select twake_auth/traefik/ssl/root-ca.pem
> Check "Trust this certificate for identifying websites" > OK
Restart Chrome.
```

If the Manage certificates option is not visible, navigate directly to `chrome://settings/certificates`.

#### Firefox on Linux

```
Settings > Privacy & Security > (scroll to Security section)
> View Certificates > Authorities tab > Import
> select twake_auth/traefik/ssl/root-ca.pem
> Check "Trust this CA to identify websites" > OK
```

### Verify Certificate Chain

After trusting the CA, confirm that the server certificate is properly signed by the root CA:

```bash
openssl verify -CAfile twake_auth/traefik/ssl/root-ca.pem twake_auth/traefik/ssl/twake-server.pem
# Expected output: twake_auth/traefik/ssl/twake-server.pem: OK
```

This step works whether you used Option A or Option B. If you used Option B, run this after `twake_auth` has started (so the new certs have been generated).

## Deployment Instructions

### 1. Create the Network

Before starting any services, create the shared network:

```bash
docker network create twake-network --subnet=172.27.0.0/16
```

On first run, this outputs a long hex network ID (success). On subsequent runs, you will see:

```
Error response from daemon: network with name twake-network already exists
```

This error is normal and expected — it means the network was already created on a previous run. No action needed.

### 2. Start Services

- Modify the .env file to update the domain name, the default is `twake.local`.
- To start the services, use the following script:

```bash
./wrapper.sh up -d
```

- If you want to start the components one by one, you can use the following commands:

```bash
./wrapper.sh up -d dirname
```

example:

```bash
./wrapper.sh up -d twake_db
```

- To see how to use the wrapper script, run:

```bash
./wrapper.sh --help
```

- If you want to start the services one by one, you can use the following commands:

#### 2.1 Start Databases

Start the database layer (8 services: LDAP, PostgreSQL, Valkey, CouchDB, MongoDB, RabbitMQ, Cassandra, MinIO):

```bash
./wrapper.sh up -d twake_db
```

This command pulls images, starts all 8 containers, and waits for each to pass its health check. **Expected wait: 3-5 minutes** (Cassandra is the slowest, with a 2-minute startup grace period).

Verify all containers are healthy:

```bash
sudo docker compose --env-file .env -f twake_db/docker-compose.yml ps
```

All 8 containers should show `healthy` in the STATUS column. If any show `unhealthy` or `starting` after 5 minutes, check its logs:

```bash
sudo docker logs <container_name> --tail 30
```

#### 2.2 Start Authentication & Proxy Layer

Traefik needs ports 80 and 443. Check if they are in use:

```bash
sudo ss -tlnp sport = :80
sudo ss -tlnp sport = :443
```

If either port is in use, choose one of:

- **Option A:** Stop the conflicting service — identify it from the `ss` output and run `sudo systemctl stop <service>` or `docker stop <container>`.
- **Option B:** Change Traefik's host ports in `.env` to avoid the conflict. For example, if port 80 is taken:
  ```
  TRAEFIK_HTTP_PORT=8080
  ```
  If port 443 is also taken:
  ```
  TRAEFIK_HTTPS_PORT=8443
  ```
  Only the host-side port changes — Traefik still listens on 80/443 internally. Access services at `https://auth.twake.local:8443` instead of `https://auth.twake.local`.

Once ports are free (or you have chosen Option B), start the auth layer:

```bash
./wrapper.sh up -d twake_auth
```

This generates LemonLDAP config, checks SSL certificates, starts 3 services (Traefik, LemonLDAP SSO, Docker socket proxy), waits for LemonLDAP to become healthy, and rotates OIDC keys. **Expected wait: 2-5 minutes** (LemonLDAP has a 2-minute startup grace period).

Verify all 3 containers are healthy:

```bash
sudo docker compose --env-file .env -f twake_auth/docker-compose.yml ps
```

All 3 containers should show `healthy` in the STATUS column.

**Verification URLs** (browser CA trust from the SSL section above must be completed first):

- `https://auth.twake.local` — SSO login portal
- `https://manager.twake.local` — LemonLDAP admin interface
- `https://traefik.twake.local` — Traefik dashboard

**Login test:** Open `https://auth.twake.local` and log in with username `user1` and password `user1`. A successful login confirms the full chain: Traefik routing → LemonLDAP SSO → LDAP authentication.

If containers show `unhealthy` after 5 minutes, check logs:

```bash
sudo docker logs <container_name> --tail 30
```

#### 2.3 Start OnlyOffice Application

```bash
./wrapper.sh up -d onlyoffice_app
```

This starts OnlyOffice Document Server and a configuration patcher. The patcher runs once to apply security settings, then exits.

**Expected wait: 3-8 minutes.** Document Server has a 60-second startup grace period. The patcher then runs `apt-get update && apt-get install` **inside the running container** to add required packages, so its duration depends on your network bandwidth — it may exceed 5 minutes on slow links. If `patcher-onlyoffice` still shows `Up` after 8 minutes, check its logs with `docker logs patcher-onlyoffice --tail 30` to confirm it is still downloading packages (expect `Get: http://archive.ubuntu.com/...` lines).

Verify containers:

```bash
docker compose --env-file .env -f onlyoffice_app/docker-compose.yml ps
```

Expected: `onlyoffice-documentserver` shows `healthy`, `patcher-onlyoffice` shows `Exited (0)`.

**Verification URL:** Open `https://onlyoffice.twake.local` in your browser — you should see the OnlyOffice welcome page.

#### 2.4 Start Meet Application

```bash
./wrapper.sh up -d meet_app
```

This builds two Docker images on first run (LiveKit server and Django backend), then starts 3 services. **Expected wait: 3-10 minutes on first run** (image builds pull dependencies; subsequent runs use cache and take ~1 minute).

Verify containers:

```bash
docker compose --env-file .env -f meet_app/docker-compose.yml ps
```

Expected: `visio-livekit` and `visio-backend` show `healthy`, `visio-frontend` shows `running`.

**Verification URL:** Open `https://meet.twake.local` in your browser — you should see the Meet video conferencing interface.

> **Note:** LiveKit binds ports 7880 and 7881 to the host for WebRTC. If another service is using these ports, Meet will fail to start. Check with `sudo ss -tlnp sport = :7880` before starting.

#### 2.5 Start LinShare Application

LinShare images are pulled from Docker Hub (`linagora/linshare-*`) — no registry login required.

```bash
./wrapper.sh up -d linshare_app
```

Verify containers:

```bash
docker compose --env-file .env -f linshare_app/docker-compose.yml ps
```

Expected: 6 containers total. `linshare_backend`, `linshare_ui-user`, `linshare_ui-admin`, and `linshare_thumbnail-server` show `healthy`. `linshare_ui-upload-request` and `linshare_clamav` show `running` (no healthcheck).

**Verification URL:** Open `https://linshare.twake.local` in your browser — you should see the LinShare login interface.

> **Notes:**
> - `linshare_thumbnail-server` pulls a ~1.85 GB image on first run — allow extra time and disk space.
> - `ui-user` currently uses image tag `6.5.4-SNAPSHOT` (development build); `backend`, `ui-admin`, and `ui-upload-request` use stable tags.

#### 2.6 Start Calendar Application

```bash
./wrapper.sh up -d calendar_app
```

This generates configuration files from templates, starts 7 services (CalDAV server, Java backend, and 5 frontend UIs), then imports the Twake CA certificate into the Java backend's trust store. **Expected wait: 3-5 minutes** (the Java backend has a 60-second startup grace period, plus a post-start CA import and restart).

Verify containers:

```bash
docker compose --env-file .env -f calendar_app/docker-compose.yml ps
```

Expected: `tcalendar-side-service` shows `healthy`. Other containers (sabre_dav, frontends) show `running` (they have no health checks).

**Verification URL:** Open `https://calendar.twake.local` in your browser — you should see the Calendar interface.

#### 2.7 Start TMail Application

```bash
./wrapper.sh up -d tmail_app
```

> **Expected wait: 3-5 minutes.** OpenSearch needs ~2 minutes to become healthy, then tmail-backend checks Cassandra, RabbitMQ, and IMAP health before passing its own health check.

**Verify containers:**

```bash
docker compose --env-file .env -f tmail_app/docker-compose.yml ps
```

Expected: `opensearch` and `tmail-backend` show `healthy`. `tmail-web` and `phpldapadmin` show `running` (no health checks).

**Verification URL:** Open `https://mail.twake.local` in your browser — you should see the TMail web email interface.

You can also verify the JMAP endpoint:

```bash
curl -sk https://jmap.twake.local/.well-known/jmap | head -5
```

#### 2.8 Start Cozy Stack

```bash
./wrapper.sh up -d cozy_stack
```

> **Expected wait: 1-2 minutes.** Cozy Stack depends on CouchDB (already running in twake_db).

**Verify containers:**

```bash
docker compose --env-file .env -f cozy_stack/docker-compose.yml ps
```

Expected: `cozyt` (cozy-stack) shows `healthy`. `patcher-cozy` shows `Exited (0)` — this is normal, it runs once to create user instances and then exits.

**Verification URL:** Open `https://user1.twake.local` in your browser — you should be redirected to the Cozy home interface.

#### 2.9 Start Chat Application

```bash
./wrapper.sh up -d chat_app
```

> **First run builds two Docker images (tom and fed). Expected wait: 5-15 minutes on first run.** Subsequent runs use the Docker layer cache and take ~1 minute.

**Verify containers:**

```bash
docker compose --env-file .env -f chat_app/docker-compose.yaml ps
```

Expected: `chat_app-synapse-1` shows `healthy`. Other containers (tom, fed, chat frontend) show `running` (they have no health checks).

**Verification URL:** Open `https://chat.twake.local/web/` in your browser — you should see the Twake Chat interface.

### 3. Verify Deployment

Check that all service groups are running with no crash loops:

```bash
docker ps --filter status=restarting
```

An empty result means no containers are in crash loops. To verify the full stack:

```bash
docker ps --format "{{.Names}}" | wc -l
```

Expected: 30+ containers running across all 9 service groups.

**Verification URLs (all should return HTTP 200):**

| Service     | URL                                    |
|-------------|----------------------------------------|
| Auth        | https://auth.twake.local               |
| OnlyOffice  | https://onlyoffice.twake.local         |
| Calendar    | https://calendar.twake.local           |
| Meet        | https://meet.twake.local               |
| LinShare    | https://linshare.twake.local           |
| TMail       | https://mail.twake.local               |
| Cozy        | https://user1.twake.local              |
| Chat        | https://chat.twake.local/web/          |
| Matrix      | https://matrix.twake.local/_matrix/static/ |

- **Certificates**: SSL certificates are expected in `twake_auth/traefik/ssl/`.

## Troubleshooting

### Browser shows `NET::ERR_CERT_AUTHORITY_INVALID`

**Cause:** The self-signed CA is not trusted in your browser.

**Fix:** Import `twake_auth/traefik/ssl/root-ca.pem` into your browser — see [Trust the CA in Your Browser](#trust-the-ca-in-your-browser). If you regenerated certificates (Option B), re-import the new `root-ca.pem`. Restart the browser after importing.

---

### LinShare image pull fails

**Cause:** Transient network issue, Docker Hub rate limit, or stale cached image reference.

**Fix:** LinShare images now come from public Docker Hub (`linagora/linshare-*`) — no login required. Retry with `docker compose -f linshare_app/docker-compose.yml pull`. If rate-limited by Docker Hub, wait or authenticate with `docker login` (free account). If you see references to `docker-registry.linagora.com:5000`, you have stale images — rerun `docker compose pull` to fetch the new ones.

---

### OpenSearch or Cassandra crashes immediately (OOM)

**Cause:** `vm.max_map_count` is not set, or the host has less than 16 GB of RAM available.

**Fix:**
1. Verify the kernel parameter: `sysctl vm.max_map_count` — must be `262144`
2. If not set: `sudo sysctl -w vm.max_map_count=262144`
3. Check available RAM: `free -h` — at least 16 GB total, 8 GB free recommended
4. If RAM is low, stop unnecessary services or close other Docker stacks before deploying

---

### OIDC callback redirects to the wrong application

**Cause:** LemonLDAP SSO session cookie from a prior OIDC flow interferes with the current login. For example, logging into Meet and then navigating to Calendar in the same browser session may redirect back to Meet.

**Fix:** Use a separate incognito/private browser window for each application's independent SSO test. This is a known multi-app OIDC behavior with shared session cookies, not a misconfiguration.

---

### `DNS_PROBE_FINISHED_NXDOMAIN` on a Twake hostname

**Cause:** The hostname is missing from `/etc/hosts`, or the entry was truncated during copy-paste.

**Fix:**
1. Open `/etc/hosts` and verify each Twake hostname has its own line starting with `127.0.0.1`
2. Test with `ping -c1 <hostname>` — must resolve to `127.0.0.1`
3. If entries appear present but still fail, re-copy the entire block from the [/etc/hosts Configuration](#etchosts-configuration) section — multi-hostname lines can silently break when copy-pasted from rendered Markdown

---

### Port 80 or 443 already in use (Traefik fails to start)

**Cause:** Another service (nginx, Apache, Caddy, another Docker container) is already bound to port 80 or 443.

**Fix:**
1. Identify the conflicting service: `sudo ss -tlnp sport = :80` (or `:443`)
2. **Option A:** Stop the conflicting service (`sudo systemctl stop <service>` or `docker stop <container>`)
3. **Option B:** Change Traefik's host port in `.env` — set `TRAEFIK_HTTP_PORT=8880` and/or `TRAEFIK_HTTPS_PORT=8443`, then access services at `https://auth.twake.local:8443`

See [Step 2.2](#22-start-authentication--proxy-layer) for full details.

---

## Quick Start Guide

Once everything is running:

### Browser Certificate

See [SSL Certificates & CA Trust](#ssl-certificates--ca-trust) above for browser certificate setup.

To access cozy stack instances, use the following credentials:

| Workplace                   | Login   | Password |
| :-------------------------- | :------ | :------- |
| `https://user1.twake.local` | `user1` | `user1`  |
| `https://user2.twake.local` | `user2` | `user2`  |
| `https://user3.twake.local` | `user3` | `user3`  |
