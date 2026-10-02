import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { createRequire } from "node:module";
import { existsSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const require = createRequire(import.meta.url);
const contracts = require("../dist/meeting.js");
const fixture = JSON.parse(
  readFileSync(new URL("../fixtures/golden/meeting_aggregate_v1.json", import.meta.url), "utf8"),
);
const packageRoot = resolve(dirname(fileURLToPath(import.meta.url)), "..");

test("meeting aggregate preserves the tenant, one session and multiple capture sources", () => {
  const aggregate = contracts.parseMeetingAggregate(fixture);

  assert.equal(aggregate.contractVersion, 1);
  assert.equal(aggregate.meeting.tenantId, "01937e5a-8a5e-7a11-8f4a-45d97a8d0001");
  assert.equal(aggregate.sessions.length, 1);
  assert.equal(aggregate.sessions[0].captureSources.length, 2);
  assert.deepEqual(JSON.parse(JSON.stringify(aggregate)), fixture);
});

test("client meeting requests cannot supply tenant authority", () => {
  const requestFixture = JSON.parse(readFileSync(new URL("../fixtures/golden/create_meeting_request_v1.json", import.meta.url), "utf8"));
  assert.deepEqual(contracts.parseCreateMeetingRequest(requestFixture), requestFixture);
  assert.throws(
    () => contracts.parseCreateMeetingRequest({ title: "Board", tenantId: "attacker" }),
    /tenantId is derived from the authenticated context/,
  );
  assert.throws(
    () => contracts.parseCreateMeetingRequest({ title: "Board", scheduledAt: "2026-09-28T09:00:00.000Z", rogue: true }),
    /unsupported field/,
  );
});

test("session start request derives tenant from auth and receives idempotency via header", () => {
  const request = JSON.parse(readFileSync(new URL("../fixtures/golden/start_meeting_session_request_v1.json", import.meta.url), "utf8"));
  assert.deepEqual(contracts.parseStartMeetingSessionRequest(request), request);
  assert.throws(
    () => contracts.parseStartMeetingSessionRequest({ ...request, tenantId: "attacker" }),
    /tenant authority comes from auth/,
  );
  assert.throws(
    () => contracts.parseStartMeetingSessionRequest({ ...request, idempotencyKey: "client-body" }),
    /idempotency belongs in the request header/,
  );
});

test("capabilities and idempotency keys follow the shared vocabulary", () => {
  assert.ok(contracts.MEETING_CAPABILITIES.includes("meeting.create"));
  assert.ok(contracts.MEETING_CAPABILITIES.includes("document.approve"));
  assert.equal(contracts.isUuidV7("01937e5a-8a5e-7a11-8f4a-45d97a8d0001"), true);
  assert.equal(contracts.isUuidV7("idem-not-a-uuid"), false);
  assert.equal(contracts.parseIdempotencyKey("01937e5a-8a5e-7a11-8f4a-45d97a8d0001"), "01937e5a-8a5e-7a11-8f4a-45d97a8d0001");
  assert.throws(() => contracts.parseIdempotencyKey("idem-not-a-uuid"), /must be a UUIDv7/);
});

test("a session or source cannot cross the enclosing meeting boundary", () => {
  const wrongTenant = structuredClone(fixture);
  wrongTenant.sessions[0].tenantId = "another-tenant";
  assert.throws(() => contracts.parseMeetingAggregate(wrongTenant), /belong to the enclosing meeting and tenant/);

  const wrongSession = structuredClone(fixture);
  wrongSession.sessions[0].captureSources[0].sessionId = "another-session";
  assert.throws(() => contracts.parseMeetingAggregate(wrongSession), /must belong to its session/);
});

test("problem details retain RFC 7807 fields and safe correlation metadata", () => {
  const problem = contracts.parseProblemDetails(
    JSON.parse(readFileSync(new URL("../fixtures/golden/meeting_conflict_problem_v1.json", import.meta.url), "utf8")),
  );

  assert.equal(problem.status, 409);
  assert.equal(problem.code, "MEETING_VERSION_CONFLICT");
  assert.equal(problem.correlationId, "01937e5a-8a5e-7a11-8f4a-45d97a8d0009");
});

test("authenticated tenant context uses only the architecture capability vocabulary", () => {
  const context = JSON.parse(readFileSync(new URL("../fixtures/golden/authenticated_tenant_context_v1.json", import.meta.url), "utf8"));
  assert.deepEqual(contracts.parseAuthenticatedTenantContext(context), context);
  assert.throws(
    () => contracts.parseAuthenticatedTenantContext({ ...context, capabilities: ["meeting.root"] }),
    /shared capability vocabulary/,
  );
});

test("contract schemas are valid JSON, references resolve, and client request excludes tenant authority", () => {
  const files = readdirSync(resolve(packageRoot, "schemas")).filter((name) => name.endsWith(".schema.json"));
  const schemas = new Map(files.map((name) => [name, JSON.parse(readFileSync(resolve(packageRoot, "schemas", name), "utf8"))]));
  for (const schema of schemas.values()) {
    assert.equal(typeof schema.$schema, "string");
    assert.equal(typeof schema.title, "string");
  }

  const aggregate = schemas.get("meeting_aggregate.schema.json");
  for (const reference of [aggregate.properties.organization.$ref, aggregate.properties.meeting.$ref, aggregate.properties.sessions.items.$ref]) {
    assert.ok(existsSync(resolve(packageRoot, "schemas", reference)));
  }

  const request = schemas.get("create_meeting_request.schema.json");
  assert.equal(request.additionalProperties, false);
  assert.equal(Object.hasOwn(request.properties, "tenantId"), false);
  assert.deepEqual(
    schemas.get("authenticated_tenant_context.schema.json").properties.capabilities.items.enum,
    contracts.MEETING_CAPABILITIES,
  );
  assert.match(schemas.get("idempotency_key.schema.json").pattern, /7\[0-9a-fA-F\]/);
  assert.equal(Object.hasOwn(schemas.get("start_meeting_session_request.schema.json").properties, "tenantId"), false);
  assert.ok(schemas.get("meeting_session.schema.json").required.includes("updatedAt"));
});
