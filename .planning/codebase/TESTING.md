# Testing Patterns

**Analysis Date:** 2026-03-20

## Test Framework

**Runner:**
- Jest (configured per package)
- Config file: `jest.config.js` in each package (imports base config)
- Base config: `chat_app/jest-base.config.js`

**Assertion Library:**
- Jest's built-in expect API

**Run Commands:**
```bash
npm test                    # Run tests with coverage
npm run test -- --watch    # Watch mode (inferred from jest defaults)
npm run test -- --coverage # Generate coverage report
```

**Test Environment:**
- Node.js environment: `testEnvironment: 'node'`
- Timeout: 10000ms per test
- TypeScript: Compiled via ts-jest transformer

## Test File Organization

**Location:**
- Co-located with source: `src/index.ts` paired with `src/index.test.ts`
- Pattern: `*.test.ts` or `*.spec.ts` suffix
- Test directories exist alongside source (e.g., `src/tests/` for integration tests)

**Naming:**
- Follows source file naming: `service.test.ts`, `controller.test.ts`, `index.test.ts`
- Descriptive test names following Gherkin-like pattern

**Structure:**
```
packages/
  package-name/
    src/
      index.ts
      index.test.ts
      types.ts
      errors.ts
      __testData__/          # Test fixtures and mock data
        mock-config.json
        falsy-logging-config.json
```

## Test Structure

**Suite Organization:**
```typescript
describe('Feature or Module Name', () => {
  // Setup/fixtures
  const mockLogger = { /* ... */ }
  const mockDb = { /* ... */ }

  // Lifecycle hooks
  beforeAll(() => {
    // One-time setup
  })

  beforeEach(() => {
    // Reset between tests
    jest.clearAllMocks()
  })

  afterEach(() => {
    // Cleanup (optional)
  })

  // Test suites
  describe('should handle errors', () => {
    it('should throw ConfigNotProvidedError if config missing', () => {
      expect(() => new Service({})).toThrow(ConfigNotProvidedError)
    })
  })

  describe('should handle valid operations', () => {
    it('should update user settings', async () => {
      // Arrange
      const config = makeConfig()

      // Act
      const result = await service.updateSettings(config)

      // Assert
      expect(result).toBeDefined()
    })
  })
})
```

**Patterns:**
- One main `describe` block per test file
- Nested `describe` blocks for feature grouping (e.g., "should handle errors", "should process messages")
- `it` blocks for individual test cases
- Descriptive test names starting with "should"
- `beforeEach()` for clearing mocks between tests
- `beforeAll()` for one-time setup (used for jest.mock declarations)

## Mocking

**Framework:** Jest mocking API (`jest.fn()`, `jest.mock()`)

**Patterns:**

Mock functions:
```typescript
const mockBuild = jest.fn().mockResolvedValue(undefined)
const mockClose = jest.fn().mockResolvedValue(undefined)
```

Mock modules:
```typescript
jest.mock('@twake/amqp-connector', () => {
  const mockCtor = jest.fn().mockImplementation(() => ({
    withConfig: jest.fn().mockReturnThis(),
    withExchange: jest.fn().mockReturnThis(),
    withQueue: jest.fn().mockReturnThis(),
    onMessage: jest.fn().mockReturnThis(),
    build: mockBuild,
    close: mockClose
  }))
  return { AMQPConnector: mockCtor }
})
```

Mock builder pattern (method chaining):
```typescript
const connector = new AMQPConnector()
  .withConfig(config)
  .withExchange('test-exchange')
  .withQueue('test-queue')
  .onMessage(handler)
```

Typed mock fixtures:
```typescript
interface MockLogger {
  info: jest.Mock
  warn: jest.Mock
  error: jest.Mock
}

const makeLogger = (): MockLogger => ({
  info: jest.fn(),
  warn: jest.fn(),
  error: jest.fn()
})

const loggerMock: jest.Mocked<LoggerWithoutTrace> = {
  // ... typed mock object
} as unknown as jest.Mocked<LoggerWithoutTrace>
```

**What to Mock:**
- External services (AMQP, databases, HTTP clients)
- Dependencies injected via constructor
- Global objects (e.g., `fetch`, process.env for specific tests)
- File system operations (fs.readFileSync)

**What NOT to Mock:**
- Core business logic being tested
- Custom error classes
- Configuration objects (use real objects or test fixtures)
- Type definitions and interfaces

## Fixtures and Factories

**Test Data:**
Factory functions for creating mock objects with defaults and overrides:

