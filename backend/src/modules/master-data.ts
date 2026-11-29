import crypto from 'node:crypto';

import { Router, type Request } from 'express';
import { z } from 'zod';

import type { RequestHandler } from 'express';

import type { Benutzer, Rolle } from '../auth/types.js';
import type { Database } from '../db/pool.js';
import { protokolliere } from '../lib/changelog.js';
import {
  asyncHandler,
  HttpError,
  istDatenbankFehler,
  validiere,
} from '../lib/http.js';
import { aktuellerBenutzer, requireRole } from '../auth/middleware.js';

interface Feld {
  api: string;
  db: string;
  nurLesen?: boolean;
}

export interface RessourceKonfiguration {
  pfad: string;
  entity: string;
  tabelle: string;
  felder: Feld[];
  schema: z.ZodType<Record<string, unknown>>;
  schemaTeil: z.ZodType<Record<string, unknown>>;
  sortierung: string;
  schreibRollen: Rolle[];
  loeschRollen?: Rolle[];
  mitErsteller?: boolean;
  darfLoeschen?: (
    db: Database,
    id: string,
    benutzer: Benutzer,
  ) => Promise<boolean>;

  /// Wird beim Löschen innerhalb derselben Transaktion ausgeführt, um
  /// abhängige Datensätze mitzulöschen (Soft-Delete).
  kaskade?: (tx: Database, id: string) => Promise<void>;
  filter?: (query: Record<string, unknown>) =>
    | {
        where: string;
        values: unknown[];
      }
    | undefined;
}

const pflichtText = z.string().trim().min(1);
const text = z.string();
const status = z.enum([
  'inOrdnung',
  'inBeobachtung',
  'nichtInOrdnung',
]);

const kundenSchema = z.object({
  name: pflichtText,
  nummer: pflichtText,
  adresse: text.default(''),
  ansprechpartner: text.default(''),
  telefon: text.default(''),
  email: text.default(''),
});

const bereicheSchema = z.object({
  kundenId: z.string().uuid(),
  name: pflichtText,
  beschreibung: text.default(''),
});

const anlagenSchema = z.object({
  bereicheId: z.string().uuid(),
  name: pflichtText,
  nummer: pflichtText,
  typ: text.default(''),
  beschreibung: text.default(''),
  fotoPfad: z.string().nullable().optional(),
});

const isoDatum = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/, 'Datum muss im Format YYYY-MM-DD vorliegen');

const wartungenBasis = z.object({
  kundenId: z.string().uuid(),
  bereichId: z.string().uuid(),
  technikerId: z.string().uuid(),
  titel: text.default(''),
  beschreibung: text.default(''),
  startDatum: isoDatum,
  endDatum: isoDatum,
});

const wartungenSchema = wartungenBasis.refine(
  (wert) => wert.endDatum >= wert.startDatum,
  { message: 'Enddatum darf nicht vor dem Startdatum liegen' },
);

const wartungenTeilSchema = wartungenBasis.partial();

const komponentenSchema = z.object({
  anlagenId: z.string().uuid(),
  name: pflichtText,
  nummer: text.default(''),
  stueckzahl: z.number().int().min(1).default(1),
  beschreibung: text.default(''),
  status: status.default('inOrdnung'),
  eigenschaften: z.record(z.string(), z.unknown()).default({}),
});

// Status wird ausschließlich über /api/komponenten/:id/status geändert,
// damit jede Änderung in der Wartungshistorie landet.
const komponentenPatchSchema = komponentenSchema
  .omit({ status: true })
  .partial();

const anlagenplaeneSchema = z.object({
  bereichId: z.string().uuid(),
  name: pflichtText,
  breite: z.number().positive().max(420).default(420),
  hoehe: z.number().positive().max(297).default(297),
  raster: z.number().positive().default(10),
});

