import type { CaptureSourceType, MeetingSession } from "./meeting_session.js";

export const MEETING_CONTRACT_VERSION = 1 as const;
export const IDEMPOTENCY_HEADER = "Idempotency-Key" as const;

export const MEETING_CAPABILITIES = [
  "meeting.create",
  "meeting.manage",
  "capture.control",
  "transcript.review",
  "decision.confirm",
  "document.submit",
  "document.approve",
  "action.update_own",
  "action.manage_all",
  "rule_pack.manage",
  "audit.read",
] as const;

export type MeetingCapability = (typeof MEETING_CAPABILITIES)[number];
export type IdempotencyKey = string & { readonly __idempotencyKey: unique symbol };

export type MeetingStatus =
  | "DRAFT"
  | "PREPARATION"
  | "IN_PROGRESS"
  | "CONCLUDED"
  | "ARCHIVED";

export interface Organization {
  id: string;
  name: string;
  code: string;
  version: number;
}

export interface Meeting {
  id: string;
  tenantId: string;
  title: string;
  scheduledAt: string;
  location?: string;
  status: MeetingStatus;
  version: number;
  createdAt: string;
  updatedAt: string;
}

/**
 * Server-derived request context. Never deserialize this object from a client
 * request body; tenantId and capabilities come from authenticated membership.
 */
export interface AuthenticatedTenantContext {
  tenantId: string;
  userId: string;
  capabilities: MeetingCapability[];
}

/** Client body for POST /api/v1/meetings. Tenant scope is carried by auth. */
export interface CreateMeetingRequest {
  title: string;
  scheduledAt: string;
  location?: string;
}

/** Client body for POST /api/v1/meetings/{meetingId}/sessions; meetingId is path-only. */
export interface StartMeetingSessionRequest {
  sourceType?: CaptureSourceType;
  clientSessionId?: string;
  startedAt?: string;
}

/** Server command assembled after authentication and header validation. */
export interface CreateMeetingCommand {
  request: CreateMeetingRequest;
  tenantContext: AuthenticatedTenantContext;
  idempotencyKey: IdempotencyKey;
}

/**
 * Server command assembled from the path, request, authenticated context and
 * header. Idempotency is scoped by tenant, actor, operation and meetingId;
 * the request body is fingerprinted separately.
 */
export interface StartMeetingSessionCommand {
  meetingId: string;
  request: StartMeetingSessionRequest;
  tenantContext: AuthenticatedTenantContext;
  idempotencyKey: IdempotencyKey;
}

/**
 * Read projection for a Meeting and its temporal sessions. Sessions remain
 * separate records, and each session owns its CaptureSources.
 */
export interface MeetingAggregate {
  contractVersion: typeof MEETING_CONTRACT_VERSION;
  organization: Organization;
  meeting: Meeting;
  sessions: MeetingSession[];
}

/** RFC 7807 Problem Details plus stable, non-sensitive application metadata. */
export interface ProblemDetails {
  type: string;
  title: string;
  status: number;
  detail?: string;
  instance?: string;
  code?: string;
  correlationId?: string;
  [extension: string]: unknown;
}

const meetingStatuses = new Set<MeetingStatus>([
  "DRAFT",
  "PREPARATION",
  "IN_PROGRESS",
  "CONCLUDED",
  "ARCHIVED",
]);

function record(value: unknown, name: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new TypeError(`${name} must be an object`);
  }
  return value as Record<string, unknown>;
}

function nonEmptyString(value: unknown, name: string): asserts value is string {
  if (typeof value !== "string" || value.trim().length === 0) {
    throw new TypeError(`${name} must be a non-empty string`);
  }
}

function dateTime(value: unknown, name: string): asserts value is string {
  nonEmptyString(value, name);
  const match =
    /^(\d{4})-(\d{2})-(\d{2})T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d+)?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)$/.exec(value);
  const date = match === null ? Number.NaN : Date.parse(`${value.slice(0, 10)}T00:00:00.000Z`);
  const normalizedDate = Number.isNaN(date) ? undefined : new Date(date).toISOString().slice(0, 10);
  if (
    match === null ||
    normalizedDate !== value.slice(0, 10) ||
    Number.isNaN(Date.parse(value))
  ) {
    throw new TypeError(`${name} must be an ISO-8601 date-time`);
  }
}