```typescript
// eslint-disable-next-line @typescript-eslint/explicit-function-return-type
const makeConfig = (overrides: Partial<any> = {}) => ({
  base_url: 'http://localhost:3000',
  admin_access_token: 'secret',
  rabbitmq: {
    host: 'localhost',
    port: 5672,
    username: 'guest',
    password: 'guest'
  },
  features: {
    common_settings: {
      enabled: true,
      exchange: 'settings.exchange',
      queue: 'settings',
      ...overrides
    }
  },
  ...overrides
})
```

**Location:**
- Inline in test file or in `__testData__/` directory
- Factory functions named with `make` prefix (e.g., `makeConfig`, `makeLogger`, `makeDb`)
- Shared mock data stored in JSON files under `__testData__/` (e.g., `src/__testData__/falsy-logging-config.json`)

**Test data accessed via:**
```typescript
import JEST_PROCESS_ROOT_PATH from '../jest.globals'

const configPath = path.join(
  JEST_PROCESS_ROOT_PATH,
  'src',
  '__testData__',
  'mock-config.json'
)
const conf = JSON.parse(fs.readFileSync(configPath).toString())
```

## Coverage

**Requirements:**
- Global thresholds enforced in `jest-base.config.js`:
  - `branches: 70%`
  - `functions: 50%`
  - `lines: 80%`
  - `statements: 80%`
- Files excluded from coverage: `src/**/{!(pg|redis),}.ts` (database implementations)

**View Coverage:**
```bash
npm test -- --coverage
# Generates coverage/ directory with HTML report
```

## Test Types

**Unit Tests:**
- Scope: Individual functions and classes
- Approach: Mocked dependencies, fast execution
- Location: Co-located with source files as `*.test.ts`
- Example: Testing `CommonSettingsService` methods with mocked database and logger

**Integration Tests:**
- Scope: Multiple components working together
- Approach: May use real database or AMQP broker (with docker-compose)
- Location: `src/tests/` directory or separate test directories
- Example: `service.test.ts` testing database operations with real SQLite

**E2E Tests:**
- Framework: Not detected in this codebase
- Status: Not currently used (focus on unit and integration)

## Common Patterns

**Async Testing:**
```typescript
it('should connect and build successfully', async () => {
  const connector = new AMQPConnector()
    .withConfig(config)
    .withExchange('test-exchange')
    .withQueue('test-queue')
    .onMessage(handler)

  await expect(connector.build()).resolves.not.toThrow()
  expect(mockConnect).toHaveBeenCalledWith(expect.any(String))
})

// Or using async/await with expect
it('should update user settings', async () => {
  const result = await service.updateSettings(userId, payload)
  expect(result).toBeDefined()
})
```

**Error Testing:**
```typescript
// Synchronous error
it('should throw if config is invalid', () => {
  expect(() => new Service(invalidConfig)).toThrow(ConfigError)
})

// Async error
it('should throw UserIdNotProvidedError if userId missing', async () => {
  await expect(
    service.updateUserSettings('', payload)
  ).rejects.toThrow(UserIdNotProvidedError)
})

// Custom error message verification
it('should throw with correct message', () => {
  expect(() => getLogger('invalid')).toThrow(
    'logger configuration in error: conf must be an object'
  )
})
```

**Spy and Mock Verification:**
```typescript
const mockHandler = jest.fn()

const connector = new AMQPConnector()
  .onMessage(mockHandler)

await connector.build()

expect(mockHandler).toHaveBeenCalledWith(expect.objectContaining({
  content: expect.any(Buffer)
}))
expect(mockHandler).toHaveBeenCalledTimes(1)
```

## ESLint Configuration in Tests

Tests use specific ESLint disable comments for test-specific patterns:

```typescript
/* eslint-disable @typescript-eslint/promise-function-async */
/* eslint-disable @typescript-eslint/dot-notation */
/* eslint-disable @typescript-eslint/explicit-function-return-type */
```

These disables allow:
- Promise-returning functions without async keyword
- Accessing private properties with bracket notation (e.g., `service['private_method']()`)
- Omitting explicit return types on helper functions

## Test Data Management

**Environment Variables:**
- Tests set environment variables and clean up after
```typescript
process.env.LOG_LEVEL = 'error'
// test code
delete process.env.LOG_LEVEL
```

**Global Setup:**
- `jest.globals.ts` files define test environment variables
- Example: `JEST_PROCESS_ROOT_PATH` provides path to project root during tests

**Mock Reset:**
```typescript
beforeEach(() => {
  jest.clearAllMocks()      // Clear all mocks
  ;(global as any).fetch = jest.fn()  // Reset global fetch
})
```

---

*Testing analysis: 2026-03-20*
