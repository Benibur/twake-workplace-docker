# Codebase Structure

**Analysis Date:** 2026-03-20

## Directory Layout

```
chat_app/
├── packages/                    # Monorepo workspaces (Lerna)
│   ├── tom-server/              # Main Twake application server
│   ├── matrix-identity-server/  # Matrix identity server foundation
│   ├── amqp-connector/          # RabbitMQ/AMQP integration
│   ├── common-settings/         # Shared settings module
│   ├── config-parser/           # Configuration parsing and validation
│   ├── crypto/                  # Cryptographic utilities
│   ├── db/                      # Database abstraction layer
│   ├── federated-identity-service/  # Federated authentication
│   ├── logger/                  # Logging infrastructure
│   ├── matrix-resolve/          # Matrix address resolution
│   └── utils/                   # Shared utilities and error codes
├── postgres/                    # PostgreSQL container config
├── synapse/                     # Synapse Matrix server config
├── chat/                        # Chat application configuration
├── fed/                         # Federation configuration
├── docker-compose.yaml          # Docker Compose configuration
├── wrapper.sh                   # Container startup script
└── package.json                 # Root workspace configuration
```

## Directory Purposes

**packages/tom-server/:**
- Purpose: Main Twake server application
- Contains: REST API modules, services, middleware, configuration
- Key files: `src/index.ts` (main class), `src/config.json` (default config)

**packages/tom-server/src/:**
- Purpose: Application source code root
- Contains: API modules, identity server extension, utilities
- Structure:
  - `index.ts`: TwakeServer main class
  - `types.ts`: Shared type definitions and interfaces
  - `[api-name]*/`: API module directories (user-info-api, addressbook-api, etc.)
  - `identity-server/`: Identity server extension with custom routes
  - `utils/`: Shared utilities (middlewares, services, helpers)
  - `wellKnown/`: .well-known endpoint implementation
  - `vault-api/`: Vault/secure storage API
  - `matrix-api/`: Matrix client API endpoints

**packages/tom-server/src/[api-name]/ (repeated pattern):**
- Purpose: Individual REST API module
- Contains:
  - `routes/`: Route definitions (factory function returning Router)
  - `controllers/`: HTTP request handlers
  - `middlewares/`: Request processing middleware
  - `services/`: Business logic classes
  - `types.ts`: API-specific types and interfaces
  - `index.ts`: Module export (re-exports from routes)
  - `test/` or `tests/`: Unit tests for module

**Example API modules:**
- `user-info-api/`: User profile and visibility settings
- `addressbook-api/`: Address book management
- `invitation-api/`: Invitation handling
- `qrcode-api/`: QR code generation
- `sms-api/`: SMS operations
- `metrics-api/`: Application metrics
- `admin-settings-api/`: Administrative settings
- `deactivate-account-api/`: Account deactivation
- `matrix-api/`: Matrix protocol client endpoints

**packages/tom-server/src/utils/:**
- Purpose: Shared utilities across APIs
- Contains:
  - `services/`: Reusable service classes (TokenService, SmsService, EmailService)
  - `middlewares/`: Express middleware (auth, error handling, cookie-based auth)
  - `helpers/`: Utility functions

**packages/tom-server/src/identity-server/:**
- Purpose: Custom identity server extending Matrix base
- Contains:
  - `index.ts`: TwakeIdentityServer class extending MatrixIdentityServer
  - `lookup/`: Custom user lookup endpoints (autocompletion, diff)
  - `utils/`: Identity server utilities (authenticate function)

**packages/matrix-identity-server/:**
- Purpose: Matrix protocol identity server foundation
- Contains: User management, 3PID handling, key management, core endpoints
- Key directories: `account/`, `lookup/`, `3pid/`, `userdb/`, `db/`, `validate/`, `cron/`

**packages/db/:**
- Purpose: Database abstraction layer
- Contains:
  - `sql/`: SQL adapter implementations (PostgreSQL, SQLite)
  - `database.ts`: Main Database class with generic interface
  - `types.ts`: Database type definitions

**packages/logger/:**
- Purpose: Logging infrastructure using Winston
- Contains:
  - `logger-options/`: Winston configuration builders
  - `transport/`: Transport configurations (file, console, daily-rotate-file)

**packages/config-parser/:**
- Purpose: Environment and file-based configuration parsing
- Contains: Config validation, type definitions, utility functions

**packages/crypto/:**
- Purpose: Cryptographic operations (signing, verification)
- Contains: NaCl-based crypto wrapper functions

**packages/utils/:**
- Purpose: Shared utilities across packages
- Contains: Error codes, utility functions, type definitions

**packages/amqp-connector/:**
- Purpose: RabbitMQ/AMQP integration
- Contains: Connection management, message handling

## Key File Locations

**Entry Points:**
- `packages/tom-server/src/index.ts`: TwakeServer main class - instantiate to create application
- `packages/tom-server/example/tom-server.ts`: Example Express app integration
- `packages/tom-server/src/identity-server/index.ts`: Identity server extension

**Configuration:**
- `packages/tom-server/src/config.json`: Default configuration schema and values
- `docker-compose.yaml`: Docker container orchestration
- `chat/`, `fed/`, `postgres/`: Service-specific configurations

**Core Logic:**
- `packages/tom-server/src/index.ts` (lines 29-80): TwakeServer class constructor and main setup
- `packages/tom-server/src/index.ts` (lines 88-213): Server initialization logic
- `packages/matrix-identity-server/src/index.ts`: MatrixIdentityServer base class
- `packages/db/src/database.ts`: Database class with CRUD operations

**Testing:**
- `packages/tom-server/src/index.test.ts`: TwakeServer tests
- `packages/tom-server/src/[api-name]*/tests/`: Individual API module tests
- Pattern: `.test.ts` or `.spec.ts` files co-located with source

