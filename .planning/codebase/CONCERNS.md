# Codebase Concerns

**Analysis Date:** 2026-03-20

## Tech Debt

### Database Query Pattern Duplication
- Issue: Repeated code for update/delete operations with multiple conditions
- Files: `chat_app/packages/db/src/sql/sqlite.ts:219`, `chat_app/packages/matrix-identity-server/src/db/sql/sqlite.ts:215`
- Impact: Code maintainability, difficult to refactor database layer, conditions logic is duplicated between SQLite and PostgreSQL implementations
- Fix approach: Extract condition handling into a shared utility function. Create a generic `updateWhere()` method that accepts variable condition arrays instead of maintaining separate `update()` and `updateAnd()` methods

### Incomplete Feature Implementation
- Issue: DisplayName update endpoint exists but has placeholder implementation
- Files: `chat_app/packages/tom-server/src/matrix-api/client/displayName/services/index.ts:20`
- Impact: API endpoint returns fake success response, updating display names has no effect in system
- Fix approach: Implement actual update logic when permission model is finalized. Currently returns hardcoded success without persisting changes

### Hardcoded Language Configuration
- Issue: Invitation email service hardcodes language to 'en' instead of detecting user's preferred language
- Files: `chat_app/packages/tom-server/src/invitation-api/services/index.ts:773`
- Impact: All invitation emails sent in English regardless of recipient's language preferences
- Fix approach: Retrieve user language from profile or directory, implement language detection for phone numbers (currently only detects French), or accept language as request parameter

### Missing Signature Verification
- Issue: 3PID unbind endpoint lacks signature verification for requests without client_secret/sid
- Files: `chat_app/packages/matrix-identity-server/src/3pid/unbind.ts:101`
- Impact: Security risk - unsigned requests could unbind arbitrary third-party identities from accounts
- Fix approach: Implement ED25519 signature verification for unbind requests per Matrix Identity Server spec

### Unimplemented Contact Visibility Check
- Issue: Contact filtering uses basic domain check instead of bloom filter or proper membership check
- Files: `chat_app/packages/tom-server/src/user-info-api/services/index.ts:310`
- Impact: Profile visibility restrictions may leak information or be inefficient at scale, only checks same-domain eligibility
- Fix approach: Implement bloom filter or contact list cache for efficient contact visibility checks between users on different domains

### Backward Compatibility Cruft
- Issue: Search results include deprecated field names (address, displayName, cn, sn, givenName, mail, mobile) for API backward compatibility
- Files: `chat_app/packages/tom-server/src/identity-server/lookup/_search.ts:142-156`
- Impact: API payload bloated with duplicate deprecated fields, maintenance burden for keeping two naming conventions in sync
- Fix approach: Set deprecation timeline and migration plan for clients, establish version cutoff date for removing legacy fields

## Known Bugs

### Console Logging Mixed with Logger
- Symptoms: Some errors logged to console.error instead of through logger service
- Files:
  - `chat_app/packages/matrix-identity-server/src/db/index.ts:268,602,772,791`
  - `chat_app/packages/matrix-identity-server/src/index.ts:239,245,250`
  - `chat_app/packages/matrix-identity-server/src/3pid/bind.ts:189,218`
  - `chat_app/packages/matrix-identity-server/src/keyManagement/getPubkey.ts:34`
  - `chat_app/packages/matrix-identity-server/src/utils/sms-service.ts:60`
  - `chat_app/packages/matrix-identity-server/src/invitation/index.ts:193,208,219,356,366,384,396`
  - `chat_app/packages/matrix-identity-server/src/account/register.ts:57,65`
- Trigger: Errors in identity server database operations, SMS service, invitation processing, or account registration
- Workaround: Errors are still logged but not captured by centralized logging system - check console and logs separately
- Impact: Inconsistent log aggregation, makes debugging harder in distributed systems, errors may not appear in expected log format/location

## Security Considerations

### Type Safety Bypasses
- Risk: Widespread use of `any` type and type assertions, some with `@ts-ignore` comments disabling type checking
- Files:
  - `chat_app/packages/logger/src/logger-options/transport/index.ts:26` (maxFiles assertion as any)
  - `chat_app/packages/utils/src/utils.ts:69-73` (@ts-ignore for sqlite3 module)
  - `chat_app/packages/db/src/sql/sqlite.ts:42-44` (@ts-ignore for sqlite3.Database)
  - `chat_app/packages/matrix-identity-server/src/userdb/empty.ts:12,16,20` (stub with any[] parameters)
- Current mitigation: ESLint configured to flag some violations, but many are disabled with comments
- Recommendations: Gradually eliminate type assertions, use proper type definitions for external modules, create interface stubs instead of accepting any[] parameters. Run `npm run lint` to identify all violations

### Unprotected Direct console.error Usage
- Risk: Sensitive error information might be logged to stdout/stderr without filtering
- Files: Multiple locations in matrix-identity-server package
- Current mitigation: No sanitization layer on console output
- Recommendations: Replace console.error with logger.error throughout, add error sanitization/masking layer for sensitive data (emails, tokens, phone numbers)