const planElementeSchema = z.object({
  planId: z.string().uuid(),
  anlagenId: z.string().uuid().nullable().optional(),
  symbolId: z.string().uuid().nullable().optional(),
  komponentenId: z.string().uuid().nullable().optional(),
  geometrie: z.record(z.string(), z.unknown()).default({}),
  x: z.number().default(0),
  y: z.number().default(0),
  breite: z.number().positive().default(100),
  hoehe: z.number().positive().default(100),
  rotation: z.number().default(0),
  zIndex: z.number().int().default(0),
  bezeichnung: text.default(''),
  eigenschaften: z.record(z.string(), z.unknown()).default({}),
});

const planSymboleSchema = z.object({
  schluessel: text.optional(),
  name: pflichtText,
  kategorie: text.default('allgemein'),
  geometrie: z.record(z.string(), z.unknown()).default({}),
  standardBreite: z.number().positive().default(100),
  standardHoehe: z.number().positive().default(100),
  empfohlenerAnlagentyp: text.optional(),
  version: z.number().int().min(1).default(1),
});

function filterNach(
  queryFeld: string,
  dbSpalte: string,
): RessourceKonfiguration['filter'] {
  return (query) => {
    const wert = query[queryFeld];
    if (wert === undefined) return undefined;

    if (typeof wert !== 'string' || !z.string().uuid().safeParse(wert).success) {
      throw new HttpError(400, `${queryFeld} muss eine UUID sein`);
    }

    return { where: `${dbSpalte} = $1`, values: [wert] };
  };
}

