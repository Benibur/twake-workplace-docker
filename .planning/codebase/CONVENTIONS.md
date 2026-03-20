# Coding Conventions

**Analysis Date:** 2026-03-20

## Naming Patterns

**Files:**
- Classes: PascalCase for main files (e.g., `CommonSettingsService` class in `src/index.ts`)
- Utilities/helpers: camelCase (e.g., `_safeParseMessage`, `getLogger`)
- Types/interfaces: PascalCase with `.ts` extension
- Test files: `*.test.ts` or `*.spec.ts` suffix pattern

**Functions:**
- Public methods: camelCase (e.g., `start()`, `stop()`, `build()`)
- Private methods: camelCase with underscore prefix (e.g., `_safeParseMessage()`, `_updateUserInformation()`, `_getOrCreateUserSettings()`)
- Async functions: camelCase, no special prefix (e.g., `async handleMessage()`, `async build()`)
- Constructor functions and class exports: PascalCase (e.g., `CommonSettingsService`, `AMQPConnector`)

**Variables:**
- Constants: camelCase or SCREAMING_SNAKE_CASE for module-level constants (e.g., `readFileSync`, `ConnectionState.Disconnected`)
- Private class properties: camelCase with `private readonly` or `private` prefix (e.g., `this.logger`, `this.connector`)
- Local variables: camelCase (e.g., `userId`, `updatePayload`, `displayName`)
- Object keys in configs: snake_case in configuration objects (e.g., `admin_access_token`, `matrix_id`, `user_profile`)

**Types:**
- Interfaces: PascalCase with `I` prefix optional (e.g., `UserInformationPayload`, `CommonSettingsMessage`, `UserSettings`)
- Types: PascalCase (e.g., `TwakeLogger`, `SrvRecord`, `MessageHandler`)
- Enums: PascalCase (e.g., `ConnectionState`, `ProfileVisibility`, `ETransportType`)
- Type parameters: Single uppercase letter or PascalCase (e.g., `T`, `DbBackend<T>`)

## Code Style

**Formatting:**
- Line length: No explicit limit detected
- Indentation: 2 spaces (observed throughout codebase)
- Trailing commas: Included in multi-line arrays/objects
- Semicolons: Required at end of statements

**Linting:**
- ESLint is configured with typescript-eslint
- Common disabled rules in files:
  - `@typescript-eslint/promise-function-async` - allows Promise-returning functions without async keyword
  - `@typescript-eslint/restrict-template-expressions` - allows template expressions with unrestricted types
  - `@typescript-eslint/dot-notation` - allows bracket notation in tests
  - `@typescript-eslint/explicit-function-return-type` - some functions omit explicit return types
  - `@typescript-eslint/strict-boolean-expressions` - allows non-strict boolean comparisons

**TypeScript strict mode:**
- Enabled in `tsconfig-test.json`
- All source files should use strict mode
- Type annotations required for function parameters and return types (enforced)

## Import Organization

**Order:**
1. Node.js built-in modules (e.g., `import fs from 'fs'`, `import path from 'path'`)
2. Third-party packages (e.g., `import winston from 'winston'`, `import amqplib from 'amqplib'`)
3. Internal packages with `@twake/` scope (e.g., `import { getLogger } from '@twake/logger'`)
4. Relative imports (e.g., `import { CommonSettingsService } from '.'`)
5. Type-only imports use `type` keyword (e.g., `import type { Config } from '@twake/server/src/types'`)

**Path Aliases:**
- `@twake/amqp-connector` → `packages/amqp-connector/src`
- `@twake/config-parser` → `packages/config-parser/src`
- `@twake/crypto` → `packages/crypto/src`
- `@twake/logger` → `packages/logger/src`
- `@twake/utils` → `packages/utils/src`
- `@twake/matrix-identity-server` → `packages/matrix-identity-server/src`
- `@twake/server` → `packages/tom-server/src`
- `matrix-resolve` → `packages/matrix-resolve/src`

## Error Handling

