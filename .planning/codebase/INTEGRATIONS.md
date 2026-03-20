# External Integrations

**Analysis Date:** 2026-03-20

## APIs & External Services

**Chat/Messaging:**
- Matrix Protocol - Federation standard for real-time communication
  - Client: Matrix Synapse v1.119.0
  - Matrix Identity Server: Tom (Twake on Matrix)
  - Specs: Matrix Identity Server specification compliant

**Video Conferencing:**
- LiveKit - Real-time video and audio server
  - SDK/Client: LiveKit server and client libraries
  - API Key: `LIVEKIT_API_KEY` (9f3b2c7a8e6d4f1c in dev)
  - API Secret: `LIVEKIT_API_SECRET` (6a9d0a3f5e4b8c2f9a7d6e3c1b4f8a2e in dev)
  - API URL: `http://localhost:7880` (dev)
  - Status: Custom video server, not external SaaS

**Email Services:**
- James Mail Server (TMail Backend)
  - SMS API Integration: Octopush SMS service
    - Endpoint: `https://api.octopush.com/v1/public`
    - Auth: `SMS_API_LOGIN`, `SMS_API_KEY` env vars
  - JMAP Protocol - Modern email API standard
  - IMAP/SMTP - Traditional email protocols supported

**File Sharing:**
- ClamAV - Antivirus scanning
  - Host: `linshare_clamav`
  - Port: 3310
  - Usage: Scans uploaded files in Linshare
  - Client: Linshare backend

**Document Editing:**
- OnlyOffice Document Server - Collaborative document editing
  - API: OnlyOffice WOPI protocol
  - Authentication: JWT (JWT_ENABLED=true, JWT_SECRET=secret in dev)
  - Upstream: Cozy Stack integrates OnlyOffice

## Data Storage

**Databases:**
- PostgreSQL 16
  - Primary relational database for Tom, Meet, Linshare, OnlyOffice
  - Connection: `postgres` service in `twake-network`
  - Clients: pg (Node.js), Django ORM (Python), JDBC (Java)
  - Databases:
    - `tom` - Chat/identity service
    - `synapse` - Matrix homeserver
    - `fed` - Federated identity service
    - `meet` - Video conferencing
    - `linshare` - File sharing
    - `onlyoffice` - Document server
    - Environment credentials: `POSTGRES_USER`, `POSTGRES_PASSWORD` env vars

- MongoDB 6.x
  - Document store for Linshare and Calendar app
  - Connection: `mongodb` service
  - Client: Native MongoDB drivers
  - Credentials: `MONGO_INITDB_ROOT_USERNAME`, `MONGO_INITDB_ROOT_PASSWORD`
  - Databases:
    - ESN data (Calendar app)
    - Sabre DAV data (Calendar/Contacts)

- CouchDB 3.3.3
  - Database for Cozy Stack (personal cloud)
  - Connection: `couchdb` service
  - Client: Cozy Stack native client
  - Credentials: `COUCHDB_USER`, `COUCHDB_PASSWORD`

- Cassandra 4.1.7
  - Time-series and distributed data store
  - Connection: `cassandra` service
  - Primary use: TMail backend for email data
  - Credentials: `CASSANDRA_USER`, `CASSANDRA_PASSWORD`

**File Storage:**
- MinIO 2025.2.7
  - S3-compatible object storage
  - Connection: `minio` service on port 9000
  - Credentials: `MINIO_ROOT_USER`, `MINIO_ROOT_PASSWORD`
  - Use case: File storage backend (Linshare, etc.)

- Local filesystem volumes
  - Linshare data: `linshare_data` volume
  - Cozy Stack data: `cozy-data` volume
  - Minio data: `minio_data` volume
  - Cassandra data: `cassandra_data` volume

**Caching:**
- Valkey (Redis fork) - In-memory data cache
  - Service: `valkey` container
  - Connection: `redis://:valkeypass@valkey:6379/`
  - Used by: Meet app (session caching), general cache
  - Password: `valkeypass` (env var `VALKEY_PASSWORD`)

## Authentication & Identity

**Auth Provider:**
- LemonLDAP::NG 2026-01-23 - Web Single Sign-On (SSO) platform
  - Service: `lemonldap` container in `twake_auth`
  - Endpoint: `https://auth.${BASE_DOMAIN}`
  - Protocol: OAuth 2.0, OpenID Connect
  - Backend: OpenLDAP directory service
  - Integration: Cozy Stack, Meet, TMail use OIDC discovery

- OpenLDAP 1.5.0 - LDAP directory service
  - Service: `ldap` container
  - Protocol: LDAP v3
  - Base DN: `${LDAP_BASE_DN}` (configurable)
  - Admin: `cn=admin,${LDAP_BASE_DN}`
  - User lookup base: `ou=users,${LDAP_BASE_DN}`
  - Filter: `(objectClass=inetOrgPerson)`
  - Used by: Tom, Linshare, LemonLDAP for user authentication