export const ressourcen: RessourceKonfiguration[] = [
  {
    pfad: 'kunden',
    entity: 'kunde',
    tabelle: 'app.kunden',
    felder: [
      { api: 'name', db: 'name' },
      { api: 'nummer', db: 'nummer' },
      { api: 'adresse', db: 'adresse' },
      { api: 'ansprechpartner', db: 'ansprechpartner' },
      { api: 'telefon', db: 'telefon' },
      { api: 'email', db: 'email' },
    ],
    schema: kundenSchema,
    schemaTeil: kundenSchema.partial(),
    sortierung: 'name',
    schreibRollen: ['admin'],
    kaskade: async (tx, kundenId) => {
      await tx.query(
        `UPDATE app.wartungen
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL AND kunden_id = $1`,
        [kundenId],
      );
      await tx.query(
        `UPDATE app.plan_elemente
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL
            AND plan_id IN (
              SELECT p.id
                FROM app.anlagenplaene p
                JOIN app.bereiche b ON b.id = p.bereich_id
               WHERE b.kunden_id = $1)`,
        [kundenId],
      );
      await tx.query(
        `UPDATE app.anlagenplaene
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL
            AND bereich_id IN (
              SELECT id FROM app.bereiche WHERE kunden_id = $1)`,
        [kundenId],
      );
      await tx.query(
        `UPDATE app.komponenten
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL
            AND anlagen_id IN (
              SELECT a.id
                FROM app.anlagen a
                JOIN app.bereiche b ON b.id = a.bereiche_id
               WHERE b.kunden_id = $1)`,
        [kundenId],
      );
      await tx.query(
        `UPDATE app.anlagen
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL
            AND bereiche_id IN (
              SELECT id FROM app.bereiche WHERE kunden_id = $1)`,
        [kundenId],
      );
      await tx.query(
        `UPDATE app.bereiche
            SET geloescht_am = now(), revision = revision + 1,
                aktualisiert_am = now()
          WHERE geloescht_am IS NULL AND kunden_id = $1`,
        [kundenId],
      );
    },
  },
  {
    pfad: 'bereiche',
    entity: 'bereich',
    tabelle: 'app.bereiche',
    felder: [
      { api: 'kundenId', db: 'kunden_id' },
      { api: 'name', db: 'name' },
      { api: 'beschreibung', db: 'beschreibung' },
    ],
    schema: bereicheSchema,
    schemaTeil: bereicheSchema.partial(),
    sortierung: 'name',
    schreibRollen: ['admin'],
    filter: filterNach('kundenId', 'kunden_id'),
  },
  {
    pfad: 'anlagen',
    entity: 'anlage',
    tabelle: 'app.anlagen',
    felder: [
      { api: 'bereicheId', db: 'bereiche_id' },
      { api: 'name', db: 'name' },
      { api: 'nummer', db: 'nummer' },
      { api: 'typ', db: 'typ' },
      { api: 'beschreibung', db: 'beschreibung' },
      { api: 'fotoPfad', db: 'foto_pfad' },
    ],
    schema: anlagenSchema,
    schemaTeil: anlagenSchema.partial(),
    sortierung: 'name',
    schreibRollen: ['admin'],
    filter: filterNach('bereicheId', 'bereiche_id'),
  },
  {
    pfad: 'komponenten',
    entity: 'komponente',
    tabelle: 'app.komponenten',
    felder: [
      { api: 'anlagenId', db: 'anlagen_id' },
      { api: 'name', db: 'name' },
      { api: 'nummer', db: 'nummer' },
      { api: 'stueckzahl', db: 'stueckzahl' },
      { api: 'beschreibung', db: 'beschreibung' },
      { api: 'status', db: 'status' },
      { api: 'eigenschaften', db: 'eigenschaften' },
      { api: 'erstelltVon', db: 'erstellt_von', nurLesen: true },
    ],
    schema: komponentenSchema,
    schemaTeil: komponentenPatchSchema,
    sortierung: 'name',
    schreibRollen: ['admin', 'techniker'],
    loeschRollen: ['admin', 'techniker'],
    mitErsteller: true,
    darfLoeschen: async (db, id, benutzer) => {
      if (benutzer.rolle === 'admin') return true;

      const { rows } = await db.query<{ erstellt_von: string | null }>(
        `SELECT erstellt_von FROM app.komponenten
          WHERE id = $1 AND geloescht_am IS NULL`,
        [id],
      );

      if (!rows[0]) return true;

      return rows[0].erstellt_von === benutzer.id;
    },
    filter: filterNach('anlagenId', 'anlagen_id'),
  },
  {
    pfad: 'anlagenplaene',
    entity: 'anlagenplan',
    tabelle: 'app.anlagenplaene',
    felder: [
      { api: 'bereichId', db: 'bereich_id' },
      { api: 'name', db: 'name' },
      { api: 'breite', db: 'breite' },
      { api: 'hoehe', db: 'hoehe' },
      { api: 'raster', db: 'raster' },
    ],
    schema: anlagenplaeneSchema,
    schemaTeil: anlagenplaeneSchema.partial(),
    sortierung: 'name',
    schreibRollen: ['admin'],
    filter: filterNach('bereichId', 'bereich_id'),
  },
  {
    pfad: 'plan-elemente',
    entity: 'plan_element',
    tabelle: 'app.plan_elemente',
    felder: [
      { api: 'planId', db: 'plan_id' },
      { api: 'anlagenId', db: 'anlagen_id' },
      { api: 'symbolId', db: 'symbol_id' },
      { api: 'komponentenId', db: 'komponenten_id' },
      { api: 'geometrie', db: 'geometrie' },
      { api: 'x', db: 'x' },
      { api: 'y', db: 'y' },
      { api: 'breite', db: 'breite' },
      { api: 'hoehe', db: 'hoehe' },
      { api: 'rotation', db: 'rotation' },
      { api: 'zIndex', db: 'z_index' },
      { api: 'bezeichnung', db: 'bezeichnung' },
      { api: 'eigenschaften', db: 'eigenschaften' },
    ],
    schema: planElementeSchema,
    schemaTeil: planElementeSchema.partial(),
    sortierung: 'z_index',
    schreibRollen: ['admin'],
    filter: (query) => {
      const nachPlan = filterNach('planId', 'plan_id')?.(query);
      if (nachPlan) return nachPlan;

      return filterNach('anlagenId', 'anlagen_id')?.(query);
    },
  },
  {
    pfad: 'plan-symbole',
    entity: 'plan_symbol',
    tabelle: 'app.plan_symbole',
    felder: [
      { api: 'schluessel', db: 'schluessel' },
      { api: 'name', db: 'name' },
      { api: 'kategorie', db: 'kategorie' },
      { api: 'geometrie', db: 'geometrie' },
      { api: 'standardBreite', db: 'standard_breite' },
      { api: 'standardHoehe', db: 'standard_hoehe' },
      { api: 'empfohlenerAnlagentyp', db: 'empfohlener_anlagentyp' },
      { api: 'version', db: 'version' },
    ],
    schema: planSymboleSchema,
    schemaTeil: planSymboleSchema.partial(),
    sortierung: 'name',
    schreibRollen: ['admin'],
  },
  {
    pfad: 'wartungen',
    entity: 'wartung',
    tabelle: 'app.wartungen',
    felder: [
      { api: 'kundenId', db: 'kunden_id' },
      { api: 'bereichId', db: 'bereich_id' },
      { api: 'technikerId', db: 'techniker_id' },
      { api: 'titel', db: 'titel' },
      { api: 'beschreibung', db: 'beschreibung' },
      { api: 'startDatum', db: 'start_datum' },
      { api: 'endDatum', db: 'end_datum' },
      { api: 'status', db: 'status' },
      { api: 'abgeschlossenAm', db: 'abgeschlossen_am' },
    ],
    schema: wartungenSchema,
    schemaTeil: wartungenTeilSchema,
    sortierung: 'start_datum',
    schreibRollen: ['admin'],
    mitErsteller: true,
    filter: filterNach('technikerId', 'techniker_id'),
  },
];