export function isUuidV7(value: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

export function parseIdempotencyKey(value: string | undefined): IdempotencyKey {
  if (value === undefined || !isUuidV7(value)) {
    throw new TypeError(`${IDEMPOTENCY_HEADER} must be a UUIDv7`);
  }
  return value.toLowerCase() as IdempotencyKey;
}

export function parseCreateMeetingRequest(value: unknown): CreateMeetingRequest {
  const input = record(value, "CreateMeetingRequest");
  if (Object.hasOwn(input, "tenantId") || Object.hasOwn(input, "organizationId")) {
    throw new TypeError("tenantId is derived from the authenticated context, not the request body");
  }
  if (Object.keys(input).some((key) => !["title", "scheduledAt", "location"].includes(key))) {
    throw new TypeError("CreateMeetingRequest contains an unsupported field");
  }
  nonEmptyString(input.title, "title");
  dateTime(input.scheduledAt, "scheduledAt");
  if (input.location !== undefined && typeof input.location !== "string") {
    throw new TypeError("location must be a string when provided");
  }
  return {
    title: input.title,
    scheduledAt: input.scheduledAt,
    ...(input.location === undefined ? {} : { location: input.location }),
  };
}

export function parseStartMeetingSessionRequest(value: unknown): StartMeetingSessionRequest {
  const input = record(value, "StartMeetingSessionRequest");
  if (["tenantId", "organizationId", "idempotencyKey"].some((field) => Object.hasOwn(input, field))) {
    throw new TypeError("tenant authority comes from auth and idempotency belongs in the request header");
  }
  if (Object.keys(input).some((key) => !["sourceType", "clientSessionId", "startedAt"].includes(key))) {
    throw new TypeError("StartMeetingSessionRequest contains an unsupported field");
  }
  if (input.sourceType !== undefined && !["MOBILE_MIC", "ROOM_MIC", "IMPORTED_AUDIO", "IMPORTED_TRANSCRIPT"].includes(String(input.sourceType))) {
    throw new TypeError("sourceType is not supported");
  }
  if (input.clientSessionId !== undefined) nonEmptyString(input.clientSessionId, "clientSessionId");
  if (input.startedAt !== undefined) dateTime(input.startedAt, "startedAt");
  const request: StartMeetingSessionRequest = {};
  if (input.sourceType !== undefined) request.sourceType = input.sourceType as CaptureSourceType;
  if (input.clientSessionId !== undefined) request.clientSessionId = input.clientSessionId as string;
  if (input.startedAt !== undefined) request.startedAt = input.startedAt as string;
  return request;
}

export function parseAuthenticatedTenantContext(value: unknown): AuthenticatedTenantContext {
  const input = record(value, "AuthenticatedTenantContext");
  if (Object.keys(input).some((key) => !["tenantId", "userId", "capabilities"].includes(key))) {
    throw new TypeError("AuthenticatedTenantContext contains an unsupported field");
  }
  nonEmptyString(input.tenantId, "tenantId");
  nonEmptyString(input.userId, "userId");
  if (!Array.isArray(input.capabilities) || input.capabilities.some((capability) =>
    typeof capability !== "string" || !MEETING_CAPABILITIES.includes(capability as MeetingCapability))) {
    throw new TypeError("capabilities must use the shared capability vocabulary");
  }
  if (new Set(input.capabilities).size !== input.capabilities.length) {
    throw new TypeError("capabilities must be unique");
  }
  return input as unknown as AuthenticatedTenantContext;
}

export function parseMeetingAggregate(value: unknown): MeetingAggregate {
  const input = record(value, "MeetingAggregate");
  if (input.contractVersion !== MEETING_CONTRACT_VERSION) {
    throw new TypeError(`unsupported MeetingAggregate contractVersion: ${String(input.contractVersion)}`);
  }

  const organization = record(input.organization, "organization");
  nonEmptyString(organization.id, "organization.id");
  nonEmptyString(organization.name, "organization.name");
  nonEmptyString(organization.code, "organization.code");
  if (!Number.isInteger(organization.version) || (organization.version as number) < 1) {
    throw new TypeError("organization.version must be a positive integer");
  }

  const meeting = record(input.meeting, "meeting");
  nonEmptyString(meeting.id, "meeting.id");
  nonEmptyString(meeting.tenantId, "meeting.tenantId");
  nonEmptyString(meeting.title, "meeting.title");
  dateTime(meeting.scheduledAt, "meeting.scheduledAt");
  if (meeting.location !== undefined && typeof meeting.location !== "string") {
    throw new TypeError("meeting.location must be a string when provided");
  }
  dateTime(meeting.createdAt, "meeting.createdAt");
  dateTime(meeting.updatedAt, "meeting.updatedAt");
  if (meeting.tenantId !== organization.id) {
    throw new TypeError("meeting.tenantId must match organization.id");
  }
  if (typeof meeting.status !== "string" || !meetingStatuses.has(meeting.status as MeetingStatus)) {
    throw new TypeError("meeting.status is not supported by contract version 1");
  }
  if (!Number.isInteger(meeting.version) || (meeting.version as number) < 1) {
    throw new TypeError("meeting.version must be a positive integer");
  }
  if (!Array.isArray(input.sessions)) {
    throw new TypeError("sessions must be an array");
  }

  const sessionNumbers = new Set<number>();
  for (const [index, rawSession] of input.sessions.entries()) {
    const session = record(rawSession, `sessions[${index}]`);
    nonEmptyString(session.id, `sessions[${index}].id`);
    if (session.meetingId !== meeting.id || session.tenantId !== meeting.tenantId) {
      throw new TypeError(`sessions[${index}] must belong to the enclosing meeting and tenant`);
    }
    if (typeof session.status !== "string" || !["ACTIVE", "PAUSED", "CONCLUDED", "CANCELLED"].includes(session.status)) {
      throw new TypeError(`sessions[${index}].status is not supported`);
    }
    dateTime(session.startedAt, `sessions[${index}].startedAt`);
    if (session.endedAt !== undefined && session.endedAt !== null) {
      dateTime(session.endedAt, `sessions[${index}].endedAt`);
    }
    nonEmptyString(session.idempotencyKey, `sessions[${index}].idempotencyKey`);
    dateTime(session.createdAt, `sessions[${index}].createdAt`);
    const updatedAt = session.updatedAt === undefined ? session.createdAt : session.updatedAt;
    dateTime(updatedAt, `sessions[${index}].updatedAt`);
    if (typeof session.sessionNumber !== "number" || !Number.isInteger(session.sessionNumber) || session.sessionNumber < 1) {
      throw new TypeError(`sessions[${index}].sessionNumber must be a positive integer`);
    }
    if (sessionNumbers.has(session.sessionNumber)) {
      throw new TypeError("sessionNumber values must be unique within a meeting");
    }
    sessionNumbers.add(session.sessionNumber);
    if (!Array.isArray(session.captureSources)) {
      throw new TypeError(`sessions[${index}].captureSources must be an array`);
    }
    for (const [sourceIndex, rawSource] of session.captureSources.entries()) {
      const source = record(rawSource, `sessions[${index}].captureSources[${sourceIndex}]`);
      nonEmptyString(source.id, `sessions[${index}].captureSources[${sourceIndex}].id`);
      if (source.sessionId !== session.id) {
        throw new TypeError(`sessions[${index}].captureSources[${sourceIndex}] must belong to its session`);
      }
      if (typeof source.type !== "string" || !["MOBILE_MIC", "ROOM_MIC", "IMPORTED_AUDIO", "IMPORTED_TRANSCRIPT"].includes(source.type)) {
        throw new TypeError(`sessions[${index}].captureSources[${sourceIndex}].type is not supported`);
      }
      nonEmptyString(source.name, `sessions[${index}].captureSources[${sourceIndex}].name`);
      nonEmptyString(source.adapterDescriptor, `sessions[${index}].captureSources[${sourceIndex}].adapterDescriptor`);
      if (typeof source.isPrimary !== "boolean" || typeof source.isMock !== "boolean") {
        throw new TypeError(`sessions[${index}].captureSources[${sourceIndex}] flags must be booleans`);
      }
    }
  }

  const sessions = input.sessions.map((rawSession) => {
    const session = record(rawSession, "MeetingSession");
    const captureSources = (session.captureSources as unknown[]).map((rawSource) => {
      const source = record(rawSource, "CaptureSource");
      return {
        id: source.id,
        sessionId: source.sessionId,
        type: source.type,
        name: source.name,
        isPrimary: source.isPrimary,
        isMock: source.isMock,
        adapterDescriptor: source.adapterDescriptor,
        ...(source.metadata === undefined ? {} : { metadata: source.metadata }),
      };
    });
    return {
      id: session.id,
      meetingId: session.meetingId,
      tenantId: session.tenantId,
      sessionNumber: session.sessionNumber,
      status: session.status,
      startedAt: session.startedAt,
      ...(session.endedAt === undefined ? {} : { endedAt: session.endedAt }),
      captureSources,
      idempotencyKey: session.idempotencyKey,
      createdAt: session.createdAt,
      updatedAt: session.updatedAt === undefined ? session.createdAt : session.updatedAt,
    };
  });
  return {
    contractVersion: MEETING_CONTRACT_VERSION,
    organization: {
      id: organization.id,
      name: organization.name,
      code: organization.code,
      version: organization.version,
    },
    meeting: {
      id: meeting.id,
      tenantId: meeting.tenantId,
      title: meeting.title,
      scheduledAt: meeting.scheduledAt,
      ...(meeting.location === undefined ? {} : { location: meeting.location }),
      status: meeting.status,
      version: meeting.version,
      createdAt: meeting.createdAt,
      updatedAt: meeting.updatedAt,
    },
    sessions,
  } as unknown as MeetingAggregate;
}

export function parseProblemDetails(value: unknown): ProblemDetails {
  const input = record(value, "ProblemDetails");
  nonEmptyString(input.type, "type");
  nonEmptyString(input.title, "title");
  if (!Number.isInteger(input.status) || (input.status as number) < 400 || (input.status as number) > 599) {
    throw new TypeError("status must be an HTTP error status from 400 to 599");
  }
  for (const field of ["detail", "instance", "code", "correlationId"] as const) {
    if (input[field] !== undefined && typeof input[field] !== "string") {
      throw new TypeError(`${field} must be a string when provided`);
    }
  }
  return input as ProblemDetails;
}