### API Endpoint Without Proper Validation
- Risk: Invitation email sender not validated against authorization rules
- Files: `chat_app/packages/tom-server/src/invitation-api/services/index.ts`
- Current mitigation: Relies on upstream authentication, but no per-operation authorization checks visible
- Recommendations: Verify sender identity matches authenticated user, implement rate limiting on invitation sends, validate recipient formats before processing

## Performance Bottlenecks

### Large Service Files
- Problem: Multiple service files exceed 1000 lines, making them difficult to understand and test
- Files:
  - `chat_app/packages/tom-server/src/addressbook-api/services/index.ts` (1159 lines)
  - `chat_app/packages/tom-server/src/invitation-api/services/index.ts` (893 lines)
  - `chat_app/packages/tom-server/src/user-info-api/services/index.ts` (660 lines)
  - `chat_app/packages/db/src/sql/sqlite.ts` (1122 lines)
  - `chat_app/packages/db/src/sql/pg.ts` (1101 lines)
- Cause: Monolithic service design with multiple responsibilities, SQL implementation doesn't separate concerns
- Improvement path: Extract data access layer into separate repository classes, split services by domain (contacts, invitations, user profiles), consider factory pattern for SQL builders

### Database Query Building Without Prepared Statements
- Problem: SQL query construction via string concatenation and array mapping, risk of SQL injection and inefficiency
- Files:
  - `chat_app/packages/db/src/sql/sqlite.ts` (deleteWhere, getWhere operations)
  - `chat_app/packages/db/src/sql/pg.ts` (similar patterns)
- Cause: Custom SQL builder instead of using ORM or query builder library
- Improvement path: Consider adopting lightweight query builder (Knex.js) or ORM (Prisma, TypeORM) to reduce custom SQL code and improve safety

### Unoptimized Contact List Operations
- Problem: Address book list operation deduplicates large contact lists in-memory with Set operations
- Files: `chat_app/packages/tom-server/src/addressbook-api/services/index.ts:78-88`
- Cause: Loading both addressbook contacts and UserDB contacts, then filtering client-side
- Improvement path: Push deduplication to database layer, use SQL EXCEPT or UNION DISTINCT for federated queries, implement pagination for large contact lists

### Extended Test Timeout Values
- Problem: jest.config.js for tom-server sets testTimeout to 420000ms (7 minutes)
- Files: `chat_app/packages/tom-server/jest.config.js:5`
- Cause: Some tests require long timeout, possibly indicating slow integration tests or database operations
- Improvement path: Identify slow tests using slow-log, mock external services in unit tests, separate integration tests into different test suite with appropriate timeouts

## Fragile Areas

### Matrix-Identity-Server Database Abstraction
- Files: `chat_app/packages/matrix-identity-server/src/db/index.ts` (840 lines with many methods)
- Why fragile: Wrapper class delegates to underlying SQL backend with liberal use of `...args: any`, no type safety between wrapper and implementation, potential to pass wrong arguments to underlying methods
- Safe modification: Add explicit typed methods instead of using spread operator, validate arguments in wrapper before delegation, add unit tests for each wrapper method
- Test coverage: Extensive test file exists (`db/index.test.ts` 1121 lines) but covers wrapped methods not internal argument handling

### Identity Server Lookup API
- Files: `chat_app/packages/tom-server/src/identity-server/lookup/_search.ts` (517 lines)
- Why fragile: Complex Promise-based parallel operations with addressbookPromise and userDbPromise, deprecated field mapping duplicated, no clear separation between search logic and enrichment
- Safe modification: Extract enrichment logic into separate class, test addressbook and userdb searches independently, add deprecation warnings for legacy field access
- Test coverage: Good test file exists but mocking complex promise chains may hide race conditions

### Invitation Service
- Files: `chat_app/packages/tom-server/src/invitation-api/services/index.ts` (893 lines)
- Why fragile: Multiple invitation channels (email, SMS, Matrix room creation), complex state management with invitation tokens, hardcoded language and SMS footer logic
- Safe modification: Separate notification channel implementations into strategy classes, extract token generation/validation to separate module, externalize locale/footer configuration
- Test coverage: test file exists (579 lines) but mock depth may not catch channel interaction bugs

### User Info Service Multi-Source Profile Assembly
- Files: `chat_app/packages/tom-server/src/user-info-api/services/index.ts` (660 lines)
- Why fragile: Merges profile data from Matrix server, LDAP directory, and ID service with field precedence rules, visibility checks vary by field type, multiple conditional branches for permission checks
- Safe modification: Create profile assembly pipeline with clear merge strategy per data source, extract visibility checks to separate authorization service, add integration tests for all source combinations
- Test coverage: Comprehensive tests exist (7407 lines in service.test.ts) but test combinations may not cover all field precedence scenarios