export function ressourceFuer(entity: string): RessourceKonfiguration {
  const ressource = ressourcen.find((eintrag) => eintrag.entity === entity);

  if (!ressource) {
    throw new HttpError(400, `Unbekannte Entität: ${entity}`);
  }

  return ressource;
}

export function zuApi(
  zeile: Record<string, unknown>,
  ressource: RessourceKonfiguration,
): Record<string, unknown> {
  const ausgabe: Record<string, unknown> = { id: zeile.id };

  for (const feld of ressource.felder) {
    ausgabe[feld.api] = zeile[feld.db];
  }

  ausgabe.revision = zeile.revision;
  ausgabe.erstelltAm = zeile.erstellt_am;
  ausgabe.aktualisiertAm = zeile.aktualisiert_am;
  ausgabe.geloeschtAm = zeile.geloescht_am ?? null;

  return ausgabe;
}

function datenbankWerte(
  payload: Record<string, unknown>,
  ressource: RessourceKonfiguration,
): Record<string, unknown> {
  const werte: Record<string, unknown> = {};

  for (const feld of ressource.felder) {
    if (feld.nurLesen) continue;

    const wert = payload[feld.api];
    if (wert !== undefined) {
      werte[feld.db] = wert;
    }
  }

  return werte;
}

function apiFehler(fehler: unknown): never {
  if (istDatenbankFehler(fehler, '23505')) {
    throw new HttpError(409, 'Eintrag existiert bereits');
  }
  if (istDatenbankFehler(fehler, '23503')) {
    throw new HttpError(400, 'Referenzierter Datensatz existiert nicht');
  }
  throw fehler;
}

export interface OperationsErgebnis {
  status: 'applied' | 'conflict';
  serverRevision?: number;
  serverPayload?: Record<string, unknown>;
}

export interface Operation {
  id?: string;
  payload: Record<string, unknown>;
  baseRevision?: number;
}

