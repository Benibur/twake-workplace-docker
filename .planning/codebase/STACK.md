# Technology Stack

**Analysis Date:** 2026-03-20

## Languages

**Primary:**
- TypeScript 4.9.5 - Chat app backend (Matrix Identity Server and Twake services)
- JavaScript (Node.js) - Chat app runtime and build tools
- Python 3.x - Meet app backend (Django)
- Java - TMail backend (James Mail server)
- JavaScript/HTML/CSS - Frontend applications (Cozy, Chat, Mail, etc.)

**Secondary:**
- Bash/Shell - Wrapper scripts for Docker Compose configuration
- SQL - Database queries (PostgreSQL, CouchDB, MongoDB)
- YAML - Docker Compose and configuration files

## Runtime

**Environment:**
- Node.js 18.20.8 (specified in package.json and volta)
- Python 3.x (Meet app - Django 3.x)
- JVM (Java 8+ for TMail James server)

**Package Manager:**
- npm 10.8.2 - JavaScript package management
- pip - Python dependency management
- Gradle/Maven - Java dependency management

**Lockfile:**
- `package-lock.json` present in `chat_app/` directory

## Frameworks

**Core (Chat App):**
- Express.js 4.18.2 - Web framework for Node.js services
- Matrix Synapse v1.119.0 - Matrix homeserver for chat protocol
- Tom (Twake on Matrix) - Custom identity server implementation using Matrix Identity Server spec

**Backend (Meet App):**
- Django - Python web framework for video conferencing backend
- Gunicorn - WSGI application server
- LiveKit v1.8.3 - Real-time video/audio communication server

**Backend (Email):**
- James Mail Server (linagora/tmail-backend:distributed-1.0.13) - JMAP/IMAP/SMTP email server
- OpenSearch 2.18.0 - Search engine for email indexing

**File Sharing:**
- Linshare 6.5.3 - Secure file sharing platform (Tomcat-based backend)

**Document Editing:**
- OnlyOffice 8.0.1 - Collaborative document editor
- Cozy Stack 1.6.44 - Personal cloud platform

**Build & Development:**
- Lerna 8.2.1 - Monorepo management (workspace packages in `chat_app/packages/*`)
- Rollup 3.18.0 - Module bundler for library builds
- Nx 20.6.4 - Build system and dev tools
- esbuild 0.25.0 - Fast JavaScript bundler
- Jest 29.5.0 - Testing framework (chat app)
- ts-jest 29.1.0 - TypeScript support for Jest
- Prettier 2.8.7 - Code formatter
- ESLint 8.35.0 - JavaScript linter with TypeScript support
- Webpack/Rollup - Module bundling for frontend
- Nodemon 3.1.10 - Development server with auto-reload

## Key Dependencies

**Critical (Chat App):**
- `@twake/amqp-connector` 0.0.1 - RabbitMQ connection abstraction
- `@twake/common-settings` 0.0.1 - Shared settings management
- `@twake/logger` 0.0.1 - Logging utility
- `@twake/db` 0.0.1 - Database abstraction (PostgreSQL/SQLite support)
- `@twake/matrix-identity-server` 0.0.1 - Matrix Identity Server implementation
- ldapts 7.3.1 - LDAP client for directory services
- tweetnacl 1.0.3 - Cryptographic library
- lodash 4.17.21 - Utility library
- redis 4.6.6 - Redis client for caching
- uuid 11.0.3 - UUID generation
- validator 13.11.0 - Input validation
- qrcode 1.5.4 - QR code generation
- moment 2.29.4 - Date/time utilities
- node-fetch 3.3.0 - HTTP client

**Infrastructure (Chat App):**
- pg 8.10.0 - PostgreSQL client
- sqlite3 5.1.6 - SQLite client
- amqplib 0.10.9 - RabbitMQ client
- testcontainers 10.6.0 - Container management for testing

**Development Tools:**
- Husky 8.0.3 - Git hooks (pre-commit linting)
- Rimraf 4.3.1 - Cross-platform rm command
- Concurrently 9.2.1 - Run multiple processes
- Docker Compose 0.24.3 - Docker container orchestration
- supertest 6.3.3 - HTTP assertion library
- swagger-jsdoc 6.2.8 - Swagger documentation generation
- Crowdsec Express Bouncer 0.1.0 - DDoS protection (optional)

## Configuration

**Environment:**
- `.env` file - Domain and database credentials (version controlled template)
- Environment variable injection via Docker Compose
- Node.js/npm version pinned via Volta configuration in package.json

**Build:**
- `tsconfig.json` - TypeScript compilation config (in root and per-package)
- `rollup-template.js` - Template for Rollup bundling
- `jest-base.config.js` - Jest test configuration base
- `nx.json` - Nx build system configuration
- `lerna.json` - Lerna monorepo configuration
- `nodemon.json` - Nodemon development server config
- `.eslintrc` - ESLint configuration
- `.prettierrc` - Prettier formatter configuration

**Deployment:**
- Dockerfiles in each app directory (`chat_app/Dockerfile`, `meet_app/Dockerfile`, etc.)
- docker-compose.yaml files composing services
- compose-wrapper.sh scripts for dynamic configuration generation

## Platform Requirements

**Development:**
- Docker and Docker Compose (v2.x or v3.8+)
- Node.js 18.20.8
- npm 10.8.2
- Python 3.x with pip
- Java 8+ (for email backend)
- Git

**Production:**
- Docker Host (Linux 4.x+)
- Minimum: 8GB RAM, 2x CPUs
- Shared network: `twake-network` (created externally via `docker network create`)
- SSL/TLS certificates for Traefik reverse proxy in `/twake_auth/traefik/ssl/`

**Hosting:**
- Self-hosted on Docker-compatible Linux
- Can run on-premises or cloud VMs supporting Docker
- Requires external ports 80 (HTTP) and 443 (HTTPS) for Traefik

---

*Stack analysis: 2026-03-20*