**OIDC/OAuth2:**
- Endpoints exposed by LemonLDAP:
  - Authorization: `https://auth.${BASE_DOMAIN}/oauth2/authorize`
  - Token: `https://auth.${BASE_DOMAIN}/oauth2/token`
  - User Info: `https://auth.${BASE_DOMAIN}/oauth2/userinfo`
  - JWKS: `https://auth.${BASE_DOMAIN}/oauth2/jwks`
  - Logout: `https://auth.${BASE_DOMAIN}/oauth2/logout`
  - Signing algorithm: RS256

- Clients:
  - Meet app: `OIDC_RP_CLIENT_ID=visio`, `OIDC_RP_CLIENT_SECRET=visio-secret`
  - Scopes: `openid email profile`

- Tom server:
  - Issuer: `https://auth.${BASE_DOMAIN}`
  - Trusts proxies for X-Forwarded headers

## Monitoring & Observability

**Error Tracking:**
- Not detected - No external error tracking service configured

**Logs:**
- Console logging approach
  - Tom server: `LOG_TRANSPORTS=Console`, `LOG_LEVEL=silly`
  - Meet app: Django logging to console
  - File-based (development): Jest coverage reports to `/dev/null`, GC logs
  - Structured logging in Tom/Tom services

## Message Queue & Event System

**Message Broker:**
- RabbitMQ 3.13.3-management
  - Service: `rabbitmq` container
  - Protocols: AMQP 0.9.1
  - Management UI: Port 15672 (internal)
  - AMQP Port: 5672
  - Credentials: `RABBITMQ_DEFAULT_USER=guest`, `RABBITMQ_DEFAULT_PASSWORD=guest`
  - TLS: `RABBITMQ_TLS=false`

**Messaging Clients:**
- amqplib 0.10.9 (Node.js AMQP client)
- @twake/amqp-connector 0.0.1 - Wrapper for RabbitMQ connections

**Event Exchanges:**
- Common Settings Queue: `chat.settings.updated.queue`
  - Exchange: "settings exchange"
  - Routing key: "user.settings.updated"
  - Used by: Tom server feature flag management

- Calendar app events via AMQP (RabbitMQ)
  - Queue consumption for async tasks

## CI/CD & Deployment

**Hosting:**
- Self-hosted Docker Compose environment
- Reverse proxy: Traefik v2.11 for routing and SSL termination

**CI Pipeline:**
- Not configured - Local development environment only
- No automated testing in deployment pipeline detected

**Reverse Proxy & Load Balancing:**
- Traefik v2.11
  - Service: `reverse-proxy` in `twake_auth`
  - Endpoints: Port 80 (HTTP), 443 (HTTPS)
  - TLS management: Self-signed certificates in `traefik/ssl/`
  - Routing rules via Docker labels
  - Health checks enabled
  - Middleware: Request/response header management

**Docker Orchestration:**
- Docker Compose (all versions 3.8+)
- Docker Socket Proxy - Secure socket exposure to Traefik
  - Service: `twake-docker-socket`
  - Image: `tecnativa/docker-socket-proxy`
  - Restricted access to container operations

## Environment Configuration

**Required environment vars:**
- `BASE_DOMAIN` - Base domain for all services (default: `twake.local`)
- `MAIL_DOMAIN` - Domain for email/LDAP (derived from BASE_DOMAIN)
- `LDAP_BASE_DN` - LDAP base distinguished name

**Database credentials:**
- PostgreSQL: `POSTGRES_USER`, `POSTGRES_PASSWORD`
- MongoDB: `MONGO_INITDB_ROOT_USERNAME`, `MONGO_INITDB_ROOT_PASSWORD`
- Cassandra: `CASSANDRA_USER`, `CASSANDRA_PASSWORD`
- Valkey: `VALKEY_PASSWORD`
- CouchDB: `COUCHDB_USER`, `COUCHDB_PASSWORD`
- MinIO: `MINIO_ROOT_USER`, `MINIO_ROOT_PASSWORD`

**Secrets location:**
- `.env` file in project root (version-controlled for development defaults)
- Secrets mounted as volumes from `tmail_app/secrets/` directory
- SSL certificates: `twake_auth/traefik/ssl/` (root-ca.pem, root-ca.key, etc.)

## Webhooks & Callbacks

**Incoming:**
- Not explicitly configured for external webhooks

**Outgoing:**
- SMS API callbacks from Octopush (email service)
- OIDC callback handling: `https://oauthcallback.${BASE_DOMAIN}` (172.27.0.100)

## Inter-Service Communication

**Network:**
- Custom Docker network: `twake-network` (subnet: 172.27.0.0/16)
  - External network shared across all compose files
  - Internal DNS via Docker DNS server
  - Service names resolve within network

**Key Service Dependencies:**
- Tom server → Synapse (Matrix homeserver): `http://synapse:8008` internal
- Tom server → PostgreSQL: `postgres:5432`
- Tom server → LDAP: `ldap:389`
- Tom server → RabbitMQ: `rabbitmq:5672`
- Meet app → Valkey/Redis: `valkey:6379`
- Meet app → LiveKit: `http://livekit:7880`
- Linshare → PostgreSQL, MongoDB, ClamAV: Internal services
- TMail → Cassandra, OpenSearch, RabbitMQ: Internal services
- OnlyOffice → PostgreSQL, RabbitMQ: Internal services

---

*Integration audit: 2026-03-20*