export async function wendeOperationAn(
  tx: Database,
  ressource: RessourceKonfiguration,
  operation: 'create' | 'update' | 'delete',
  eingabe: Operation,
  akteurId: string,
): Promise<OperationsErgebnis> {
  if (operation === 'create') {
    const payload = ressource.schema.parse(eingabe.payload);
    const werte = datenbankWerte(payload, ressource);

    if (ressource.mitErsteller) {
      werte['erstellt_von'] = akteurId;
    }

    const id = eingabe.id ?? crypto.randomUUID();

    let zeile: Record<string, unknown>;

    try {
      const ergebnis = await tx.query<Record<string, unknown>>(
        `INSERT INTO ${ressource.tabelle} (id, ${Object.keys(werte).join(', ')})
         VALUES ($1, ${Object.keys(werte)
           .map((_, index) => `$${index + 2}`)
           .join(', ')})
         RETURNING *`,
        [id, ...Object.values(werte)],
      );
      zeile = ergebnis.rows[0]!;
    } catch (fehler) {
      apiFehler(fehler);
    }

    const apiZeile = zuApi(zeile, ressource);
    await protokolliere(tx, {
      entity: ressource.entity,
      entityId: id,
      operation: 'upsert',
      revision: zeile.revision as number,
      payload: apiZeile,
      akteurId,
    });

    return {
      status: 'applied',
      serverRevision: zeile.revision as number,
      serverPayload: apiZeile,
    };
  }

  const id = eingabe.id;

  if (!id) {
    throw new HttpError(400, 'id fehlt');
  }

  const vorhanden = await tx.query<Record<string, unknown>>(
    `SELECT * FROM ${ressource.tabelle}
      WHERE id = $1 AND geloescht_am IS NULL`,
    [id],
  );
  const aktuell = vorhanden.rows[0];

  if (!aktuell) {
    throw new HttpError(404, 'Eintrag nicht gefunden');
  }

  if (
    eingabe.baseRevision !== undefined &&
    aktuell.revision !== eingabe.baseRevision
  ) {
    return {
      status: 'conflict',
      serverRevision: aktuell.revision as number,
      serverPayload: zuApi(aktuell, ressource),
    };
  }

  if (operation === 'delete') {
    const ergebnis = await tx.query<Record<string, unknown>>(
      `UPDATE ${ressource.tabelle}
          SET geloescht_am = now(),
              revision = revision + 1,
              aktualisiert_am = now()
        WHERE id = $1
        RETURNING *`,
      [id],
    );
    const zeile = ergebnis.rows[0]!;
    const apiZeile = zuApi(zeile, ressource);

    if (ressource.kaskade) {
      await ressource.kaskade(tx, id);
    }

    await protokolliere(tx, {
      entity: ressource.entity,
      entityId: id,
      operation: 'delete',
      revision: zeile.revision as number,
      payload: apiZeile,
      akteurId,
    });

    return {
      status: 'applied',
      serverRevision: zeile.revision as number,
      serverPayload: apiZeile,
    };
  }

  const payload = ressource.schemaTeil.parse(eingabe.payload);
  const werte = datenbankWerte(payload, ressource);
  const spalten = Object.keys(werte);

  if (spalten.length === 0) {
    return {
      status: 'applied',
      serverRevision: aktuell.revision as number,
      serverPayload: zuApi(aktuell, ressource),
    };
  }

  const ergebnis = await tx.query<Record<string, unknown>>(
    `UPDATE ${ressource.tabelle}
        SET ${spalten
          .map((spalte, index) => `${spalte} = $${index + 1}`)
          .join(', ')},
            revision = revision + 1,
            aktualisiert_am = now()
      WHERE id = $${spalten.length + 1}
      RETURNING *`,
    [...Object.values(werte), id],
  );
  const zeile = ergebnis.rows[0]!;
  const apiZeile = zuApi(zeile, ressource);

  await protokolliere(tx, {
    entity: ressource.entity,
    entityId: id,
    operation: 'upsert',
    revision: zeile.revision as number,
    payload: apiZeile,
    akteurId,
  });

  return {
    status: 'applied',
    serverRevision: zeile.revision as number,
    serverPayload: apiZeile,
  };
}

const idSchema = z.string().uuid();

function idAus(req: Request): string {
  return validiere(idSchema, req.params.id);
}