**Patterns:**
- Custom error classes extend from base error (e.g., `ConfigNotProvidedError extends CommonSettingsError`)
- Error classes set `this.name` to class name in constructor
- Custom errors include meaningful error messages in constructor
- Try-catch blocks log errors with context using logger (e.g., `this.logger.error('[Service] Error message', { userId, error: err?.message })`)
- Errors are thrown after logging in most service methods
- Null/undefined checks use strict equality (e.g., `if (userId == null)`)
- Optional chaining and nullish coalescing used (e.g., `result?.payload?.property`, `value ?? defaultValue`)

**Error class example:**
```typescript
export class ConfigNotProvidedError extends CommonSettingsError {
  constructor() {
    super('AMQP configuration must be provided')
    this.name = 'ConfigNotProvidedError'
  }
}
```

## Logging

**Framework:** Winston (via `@twake/logger`)

**Patterns:**
- Logger is injected as dependency in classes: `constructor(config: Config, logger: TwakeLogger, db: TwakeDB)`
- Log context includes service name prefix in brackets (e.g., `[CommonSettingsService]`, `[AMQPConnector]`)
- Structured logging with metadata objects: `this.logger.info('message', { userId, displayName })`
- Log levels used:
  - `info` - General operational messages
  - `warn` - Warning conditions
  - `error` - Error conditions with error details
  - `debug` - Debug-level messages

**Example:**
```typescript
this.logger.info('[CommonSettingsService] Updating user information', {
  userId,
  displayName
})

this.logger.error('[CommonSettingsService] Failed to update', {
  userId,
  error: err?.message
})
```

## Comments

**When to Comment:**
- JSDoc comments for public methods and exported functions
- Inline comments for complex logic or non-obvious implementations
- Comments explain WHY not WHAT (code should be self-documenting)
- Deprecated fields marked with TODO comments explaining deprecation reason

**JSDoc/TSDoc:**
- Used for public class methods
- Includes `@param` tags with types and descriptions
- Includes `@returns` tag describing return value
- Includes `@throws` tag for methods that throw errors
- Example pattern:
```typescript
/**
 * Start listening for settings updates
 */
async start(): Promise<void> {
  // implementation
}

/**
 * Safe JSON parsing
 *
 * @param raw The raw JSON string
 * @returns Parsed object or null if parsing fails
 * @throws Logs a warning if parsing fails
 */
private _safeParseMessage(raw: string): CommonSettingsMessage | null {
  // implementation
}
```

## Function Design

**Size:**
- Functions typically 10-50 lines of code
- Longer methods (100+ lines) acceptable for complex service methods that handle multiple related steps
- Example: `handleMessage()` in `CommonSettingsService` is 81 lines handling full workflow

**Parameters:**
- Constructor parameters typically stored as `private readonly` class properties
- Function parameters use explicit types
- Optional parameters use `?:` syntax (e.g., `retries = 3` as default)
- Configuration objects passed as single parameter rather than multiple parameters
- Type-safe parameter passing with interfaces/types

**Return Values:**
- Explicit return types on all functions
- Async functions return `Promise<T>`
- Private methods use underscore prefix
- Void functions explicitly typed as `Promise<void>`
- Example: `async _updateUserSettings(userId: string, settings: CommonSettingsMessage): Promise<void>`

## Module Design

**Exports:**
- Classes exported as named exports: `export class CommonSettingsService { }`
- Types/interfaces exported as named exports: `export interface UserSettings { }`
- Re-exports for public API (e.g., `export { ConnectionState } from './types'`)
- Type imports use `type` keyword: `export type { Config } from './types'`

**Barrel Files:**
- `index.ts` files act as barrel exports
- Example in `packages/db/src/index.ts`:
```typescript
export { default } from './database'
export { default as Database } from './database'
export { default as Pg } from './sql/pg'
export { default as SQLite } from './sql/sqlite'
export type { /* types */ } from './types'
```

**Class Patterns:**
- Single responsibility principle: One main service class per module
- Dependency injection: Dependencies passed to constructor
- Method chaining: Builder pattern used (e.g., `connector.withConfig().withExchange().withQueue()`)
- Private implementation methods with underscore prefix
- Immutable properties: Use `private readonly` for class properties

---

*Convention analysis: 2026-03-20*