## Naming Conventions

**Files:**
- `index.ts`: Module entry point or barrel export
- `[name].ts`: Feature implementation
- `[name].test.ts`: Unit tests for feature
- `types.ts`: TypeScript interfaces and types
- `[name].middleware.ts`: Express middleware implementations
- `[name].controller.ts` or `controllers/index.ts`: HTTP request handlers

**Directories:**
- `src/`: TypeScript source code
- `dist/`: Compiled JavaScript output (generated)
- `routes/`: Route/endpoint definitions
- `services/`: Business logic service classes
- `controllers/`: HTTP request handlers
- `middlewares/`: Express middleware
- `types.ts`: Type definitions for module
- `tests/` or `test/`: Test files for module

**Exported Functions/Classes:**
- `default export`: Main module class or factory function
- Named exports: Types, interfaces, utilities, constants
- Services: Class with public methods (e.g., AddressbookService)
- Routes: Function returning configured Express Router

## Where to Add New Code

**New REST API Endpoint:**

1. Create directory: `packages/tom-server/src/[new-api-name]/`
2. Structure:
   ```
   [new-api-name]/
   ├── routes/
   │   └── index.ts          # Factory function: (config, db, logger?, service?) => Router
   ├── controllers/
   │   └── index.ts          # Controller class with handler methods
   ├── middlewares/
   │   └── index.ts          # Middleware for this API (optional)
   ├── services/
   │   └── index.ts          # Service class with business logic
   ├── types.ts              # API-specific types and interfaces
   ├── index.ts              # Re-export from routes
   └── tests/
       └── index.test.ts     # Jest tests
   ```

3. Register in `packages/tom-server/src/index.ts`:
   - Import router factory: `import NewApi from './[new-api-name]'`
   - Instantiate in `_initServer()`: `const newApi = NewApi(config, db, logger, service)`
   - Mount: `this.endpoints.use(newApi)`

**New Shared Service:**

1. Create file: `packages/tom-server/src/utils/services/[service-name].ts`
2. Export class: `export default class [ServiceName] { ... }`
3. Instantiate in `TwakeServer._initServer()` as singleton
4. Pass to API modules that need it

**New Utility Function:**

1. Create in: `packages/utils/src/utils.ts` (shared across packages)
   - OR: `packages/tom-server/src/utils/helpers/` (tom-server specific)
2. Export as named export: `export function [name]() { ... }`
3. Import where needed: `import { [name] } from '@twake/utils'`

**New Database Collection:**

1. Define in types: `packages/tom-server/src/types.ts` in `twakeDbCollections` union type
2. Add schema: `packages/tom-server/src/utils/` (tables variable)
3. Use in services: `this.db.get('collectionName', { query })`

## Special Directories

**packages/tom-server/static/:**
- Purpose: Static assets (CSS, images, templates)
- Generated: No
- Committed: Yes

**packages/tom-server/templates/:**
- Purpose: Email templates, HTML templates
- Generated: No
- Committed: Yes

**packages/tom-server/example/:**
- Purpose: Example application demonstrating API usage
- Generated: No (but tom-server.js is built output)
- Committed: Yes (tom-server.ts source only)

**packages/*/dist/:**
- Purpose: Compiled TypeScript output
- Generated: Yes (npm run build)
- Committed: No (.gitignore)

**packages/*/coverage/:**
- Purpose: Test coverage reports
- Generated: Yes (npm run test)
- Committed: No (.gitignore)

**chat_app/synapse/media_store/:**
- Purpose: Synapse Matrix server media/file storage
- Generated: Yes (runtime uploads)
- Committed: No

**node_modules/:**
- Purpose: Installed dependencies
- Generated: Yes (npm install)
- Committed: No (.gitignore)

## Database Collections

**TwakeDB Collections** (defined in `packages/tom-server/src/types.ts`):
- `recoveryWords`: Account recovery
- `matrixTokens`: Matrix access tokens
- `userQuotas`: User usage limits
- `rooms`: Room metadata
- `invitations`: Pending invitations
- `addressbooks`: Address book records
- `contacts`: Contact entries
- `usersettings`: User settings
- `profileSettings`: Profile visibility settings

## Import Paths and Aliases

**Package imports:**
- `@twake/server`: Main tom-server package
- `@twake/matrix-identity-server`: Identity server base
- `@twake/logger`: Logging utilities
- `@twake/config-parser`: Configuration parser
- `@twake/crypto`: Cryptographic utilities
- `@twake/db`: Database abstraction
- `@twake/utils`: Shared utilities and error codes

**Local imports:**
- Relative paths used within packages: `import { X } from '../../utils'`
- Controllers import from same package services: `import Service from '../services'`

## Example File: Standard API Module Pattern

A new API module follows this pattern from existing modules:

**routes/index.ts:**
```typescript
export const PATH = '/_twake/v1/my-api'

export default (config: Config, db: TwakeDB, logger?: TwakeLogger, service?: IMyService): Router => {
  const router = Router()
  const controller = new MyController(db, logger, service)

  router.get(PATH, authMiddleware(logger), controller.get)
  router.post(PATH, authMiddleware(logger), controller.create)

  return router
}
```

**controllers/index.ts:**
```typescript
class MyController implements IMyController {
  constructor(private db: TwakeDB, private logger: TwakeLogger, private service?: IMyService) {}

  get = async (req: AuthRequest, res: Response, next: NextFunction) => {
    try {
      const result = await this.service?.fetch()
      res.json(result)
    } catch (error) {
      next(error)
    }
  }
}
```

**services/index.ts:**
```typescript
export default class MyService implements IMyService {
  constructor(private db: TwakeDB, private logger: TwakeLogger) {}

  async fetch() { /* business logic */ }
}
```