export function erzeugeMasterDataRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  for (const ressource of ressourcen) {
    const basis = `/api/${ressource.pfad}`;

    router.get(
      basis,
      asyncHandler(async (req, res) => {
        const filter = ressource.filter?.(req.query as Record<string, unknown>);
        const bedingungen = ['geloescht_am IS NULL'];
        const werte: unknown[] = [];

        if (filter) {
          bedingungen.push(filter.where.replaceAll('$1', `$${werte.length + 1}`));
          werte.push(...filter.values);
        }

        const { rows } = await db.query<Record<string, unknown>>(
          `SELECT * FROM ${ressource.tabelle}
            WHERE ${bedingungen.join(' AND ')}
            ORDER BY ${ressource.sortierung}
            LIMIT 1000`,
          werte,
        );

        res.json(rows.map((zeile) => zuApi(zeile, ressource)));
      }),
    );

    router.get(
      basis + '/:id',
      asyncHandler(async (req, res) => {
        const { rows } = await db.query<Record<string, unknown>>(
          `SELECT * FROM ${ressource.tabelle}
            WHERE id = $1 AND geloescht_am IS NULL`,
          [idAus(req)],
        );

        if (!rows[0]) {
          throw new HttpError(404, 'Eintrag nicht gefunden');
        }

        res.json(zuApi(rows[0], ressource));
      }),
    );

    router.post(
      basis,
      requireRole(...ressource.schreibRollen),
      asyncHandler(async (req, res) => {
        const payload = validiere(ressource.schema, req.body);
        const benutzer = (res.locals as { benutzer: { id: string } }).benutzer;

        const ergebnis = await db.transaction((tx) =>
          wendeOperationAn(
            tx,
            ressource,
            'create',
            { payload },
            benutzer.id,
          ),
        );

        res.status(201).json(ergebnis.serverPayload);
      }),
    );

    router.patch(
      basis + '/:id',
      requireRole(...ressource.schreibRollen),
      asyncHandler(async (req, res) => {
        const payload = validiere(ressource.schemaTeil, req.body);
        const baseRevision =
          req.body && typeof req.body.baseRevision === 'number'
            ? req.body.baseRevision
            : undefined;
        const benutzer = (res.locals as { benutzer: { id: string } }).benutzer;

        const ergebnis = await db.transaction((tx) =>
          wendeOperationAn(
            tx,
            ressource,
            'update',
            { id: idAus(req), payload, baseRevision },
            benutzer.id,
          ),
        );

        if (ergebnis.status === 'conflict') {
          res.status(409).json({
            error: 'Konflikt: Der Datensatz wurde zwischenzeitlich geändert',
            serverRevision: ergebnis.serverRevision,
            serverPayload: ergebnis.serverPayload,
          });
          return;
        }

        res.json(ergebnis.serverPayload);
      }),
    );

    router.delete(
      basis + '/:id',
      requireRole(...(ressource.loeschRollen ?? ressource.schreibRollen)),
      asyncHandler(async (req, res) => {
        const benutzer = aktuellerBenutzer(res);
        const id = idAus(req);

        if (
          ressource.darfLoeschen &&
          !(await ressource.darfLoeschen(db, id, benutzer))
        ) {
          throw new HttpError(403, 'Fehlende Berechtigung');
        }

        const baseRevision =
          req.body && typeof req.body.baseRevision === 'number'
            ? req.body.baseRevision
            : undefined;

        const ergebnis = await db.transaction((tx) =>
          wendeOperationAn(
            tx,
            ressource,
            'delete',
            { id, payload: {}, baseRevision },
            benutzer.id,
          ),
        );

        if (ergebnis.status === 'conflict') {
          res.status(409).json({
            error: 'Konflikt: Der Datensatz wurde zwischenzeitlich geändert',
            serverRevision: ergebnis.serverRevision,
            serverPayload: ergebnis.serverPayload,
          });
          return;
        }

        res.status(204).end();
      }),
    );
  }

  return router;
}
