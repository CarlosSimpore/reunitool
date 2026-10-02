import { sql, type Kysely, type Transaction } from 'kysely';

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/iu;

export type TenantId = string & { readonly __tenantId: unique symbol };

export class TenantContextError extends Error {
  constructor() {
    super('A valid tenant UUID is required.');
    this.name = 'TenantContextError';
  }
}

export function parseTenantId(value: unknown): TenantId {
  if (typeof value !== 'string' || !UUID_PATTERN.test(value)) throw new TenantContextError();
  return value.toLowerCase() as TenantId;
}

export async function withTenantTransaction<DB, Result>(
  db: Kysely<DB>,
  tenant: TenantId | string,
  work: (transaction: Transaction<DB>) => Promise<Result>,
): Promise<Result> {
  const tenantId = parseTenantId(tenant);
  return db.transaction().execute(async (transaction) => {
    await sql`select set_config('app.current_tenant_id', ${tenantId}, true)`.execute(transaction);
    return work(transaction);
  });
}
