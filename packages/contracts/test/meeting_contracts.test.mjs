import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { createRequire } from "node:module";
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
  assert.throws(
    () => contracts.parseCreateMeetingRequest({ title: "   ", scheduledAt: "2026-09-28T09:00:00.000Z" }),
    /non-empty string/,
  );
  assert.throws(
    () => contracts.parseCreateMeetingRequest({ title: "Board", scheduledAt: "2026-09-28" }),
    /ISO-8601 date-time/,
  );
  for (const scheduledAt of [
    "2026-02-30T09:00:00.000Z",
    "2026-09-28T24:00:00.000Z",
    "2026-09-28T09:00:00.000+24:00",
  ]) {
    assert.throws(
      () => contracts.parseCreateMeetingRequest({ title: "Board", scheduledAt }),
      /ISO-8601 date-time/,
    );
  }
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
  assert.throws(
    () => contracts.parseStartMeetingSessionRequest({ ...request, meetingId: "must-be-in-path" }),
    /unsupported field/,
  );
  for (const field of ["sourceType", "clientSessionId", "startedAt"]) {
    assert.throws(
      () => contracts.parseStartMeetingSessionRequest({ ...request, [field]: null }),
    );
  }
});

test("capabilities and idempotency keys follow the shared vocabulary", () => {
  assert.ok(contracts.MEETING_CAPABILITIES.includes("meeting.create"));
  assert.ok(contracts.MEETING_CAPABILITIES.includes("document.approve"));
  assert.equal(contracts.isUuidV7("01937e5a-8a5e-7a11-8f4a-45d97a8d0001"), true);
  assert.equal(contracts.isUuidV7("idem-not-a-uuid"), false);
  assert.equal(contracts.isUuidV7("550e8400-e29b-41d4-a716-446655440000"), false);
  assert.equal(contracts.parseIdempotencyKey("01937e5a-8a5e-7a11-8f4a-45d97a8d0001"), "01937e5a-8a5e-7a11-8f4a-45d97a8d0001");
  assert.throws(() => contracts.parseIdempotencyKey("idem-not-a-uuid"), /must be a UUIDv7/);
  assert.throws(() => contracts.parseIdempotencyKey("550e8400-e29b-41d4-a716-446655440000"), /must be a UUIDv7/);
});

test("a session or source cannot cross the enclosing meeting boundary", () => {
  const wrongTenant = structuredClone(fixture);
  wrongTenant.sessions[0].tenantId = "another-tenant";
  assert.throws(() => contracts.parseMeetingAggregate(wrongTenant), /belong to the enclosing meeting and tenant/);

  const wrongSession = structuredClone(fixture);
  wrongSession.sessions[0].captureSources[0].sessionId = "another-session";
  assert.throws(() => contracts.parseMeetingAggregate(wrongSession), /must belong to its session/);
});

test("v1 response parsers ignore additive fields and default optional session updatedAt", () => {
  const aggregate = structuredClone(fixture);
  aggregate.newAggregateField = "future";
  aggregate.organization.newOrganizationField = "future";
  aggregate.meeting.newMeetingField = "future";
  aggregate.sessions[0].newSessionField = "future";
  aggregate.sessions[0].captureSources[0].newSourceField = "future";
  delete aggregate.sessions[0].updatedAt;

  const parsed = contracts.parseMeetingAggregate(aggregate);
  assert.equal(parsed.sessions[0].updatedAt, parsed.sessions[0].createdAt);
  assert.equal(Object.hasOwn(parsed, "newAggregateField"), false);
  assert.equal(Object.hasOwn(parsed.organization, "newOrganizationField"), false);
  assert.equal(Object.hasOwn(parsed.meeting, "newMeetingField"), false);
  assert.equal(Object.hasOwn(parsed.sessions[0], "newSessionField"), false);
  assert.equal(Object.hasOwn(parsed.sessions[0].captureSources[0], "newSourceField"), false);
  assert.equal(Object.hasOwn(aggregate.sessions[0], "updatedAt"), false);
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
  assert.equal(aggregate.properties.organization.$ref, schemas.get("organization.schema.json").$id);
  assert.equal(aggregate.properties.meeting.$ref, schemas.get("meeting.schema.json").$id);
  assert.equal(aggregate.properties.sessions.items.$ref, schemas.get("meeting_session.schema.json").$id);
  assert.notEqual(aggregate.additionalProperties, false);
  assert.notEqual(schemas.get("organization.schema.json").additionalProperties, false);
  assert.notEqual(schemas.get("meeting.schema.json").additionalProperties, false);

  const request = schemas.get("create_meeting_request.schema.json");
  assert.equal(request.additionalProperties, false);
  assert.equal(Object.hasOwn(request.properties, "tenantId"), false);
  assert.equal(new RegExp(request.properties.title.pattern).test("   "), false);
  assert.equal(new RegExp(request.properties.title.pattern).test("Board"), true);
  assert.deepEqual(
    schemas.get("authenticated_tenant_context.schema.json").properties.capabilities.items.enum,
    contracts.MEETING_CAPABILITIES,
  );
  assert.match(schemas.get("idempotency_key.schema.json").pattern, /7\[0-9a-fA-F\]/);
  assert.equal(Object.hasOwn(schemas.get("start_meeting_session_request.schema.json").properties, "tenantId"), false);
  assert.equal(Object.hasOwn(schemas.get("start_meeting_session_request.schema.json").properties, "meetingId"), false);
  assert.equal(schemas.get("meeting_session.schema.json").required.includes("updatedAt"), false);
});
