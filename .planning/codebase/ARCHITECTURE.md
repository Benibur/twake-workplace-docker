# Architecture

**Analysis Date:** 2026-03-20

## Pattern Overview

**Overall:** Layered Express.js application with monorepo structure (Lerna) extending Matrix Identity Server

**Key Characteristics:**
- Modular plugin architecture built on Express Router
- Service-oriented design with singleton services
- Class-based controllers with middleware pipeline
- Inheritance from @twake/matrix-identity-server for core identity functionality
- Multiple API modules composed into single Express application
- Database abstraction layer supporting PostgreSQL and SQLite

## Layers

**Database Layer:**
- Purpose: Abstract database operations with support for multiple backends
- Location: `packages/db/src/`
- Contains: SQL adapters (PostgreSQL, SQLite), database interface, schema creation
- Depends on: Node.js database drivers (pg, sqlite3)
- Used by: IdentityServerDb, MatrixDB, all services

**Identity Server Foundation:**
- Purpose: Core Matrix protocol compliance and user identity management
- Location: `packages/matrix-identity-server/src/`
- Contains: User database, authentication, 3PID binding, key management, cron tasks
- Depends on: Database layer, logger, crypto utilities
- Used by: TwakeServer for extended functionality

**Configuration Layer:**
- Purpose: Parse and validate configuration from environment and files
- Location: `packages/config-parser/src/`
- Contains: Config parser, type definitions, validation
- Depends on: File system
- Used by: All server instantiation

**Logging & Utilities:**
- Purpose: Cross-cutting concerns (logging, errors, utilities)
- Location: `packages/logger/src/`, `packages/utils/src/`
- Contains: Winston-based logging, error codes, authentication helpers
- Depends on: Winston transports
- Used by: All modules

**TwakeServer Application Layer:**
- Purpose: Composition of all APIs and services into unified application
- Location: `packages/tom-server/src/index.ts`
- Contains: TwakeServer class, service instantiation, route mounting
- Depends on: Identity Server, all API routers, services
- Used by: Express application in example/test setup

**API Modules:**
- Purpose: Domain-specific REST endpoints and handlers
- Location: `packages/tom-server/src/[api-name]*/`
- Contains: Routes, controllers, middlewares, services, types
- Depends on: Database, logger, shared utilities
- Used by: TwakeServer route composition

**Shared Services:**
- Purpose: Reusable business logic across multiple APIs
- Location: `packages/tom-server/src/utils/services/`
- Contains: TokenService, SmsService, EmailService, NotificationService
- Depends on: Configuration, logger
- Used by: Multiple API modules

## Data Flow

**Request Lifecycle:**

1. Express middleware chain (authentication, validation, error handling)
2. API-specific middleware (LDAP checks, authorization)
3. Controller method handles business logic delegation
4. Service layer performs data transformation and business rules
5. Database layer executes queries
6. Response formatted and returned

**User Info Request Example:**

1. GET `/_twake/v1/user_info/{userId}` arrives
2. `authMiddleware` validates authentication token via `idServer.authenticate`
3. `checkLdapMiddleware` verifies LDAP availability if required
4. `UserInfoController.get()` invokes `userInfoService.get(userId)`
5. Service queries `userdb`, `db`, `matrixDb` for user data
6. Controller catches `ForbiddenError` for permission checks
7. Response returned with user profile, phones, emails, rooms

**State Management:**

- Stateless HTTP request/response handling
- Application state: configuration immutable after TwakeServer initialization
- Service instances: singletons created in `TwakeServer._initServer()`
- Database connections: pooled via Database class
- Cron jobs: background tasks managed by MatrixIdentityServer.cronTasks

## Key Abstractions

**TwakeServer:**
- Purpose: Main application class that composes all APIs and services
- Examples: `packages/tom-server/src/index.ts`
- Pattern: Constructor initializes MatrixIdentityServer and database, async ready promise for initialization

**IdServer (TwakeIdentityServer):**
- Purpose: Extends MatrixIdentityServer with Twake-specific lookup and authentication
- Examples: `packages/tom-server/src/identity-server/index.ts`
- Pattern: Inherits base identity functionality, registers custom lookup endpoints

**Router Factory Pattern:**
- Purpose: Each API module exports a factory function returning configured Express Router
- Examples: `packages/tom-server/src/[api-name]*/routes/index.ts`
- Pattern: `export default (config, db, logger?, service?) => Router`

