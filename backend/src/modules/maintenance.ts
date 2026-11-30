import crypto from 'node:crypto';
import path from 'node:path';

import { Router, type RequestHandler } from 'express';
import multer from 'multer';
import { z } from 'zod';

import { aktuellerBenutzer } from '../auth/middleware.js';
import type { Benutzer } from '../auth/types.js';
import { env } from '../config/env.js';
import type { Database } from '../db/pool.js';
import { protokolliere } from '../lib/changelog.js';
import { loescheFoto, sendeFoto, speichereFoto } from '../lib/foto-speicher.js';
import {
  asyncHandler,
  HttpError,
  validiere,
} from '../lib/http.js';
import {
  ressourceFuer,
  zuApi,
} from './master-data.js';

const statusSchema = z.enum([
  'inOrdnung',
  'inBeobachtung',
  'nichtInOrdnung',
]);

export type KomponentenStatus = z.infer<typeof statusSchema>;

const statusWechselSchema = z.object({
  neuerStatus: statusSchema,
  bemerkung: z.string().max(2000).default(''),
  ereignetAm: z.coerce.date().optional(),
  elementId: z.string().uuid().nullable().optional(),
  wartungId: z.string().uuid().nullable().optional(),
});

export interface StatusWechselEingabe {
  komponenteId: string;
  neuerStatus: KomponentenStatus;
  bemerkung: string;
  ereignetAm: Date;
  elementId?: string | null;
  wartungId?: string | null;
  clientEreignisId?: string;
}

interface KomponentenKontext {
  id: string;
  komponente_name: string;
  komponente_nummer: string;
  status: KomponentenStatus;
  status_geaendert_am: Date;
  anlagen_id: string;
  anlage_name: string;
  bereich_id: string;
  bereich_name: string;
  kunden_id: string;
  kunde_name: string;
}

interface HistorienZeile {
  id: string;
  kunden_id: string;
  bereich_id: string;
  anlage_id: string;
  element_id: string | null;
  komponente_id: string;
  wartung_id: string | null;
  alter_status: string;
  neuer_status: string;
  techniker_id: string;
  bemerkung: string;
  ereignet_am: Date;
  erstellt_am: Date;
  client_ereignis_id: string;
  kunde_name: string;
  bereich_name: string;
  anlage_name: string;
  element_bezeichnung: string;
  komponente_name: string;
  komponente_nummer: string;
}

export function historieZuApi(
  zeile: HistorienZeile & { techniker_name?: string },
): Record<string, unknown> {
  return {
    id: zeile.id,
    kundenId: zeile.kunden_id,
    bereichId: zeile.bereich_id,
    anlageId: zeile.anlage_id,
    elementId: zeile.element_id,
    komponenteId: zeile.komponente_id,
    wartungId: zeile.wartung_id,
    alterStatus: zeile.alter_status,
    neuerStatus: zeile.neuer_status,
    technikerId: zeile.techniker_id,
    technikerName: zeile.techniker_name ?? null,
    bemerkung: zeile.bemerkung,
    ereignetAm: zeile.ereignet_am,
    erstelltAm: zeile.erstellt_am,
    clientEreignisId: zeile.client_ereignis_id,
    kundeName: zeile.kunde_name,
    bereichName: zeile.bereich_name,
    anlageName: zeile.anlage_name,
    elementBezeichnung: zeile.element_bezeichnung,
    komponenteName: zeile.komponente_name,
    komponenteNummer: zeile.komponente_nummer,
  };
}

async function ladeKontext(
  tx: Database,
  komponenteId: string,
): Promise<KomponentenKontext> {
  const { rows } = await tx.query<KomponentenKontext>(
    `SELECT k.id,
            k.name AS komponente_name,
            k.nummer AS komponente_nummer,
            k.status,
            k.status_geaendert_am,
            k.anlagen_id,
            a.name AS anlage_name,
            b.id AS bereich_id,
            b.name AS bereich_name,
            ku.id AS kunden_id,
            ku.name AS kunde_name
       FROM app.komponenten k
       JOIN app.anlagen a ON a.id = k.anlagen_id
       JOIN app.bereiche b ON b.id = a.bereiche_id
       JOIN app.kunden ku ON ku.id = b.kunden_id
      WHERE k.id = $1 AND k.geloescht_am IS NULL
      FOR UPDATE OF k`,
    [komponenteId],
  );

  if (!rows[0]) {
    throw new HttpError(404, 'Komponente nicht gefunden');
  }

  return rows[0];
}