## Scaling Limits

### Contact List Performance
- Current capacity: Address book deduplication works in-memory with Set operations, no pagination at service level
- Limit: Performance degrades linearly with contact list size (if UserDB has 10k+ users), Set lookup O(n) for filtering
- Scaling path: Implement database-level deduplication (SQL UNION/EXCEPT), add pagination with cursors, cache addressbook data in Redis

### Database Connection Pooling
- Current capacity: SQLite uses single file-based connection, PostgreSQL connections created per-query without visible pooling
- Limit: Concurrent request load will bottleneck on single SQLite file or exhausted PG connections
- Scaling path: Add connection pool configuration to PostgreSQL backend, implement read replicas for read-heavy operations, consider sharding user data by domain

### SMS Sending
- Current capacity: SMS service integrated but no visible rate limiting or queue management
- Limit: Burst of invitation requests could overwhelm SMS provider or hit rate limits
- Scaling path: Implement message queue (AMQP already available via @twake/amqp-connector), add exponential backoff for provider rate limits, monitor SMS delivery metrics

## Dependencies at Risk

### Legacy SQLite/PostgreSQL Wrapper Classes
- Risk: Duplicate implementation across `db` and `matrix-identity-server` packages (sqlite.ts, pg.ts files exist in both)
- Impact: Bug fixes must be applied in two places, maintenance burden increases, code divergence possible
- Migration plan: Create shared `@twake/database` package with unified SQL implementations, import from shared package in both consumers, deprecate package-local versions

### Hard-to-Type External Dependencies
- Risk: sqlite3 module requires @ts-ignore comments for proper typing, causing type safety gaps
- Impact: TypeScript cannot catch incorrect usage, potential runtime errors
- Migration plan: Use better-typed sqlite wrapper (better-sqlite3, sql.js) or generate types from native module, run strict TypeScript checking with noImplicitAny enabled

### Missing Error Handling Patterns
- Risk: Some async operations don't consistently handle errors (mix of try-catch and promise.catch)
- Impact: Unhandled promise rejections possible, inconsistent error propagation to clients
- Migration plan: Establish error handling standard (async/await with try-catch), create error middleware for Express controllers, wrap all promise chains with .catch() handlers

## Missing Critical Features

### Audit Logging
- Problem: No centralized audit trail for sensitive operations (invitation sends, account changes, profile updates)
- Blocks: Compliance with security audits, ability to detect suspicious activity, forensic investigation of security incidents
- Recommendation: Add audit log table, log all mutation operations with user, timestamp, and old/new values

### Rate Limiting
- Problem: No rate limiting on API endpoints, invitation service not rate limited
- Blocks: Protection against brute force attacks, DOS attacks, spam invitations
- Recommendation: Implement rate limiting middleware using Redis or in-process store, per-user and per-IP limits, exponential backoff for repeated failures

### Soft Delete Support
- Problem: Delete operations are permanent, no way to recover deleted contacts or invitations
- Blocks: Data recovery, compliance with data retention policies
- Recommendation: Add soft_delete_at timestamp to data tables, update queries to filter deleted records, implement restore endpoint

## Test Coverage Gaps

### Display Name Update Endpoint
- What's not tested: The `update()` method in DisplayNameService is not actually exercised in tests due to placeholder implementation
- Files: `chat_app/packages/tom-server/src/matrix-api/client/displayName/services/index.ts`
- Risk: When actual implementation is added, no regression tests will catch issues
- Priority: High - this endpoint is incomplete

### Error Cases in SMS Service
- What's not tested: SMS sending error paths, provider timeout handling, malformed phone number handling
- Files: `chat_app/packages/matrix-identity-server/src/utils/sms-service.ts`
- Risk: SMS failures could silently swallow errors (console.error with no logger), invitations fail without user notification
- Priority: High - critical path for invitation delivery

### Database Connection Failures
- What's not tested: How system behaves when database connections drop, recovery attempts, fallback logic
- Files: `chat_app/packages/db/src/sql/sqlite.ts`, `chat_app/packages/db/src/sql/pg.ts`
- Risk: Silent failures in concurrent operations, stuck promises, connection pool exhaustion
- Priority: Medium - resilience critical for production

### Cross-Domain Profile Visibility
- What's not tested: Comprehensive scenarios for profile visibility rules across federated servers, edge cases with partial field visibility
- Files: `chat_app/packages/tom-server/src/user-info-api/services/index.ts:315-318`
- Risk: Unintended information leakage or overly restrictive visibility that breaks functionality
- Priority: Medium - affects multi-server deployments

### Deprecated Field Backward Compatibility
- What's not tested: API clients using deprecated field names, gradual migration paths, version-specific response formats
- Files: `chat_app/packages/tom-server/src/identity-server/lookup/_search.ts:142-156`
- Risk: Breaking changes when deprecated fields removed, no clear migration path for clients
- Priority: Medium - impacts API stability

---

*Concerns audit: 2026-03-20*
