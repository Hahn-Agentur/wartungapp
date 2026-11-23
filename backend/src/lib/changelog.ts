import type { Database } from '../db/pool.js';

export interface Aenderung {
  entity: string;
  entityId: string;
  operation: 'upsert' | 'delete';
  revision: number;
  payload: unknown;
  akteurId: string;
}

export async function protokolliere(
  tx: Database,
  aenderung: Aenderung,
): Promise<void> {
  await tx.query(
    `INSERT INTO app.aenderungslog
       (entity, entity_id, operation, revision, payload, akteur_id)
     VALUES ($1, $2, $3, $4, $5, $6)`,
    [
      aenderung.entity,
      aenderung.entityId,
      aenderung.operation,
      aenderung.revision,
      aenderung.payload,
      aenderung.akteurId,
    ],
  );
}