async function elementBezeichnung(
  tx: Database,
  elementId: string | null | undefined,
  anlagenId: string,
): Promise<string> {
  if (!elementId) return '';

  const { rows } = await tx.query<{ bezeichnung: string }>(
    `SELECT bezeichnung
       FROM app.plan_elemente
      WHERE id = $1 AND anlagen_id = $2 AND geloescht_am IS NULL`,
    [elementId, anlagenId],
  );

  if (!rows[0]) {
    throw new HttpError(400, 'Anlagenelement gehört nicht zu dieser Anlage');
  }

  return rows[0].bezeichnung;
}

async function ladeKomponente(
  tx: Database,
  komponenteId: string,
): Promise<Record<string, unknown>> {
  const { rows } = await tx.query<Record<string, unknown>>(
    'SELECT * FROM app.komponenten WHERE id = $1',
    [komponenteId],
  );

  if (!rows[0]) {
    throw new HttpError(404, 'Komponente nicht gefunden');
  }

  return rows[0];
}

/**
 * Führt einen Statuswechsel in einer bestehenden Transaktion aus.
 * Wird sowohl von der REST-Route als auch vom Offline-Sync genutzt.
 */
export async function statusWechselInTransaktion(
  tx: Database,
  benutzer: Benutzer,
  eingabe: StatusWechselEingabe,
): Promise<{
  komponente: Record<string, unknown>;
  historie: Record<string, unknown>;
  bereitsVorhanden: boolean;
}> {
  const clientEreignisId =
    eingabe.clientEreignisId ?? crypto.randomUUID();

  const vorhandeneHistorie = await tx.query<HistorienZeile>(
    'SELECT * FROM app.wartungshistorie WHERE client_ereignis_id = $1',
    [clientEreignisId],
  );

  if (vorhandeneHistorie.rows[0]) {
    return {
      komponente: zuApi(
        await ladeKomponente(tx, eingabe.komponenteId),
        ressourceFuer('komponente'),
      ),
      historie: historieZuApi(vorhandeneHistorie.rows[0]),
      bereitsVorhanden: true,
    };
  }

  const kontext = await ladeKontext(tx, eingabe.komponenteId);

  const wartungId = eingabe.wartungId ?? null;

  if (wartungId) {
    const wartung = await tx.query<{
      techniker_id: string;
      bereich_id: string;
    }>(
      `SELECT techniker_id, bereich_id
         FROM app.wartungen
        WHERE id = $1 AND geloescht_am IS NULL`,
      [wartungId],
    );

    const wartungsZeile = wartung.rows[0];

    if (!wartungsZeile) {
      throw new HttpError(404, 'Wartung nicht gefunden');
    }

    if (benutzer.rolle !== 'admin' && wartungsZeile.techniker_id !== benutzer.id) {
      throw new HttpError(403, 'Wartung ist einem anderen Techniker zugewiesen');
    }

    if (wartungsZeile.bereich_id !== kontext.bereich_id) {
      throw new HttpError(
        400,
        'Komponente gehört nicht zum Bereich der Wartung',
      );
    }

    // Erste Prüfung startet die Wartung.
    await tx.query(
      `UPDATE app.wartungen
          SET status = 'inArbeit', revision = revision + 1,
              aktualisiert_am = now()
        WHERE id = $1 AND status = 'geplant'`,
      [wartungId],
    );
  }

  // Im Wartungskontext ist auch eine Bestätigung ohne Statusänderung erlaubt.
  if (kontext.status === eingabe.neuerStatus && !wartungId) {
    throw new HttpError(400, 'Die Komponente hat diesen Status bereits');
  }

  const bezeichnung = await elementBezeichnung(
    tx,
    eingabe.elementId,
    kontext.anlagen_id,
  );

  let komponenteZeile: Record<string, unknown>;

  if (eingabe.ereignetAm >= kontext.status_geaendert_am) {
    const aktualisiert = await tx.query<Record<string, unknown>>(
      `UPDATE app.komponenten
          SET status = $1,
              status_geaendert_am = $2,
              revision = revision + 1,
              aktualisiert_am = now()
        WHERE id = $3
        RETURNING *`,
      [eingabe.neuerStatus, eingabe.ereignetAm, eingabe.komponenteId],
    );
    komponenteZeile = aktualisiert.rows[0]!;
  } else {
    komponenteZeile = await ladeKomponente(tx, eingabe.komponenteId);
  }

  const historieErgebnis = await tx.query<HistorienZeile>(
    `INSERT INTO app.wartungshistorie
       (kunden_id, bereich_id, anlage_id, element_id, komponente_id,
        alter_status, neuer_status, techniker_id, bemerkung, ereignet_am,
        client_ereignis_id, kunde_name, bereich_name, anlage_name,
        element_bezeichnung, komponente_name, komponente_nummer, wartung_id)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11,
             $12, $13, $14, $15, $16, $17, $18)
     ON CONFLICT (client_ereignis_id) DO NOTHING
     RETURNING *`,
    [
      kontext.kunden_id,
      kontext.bereich_id,
      kontext.anlagen_id,
      eingabe.elementId ?? null,
      eingabe.komponenteId,
      kontext.status,
      eingabe.neuerStatus,
      benutzer.id,
      eingabe.bemerkung,
      eingabe.ereignetAm,
      clientEreignisId,
      kontext.kunde_name,
      kontext.bereich_name,
      kontext.anlage_name,
      bezeichnung,
      kontext.komponente_name,
      kontext.komponente_nummer,
      wartungId,
    ],
  );
  const historie = historieErgebnis.rows[0]!;

  const komponenteApi = zuApi(
    komponenteZeile,
    ressourceFuer('komponente'),
  );

  await protokolliere(tx, {
    entity: 'komponente',
    entityId: eingabe.komponenteId,
    operation: 'upsert',
    revision: komponenteZeile.revision as number,
    payload: komponenteApi,
    akteurId: benutzer.id,
  });

  await protokolliere(tx, {
    entity: 'wartungshistorie',
    entityId: historie.id,
    operation: 'upsert',
    revision: 1,
    payload: historieZuApi(historie),
    akteurId: benutzer.id,
  });

  return {
    komponente: komponenteApi,
    historie: historieZuApi(historie),
    bereitsVorhanden: false,
  };
}