**Service Classes:**
- Purpose: Encapsulate business logic, dependency injection via constructor
- Examples: `AddressbookService`, `UserInfoService`, `TokenService`, `SmsService`
- Pattern: Accept dependencies in constructor, provide public methods for operations

**Controller Classes:**
- Purpose: Handle HTTP requests, orchestrate service calls, error handling
- Examples: `UserInfoController`, `AddressbookApiController`
- Pattern: Constructor receives dependencies, handler methods bound to routes

**Middleware Functions:**
- Purpose: Request pre/post processing
- Examples: `authMiddleware`, `checkLdapMiddleware`, `errorMiddleware`
- Pattern: Express middleware signature `(req, res, next) => void`

**Database Interface:**
- Purpose: Abstract SQL backend differences
- Examples: `Database.get()`, `Database.insert()`, `Database.delete()`
- Pattern: Generic interface with PostgreSQL and SQLite implementations

## Entry Points

**TwakeServer Constructor:**
- Location: `packages/tom-server/src/index.ts`
- Triggers: Application startup, environment configuration loading
- Responsibilities:
  - Parse configuration from file/environment
  - Initialize MatrixDB and IdentityServer
  - Create promise-based ready state
  - Set up error handling

**_initServer Method:**
- Location: `packages/tom-server/src/index.ts` (lines 88-213)
- Triggers: Called during TwakeServer initialization via ready promise
- Responsibilities:
  - Wait for IdServer and MatrixDB to be ready
  - Create singleton services (AddressbookService, UserInfoService, TokenService, SmsService)
  - Register API modules with Express Router
  - Mount identity server endpoints
  - Return promise resolving to true

**Express Application Integration:**
- Location: `packages/tom-server/example/tom-server.ts`
- Triggers: Application startup
- Responsibilities:
  - Create Express app
  - Wait for twakeServer.ready promise
  - Mount twakeServer.endpoints router on app
  - Listen on port

**API Module Routes:**
- Location: `packages/tom-server/src/[api-name]*/routes/index.ts`
- Triggers: Mounted during `_initServer`
- Responsibilities: Define HTTP endpoints and route handlers

## Error Handling

**Strategy:** Hierarchical error catching with standardized error codes and middleware-based final handler

**Patterns:**

- **Custom Error Classes:** `ForbiddenError` in user-info-api for authorization failures
- **Try/Catch in Controllers:** Catch domain errors (e.g., ForbiddenError), let infrastructure errors propagate to middleware
- **Middleware Error Handler:** `errorMiddleware` catches exceptions not handled by controllers
- **Error Response Format:** `{ error: errCode }` or `{ errcode, error }` (Matrix spec compliant)
- **HTTP Status Mapping:**
  - 400: Bad request, missing parameters
  - 403: Forbidden (permission denied)
  - 404: Not found
  - 500: Internal server error

**Example Flow:** `UserInfoController.get()` catches `ForbiddenError`, responds 403, lets other errors pass to `next(error)`

## Cross-Cutting Concerns

**Logging:**
- Framework: @twake/logger (Winston-based)
- Pattern: Each module receives logger instance via dependency injection
- Usage: `logger.debug()`, `logger.error()`, `logger.info()`
- Config: File and console transports configurable via environment

**Validation:**
- Pattern: Input validation in middleware and controller methods
- Example: `authMiddleware` validates authentication headers
- Example: `UserInfoController.get()` checks for required userId parameter

**Authentication:**
- Pattern: `AuthenticationFunction` wraps Matrix token validation
- Usage: `authMiddleware` invokes `idServer.authenticate` on protected routes
- Rate limiting: Express rate-limit middleware applied by MatrixIdentityServer

**Authorization:**
- Pattern: Business logic checks in services (e.g., ForbiddenError when user != userId)
- Example: `userInfoService.get()` checks if requester can access target user info

**Configuration Management:**
- Pattern: Single immutable Config object created at startup
- Approach: @twake/config-parser provides typed configuration with environment fallbacks
- Lifecycle: Passed to services and modules during initialization

**Service Composition:**
- Pattern: Services created as singletons in TwakeServer._initServer()
- Sharing: Services passed to API modules for dependency injection
- Benefit: Consistent service instances across request lifecycle