const fotoEingabeSchema = z.object({
  komponenteId: z.string().uuid(),
  historieId: z.string().uuid().optional(),
  aufgenommenAm: z.coerce.date().optional(),
  clientFotoId: z.string().min(1).optional(),
  beschreibung: z.string().max(500).optional(),
});

interface FotoZeile {
  id: string;
  komponente_id: string | null;
  historie_id: string | null;
  anlage_id: string | null;
  dateipfad: string;
  mime_typ: string;
  beschreibung: string;
  aufgenommen_am: Date;
  techniker_id: string;
  erstellt_am: Date;
  client_foto_id: string | null;
}

function fotoZuApi(zeile: FotoZeile): Record<string, unknown> {
  return {
    id: zeile.id,
    komponenteId: zeile.komponente_id,
    historieId: zeile.historie_id,
    anlageId: zeile.anlage_id,
    mimeTyp: zeile.mime_typ,
    beschreibung: zeile.beschreibung,
    aufgenommenAm: zeile.aufgenommen_am,
    technikerId: zeile.techniker_id,
    erstelltAm: zeile.erstellt_am,
    clientFotoId: zeile.client_foto_id,
    dateiUrl: `/api/fotos/${zeile.id}/datei`,
  };
}

export function erzeugeMaintenanceRouter(
  db: Database,
  auth: RequestHandler,
): Router {
  const router = Router();
  router.use('/api', auth);

  router.post(
    '/api/komponenten/:id/status',
    asyncHandler(async (req, res) => {
      const komponenteId = validiere(z.string().uuid(), req.params.id);
      const eingabe = validiere(statusWechselSchema, req.body);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction((tx) =>
        statusWechselInTransaktion(tx, benutzer, {
          komponenteId,
          neuerStatus: eingabe.neuerStatus,
          bemerkung: eingabe.bemerkung,
          ereignetAm: eingabe.ereignetAm ?? new Date(),
          elementId: eingabe.elementId,
          wartungId: eingabe.wartungId,
        }),
      );

      res.status(201).json(ergebnis);
    }),
  );

  router.get(
    '/api/wartungshistorie',
    asyncHandler(async (req, res) => {
      const bedingungen: string[] = [];
      const werte: unknown[] = [];

      const filter: Array<[string, string]> = [
        ['komponenteId', 'komponente_id'],
        ['anlageId', 'anlage_id'],
        ['kundenId', 'kunden_id'],
        ['wartungId', 'wartung_id'],
      ];

      for (const [queryFeld, dbSpalte] of filter) {
        const wert = req.query[queryFeld];
        if (wert === undefined) continue;

        if (typeof wert !== 'string' || !z.string().uuid().safeParse(wert).success) {
          throw new HttpError(400, `${queryFeld} muss eine UUID sein`);
        }

        werte.push(wert);
        bedingungen.push(`h.${dbSpalte} = $${werte.length}`);
      }

      const limit = Math.min(
        Number.parseInt(String(req.query.limit ?? '100'), 10) || 100,
        500,
      );
      werte.push(limit);

      const { rows } = await db.query<HistorienZeile & { techniker_name: string }>(
        `SELECT h.*, b.name AS techniker_name
           FROM app.wartungshistorie h
           JOIN app.benutzer b ON b.id = h.techniker_id
          WHERE ${bedingungen.length > 0 ? bedingungen.join(' AND ') : 'true'}
          ORDER BY h.ereignet_am DESC
          LIMIT $${werte.length}`,
        werte,
      );

      res.json(rows.map(historieZuApi));
    }),
  );

  // ----------------------------------------------------------
  // FOTOS
  // ----------------------------------------------------------

  const bildEndungen = new Set([
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  ]);
  const mimeNachEndung: Record<string, string> = {
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.webp': 'image/webp',
    '.heic': 'image/heic',
    '.heif': 'image/heif',
  };

  /**
   * Ermittelt den Bild-MIME-Typ. Manche Clients (z. B. `package:http` in
   * Flutter) senden `application/octet-stream` – dann wird der Typ aus der
   * Dateiendung abgeleitet.
   */
  const bildMimeTyp = (originalname: string, mimetype: string): string => {
    if (mimetype.startsWith('image/')) return mimetype;
    return mimeNachEndung[path.extname(originalname).toLowerCase()] ?? mimetype;
  };

  const upload = multer({
    storage: multer.memoryStorage(),
    limits: { fileSize: 10 * 1024 * 1024 },
    fileFilter: (_req, datei, cb) => {
      const endung = path.extname(datei.originalname).toLowerCase();
      // `image/*` akzeptieren; zusätzlich `application/octet-stream`, wenn die
      // Dateiendung ein bekanntes Bildformat ist (Flutter-Clients).
      if (!datei.mimetype.startsWith('image/') && !bildEndungen.has(endung)) {
        cb(new HttpError(400, 'Nur Bilddateien sind erlaubt'));
        return;
      }
      cb(null, true);
    },
  });

  router.post(
    '/api/fotos',
    upload.single('foto'),
    asyncHandler(async (req, res) => {
      if (!req.file) {
        throw new HttpError(400, 'Datei "foto" fehlt');
      }

      const eingabe = validiere(fotoEingabeSchema, req.body);
      const benutzer = aktuellerBenutzer(res);
      const endung = path.extname(req.file.originalname).toLowerCase();
      const dateipfad = await speichereFoto(
        req.file.buffer,
        bildMimeTyp(req.file.originalname, req.file.mimetype),
        endung,
      );

      try {
        const ergebnis = await db.transaction(async (tx) => {
          const komponente = await tx.query<{ anlagen_id: string }>(
            `SELECT anlagen_id
               FROM app.komponenten
              WHERE id = $1 AND geloescht_am IS NULL`,
            [eingabe.komponenteId],
          );

          if (!komponente.rows[0]) {
            throw new HttpError(404, 'Komponente nicht gefunden');
          }

          if (eingabe.historieId) {
            const historie = await tx.query(
              `SELECT 1 FROM app.wartungshistorie
                WHERE id = $1 AND komponente_id = $2`,
              [eingabe.historieId, eingabe.komponenteId],
            );
            if (!historie.rows[0]) {
              throw new HttpError(
                400,
                'Historie-Eintrag gehört nicht zu dieser Komponente',
              );
            }
          }

          const eingefuegt = await tx.query<FotoZeile>(
            `INSERT INTO app.fotos
               (komponente_id, historie_id, anlage_id, dateipfad, mime_typ,
                beschreibung, aufgenommen_am, techniker_id, client_foto_id)
             VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
             ON CONFLICT (client_foto_id) DO NOTHING
             RETURNING *`,
            [
              eingabe.komponenteId,
              eingabe.historieId ?? null,
              komponente.rows[0].anlagen_id,
              dateipfad,
              bildMimeTyp(req.file!.originalname, req.file!.mimetype),
              eingabe.beschreibung ?? '',
              eingabe.aufgenommenAm ?? new Date(),
              benutzer.id,
              eingabe.clientFotoId ?? null,
            ],
          );

          let foto = eingefuegt.rows[0];

          if (!foto && eingabe.clientFotoId) {
            const vorhanden = await tx.query<FotoZeile>(
              'SELECT * FROM app.fotos WHERE client_foto_id = $1',
              [eingabe.clientFotoId],
            );
            foto = vorhanden.rows[0];

            // Neu gespeicherte Datei ist ein Duplikat → wieder entfernen.
            if (foto) await loescheFoto(dateipfad);
          }

          if (!foto) {
            throw new HttpError(500, 'Foto konnte nicht gespeichert werden');
          }

          const apiFoto = fotoZuApi(foto);
          await protokolliere(tx, {
            entity: 'foto',
            entityId: foto.id,
            operation: 'upsert',
            revision: 1,
            payload: apiFoto,
            akteurId: benutzer.id,
          });

          return apiFoto;
        });

        res.status(201).json(ergebnis);
      } catch (fehler) {
        await loescheFoto(dateipfad);
        throw fehler;
      }
    }),
  );

  router.get(
    '/api/fotos',
    asyncHandler(async (req, res) => {
      const bedingungen: string[] = [];
      const werte: unknown[] = [];

      const filter: Array<[string, string]> = [
        ['komponenteId', 'komponente_id'],
        ['anlageId', 'anlage_id'],
        ['historieId', 'historie_id'],
      ];

      for (const [queryFeld, dbSpalte] of filter) {
        const wert = req.query[queryFeld];
        if (wert === undefined) continue;

        if (typeof wert !== 'string' || !z.string().uuid().safeParse(wert).success) {
          throw new HttpError(400, `${queryFeld} muss eine UUID sein`);
        }

        werte.push(wert);
        bedingungen.push(`${dbSpalte} = $${werte.length}`);
      }

      const { rows } = await db.query<FotoZeile>(
        `SELECT * FROM app.fotos
          WHERE ${bedingungen.length > 0 ? bedingungen.join(' AND ') : 'true'}
          ORDER BY aufgenommen_am DESC
          LIMIT 500`,
        werte,
      );

      res.json(rows.map(fotoZuApi));
    }),
  );

  router.get(
    '/api/fotos/:id/datei',
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const { rows } = await db.query<FotoZeile>(
        'SELECT * FROM app.fotos WHERE id = $1',
        [id],
      );
      const foto = rows[0];

      if (!foto) {
        throw new HttpError(404, 'Foto nicht gefunden');
      }

      await sendeFoto(res, foto.dateipfad, foto.mime_typ);
    }),
  );

  // ----------------------------------------------------------
  // ANLAGENFOTO (zentral, in Supabase Storage)
  // ----------------------------------------------------------

  const mimeFuerPfad = (pfad: string): string => {
    const unten = pfad.toLowerCase();
    if (unten.endsWith('.png')) return 'image/png';
    if (unten.endsWith('.webp')) return 'image/webp';
    if (unten.endsWith('.heic') || unten.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  };

  router.post(
    '/api/anlagen/:id/foto',
    upload.single('foto'),
    asyncHandler(async (req, res) => {
      if (!req.file) {
        throw new HttpError(400, 'Datei "foto" fehlt');
      }

      const id = validiere(z.string().uuid(), req.params.id);
      const benutzer = aktuellerBenutzer(res);
      const endung = path.extname(req.file.originalname).toLowerCase();
      const key = await speichereFoto(
        req.file.buffer,
        bildMimeTyp(req.file.originalname, req.file.mimetype),
        endung,
      );

      try {
        const ergebnis = await db.transaction(async (tx) => {
          const vorhanden = await tx.query<{
            foto_pfad: string | null;
            revision: number;
          }>(
            `SELECT foto_pfad, revision FROM app.anlagen
              WHERE id = $1 AND geloescht_am IS NULL`,
            [id],
          );

          if (!vorhanden.rows[0]) {
            throw new HttpError(404, 'Anlage nicht gefunden');
          }

          const altesFoto = vorhanden.rows[0].foto_pfad;

          const aktualisiert = await tx.query<Record<string, unknown>>(
            `UPDATE app.anlagen
                SET foto_pfad = $1, revision = revision + 1,
                    aktualisiert_am = now()
              WHERE id = $2
              RETURNING *`,
            [key, id],
          );
          const zeile = aktualisiert.rows[0]!;
          const api = zuApi(zeile, ressourceFuer('anlage'));

          await protokolliere(tx, {
            entity: 'anlage',
            entityId: id,
            operation: 'upsert',
            revision: zeile.revision as number,
            payload: api,
            akteurId: benutzer.id,
          });

          if (altesFoto && altesFoto !== key) {
            await loescheFoto(altesFoto);
          }

          return api;
        });

        res.status(200).json(ergebnis);
      } catch (fehler) {
        await loescheFoto(key);
        throw fehler;
      }
    }),
  );

  router.delete(
    '/api/anlagen/:id/foto',
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);
      const benutzer = aktuellerBenutzer(res);

      const ergebnis = await db.transaction(async (tx) => {
        const vorhanden = await tx.query<{ foto_pfad: string | null }>(
          `SELECT foto_pfad FROM app.anlagen
            WHERE id = $1 AND geloescht_am IS NULL`,
          [id],
        );

        if (!vorhanden.rows[0]) {
          throw new HttpError(404, 'Anlage nicht gefunden');
        }

        const altesFoto = vorhanden.rows[0].foto_pfad;

        const aktualisiert = await tx.query<Record<string, unknown>>(
          `UPDATE app.anlagen
              SET foto_pfad = NULL, revision = revision + 1,
                  aktualisiert_am = now()
            WHERE id = $1
            RETURNING *`,
          [id],
        );
        const zeile = aktualisiert.rows[0]!;
        const api = zuApi(zeile, ressourceFuer('anlage'));

        await protokolliere(tx, {
          entity: 'anlage',
          entityId: id,
          operation: 'upsert',
          revision: zeile.revision as number,
          payload: api,
          akteurId: benutzer.id,
        });

        if (altesFoto) {
          await loescheFoto(altesFoto);
        }

        return api;
      });

      res.json(ergebnis);
    }),
  );

  router.get(
    '/api/anlagen/:id/foto/datei',
    asyncHandler(async (req, res) => {
      const id = validiere(z.string().uuid(), req.params.id);

      const { rows } = await db.query<{ foto_pfad: string | null }>(
        `SELECT foto_pfad FROM app.anlagen
          WHERE id = $1 AND geloescht_am IS NULL`,
        [id],
      );

      const pfad = rows[0]?.foto_pfad;

      if (!pfad) {
        throw new HttpError(404, 'Kein Anlagenfoto vorhanden');
      }

      await sendeFoto(res, pfad, mimeFuerPfad(pfad));
    }),
  );

  return router;
}
