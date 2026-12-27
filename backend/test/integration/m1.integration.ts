import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';

import bcrypt from 'bcryptjs';
import EmbeddedPostgres from 'embedded-postgres';
import { runner } from 'node-pg-migrate';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';

import { env } from '../../src/config/env.js';
import type { Database } from '../../src/db/pool.js';
import { createDatabase, createPool } from '../../src/db/pool.js';
import { createApp } from '../../src/http/app.js';
import { PostgresRateLimitStore } from '../../src/http/rate-limit-store.js';

const PORT = 55432;
const DATENBANK = 'wartung_it';
const VERBINDUNG = `postgres://wartung:wartung@localhost:${PORT}/${DATENBANK}`;

let pg: EmbeddedPostgres;
let pool: ReturnType<typeof createPool>;
let db: Database;
let app: ReturnType<typeof createApp>;

let adminToken: string;
let technikerToken: string;

let kundenId: string;
let bereichId: string;
let anlagenId: string;
let komponenteId: string;

async function anmelden(email: string, passwort: string): Promise<string> {
  const antwort = await request(app)
    .post('/api/auth/login')
    .send({ email, passwort });

  expect(antwort.status).toBe(200);
  return antwort.body.accessToken as string;
}

beforeAll(async () => {
  const datenVerzeichnis = path.join(
    os.tmpdir(),
    `wartung-it-${crypto.randomUUID()}`,
  );

  pg = new EmbeddedPostgres({
    databaseDir: datenVerzeichnis,
    user: 'wartung',
    password: 'wartung',
    port: PORT,
    persistent: false,
    autoRehydrateSymlinks: true,
  });

  await pg.initialise();
  await pg.start();
  await pg.createDatabase(DATENBANK);

  await runner({
    databaseUrl: VERBINDUNG,
    dir: path.resolve(process.cwd(), 'migrations'),
    direction: 'up',
    migrationsTable: 'pgmigrations',
    count: Number.MAX_SAFE_INTEGER,
    log: () => {},
  });

  pool = createPool(VERBINDUNG, { max: 5 });
  db = createDatabase(pool);
  app = createApp({
    db,
    // Global hoch genug für den ganzen Testlauf; Login eng, damit sich der
    // 429-Fall schnell auslösen lässt.
    rateLimit: {
      globalWindowSeconds: 60,
      globalMax: 100_000,
      authWindowSeconds: 60,
      authMax: 3,
      refreshWindowSeconds: 60,
      refreshMax: 100,
    },
  });

  const passwortHash = await bcrypt.hash('geheim1234', 4);
  const benutzer = await db.query<{ id: string; rolle: string }>(
    `INSERT INTO app.benutzer (name, email, passwort_hash, rolle)
     VALUES ('Admin', 'admin@it.local', $1, 'admin'),
            ('Techniker', 'techniker@it.local', $1, 'techniker')
     RETURNING id, rolle`,
    [passwortHash],
  );

  expect(benutzer.rowCount).toBe(2);

  adminToken = await anmelden('admin@it.local', 'geheim1234');
  technikerToken = await anmelden('techniker@it.local', 'geheim1234');
});

afterAll(async () => {
  await pool?.end();
  await pg?.stop();
  await fs.rm(path.resolve(process.cwd(), 'uploads-test'), {
    recursive: true,
    force: true,
  });
});

describe('Stammdaten und RBAC', () => {
  it('legt Kunde, Bereich, Anlage und Komponente als Admin an', async () => {
    const kunde = await request(app)
      .post('/api/kunden')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'Integration GmbH', nummer: 'IT-1' });

    expect(kunde.status).toBe(201);
    kundenId = kunde.body.id;

    const bereich = await request(app)
      .post('/api/bereiche')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ kundenId, name: 'Halle' });

    expect(bereich.status).toBe(201);
    bereichId = bereich.body.id;

    const anlage = await request(app)
      .post('/api/anlagen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        bereicheId: bereich.body.id,
        name: 'Presse',
        nummer: 'A-IT',
      });

    expect(anlage.status).toBe(201);
    anlagenId = anlage.body.id;

    const komponente = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        anlagenId: anlage.body.id,
        name: 'Pumpe',
        nummer: 'K-IT',
      });

    expect(komponente.status).toBe(201);
    expect(komponente.body.status).toBe('inOrdnung');
    komponenteId = komponente.body.id;
  });

  it('verhindert Stammdatenänderungen durch Techniker', async () => {
    const antwort = await request(app)
      .post('/api/kunden')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ name: 'Verboten', nummer: 'IT-2' });

    expect(antwort.status).toBe(403);
  });

  it('verweigert Anfragen ohne Token', async () => {
    const antwort = await request(app).get('/api/kunden');

    expect(antwort.status).toBe(401);
  });
});

describe('Wartung und Historie', () => {
  it('erlaubt Technikern den Statuswechsel und schreibt Historie', async () => {
    const antwort = await request(app)
      .post(`/api/komponenten/${komponenteId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ neuerStatus: 'nichtInOrdnung', bemerkung: 'Leckage' });

    expect(antwort.status).toBe(201);
    expect(antwort.body.historie).toMatchObject({
      alterStatus: 'inOrdnung',
      neuerStatus: 'nichtInOrdnung',
      bemerkung: 'Leckage',
      komponenteName: 'Pumpe',
    });
  });

  it('liefert die Historie gefiltert und in absteigender Reihenfolge', async () => {
    const antwort = await request(app)
      .get(`/api/wartungshistorie?komponenteId=${komponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(antwort.status).toBe(200);
    expect(antwort.body).toHaveLength(1);
    expect(antwort.body[0].neuerStatus).toBe('nichtInOrdnung');
  });

  it('verhindert das Ändern von Historieneinträgen in der Datenbank', async () => {
    await expect(
      db.query('UPDATE app.wartungshistorie SET bemerkung = $1', ['manipuliert']),
    ).rejects.toMatchObject({ code: '55000' });
  });

  it('speichert und liefert Fotos', async () => {
    const png = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      'base64',
    );

    const hochladen = await request(app)
      .post('/api/fotos')
      .set('authorization', `Bearer ${technikerToken}`)
      .field('komponenteId', komponenteId)
      .field('clientFotoId', 'it-foto-1')
      .field('beschreibung', 'Defekt an der Pumpe')
      .attach('foto', png, 'test.png');

    expect(hochladen.status).toBe(201);
    expect(hochladen.body.mimeTyp).toBe('image/png');
    expect(hochladen.body.beschreibung).toBe('Defekt an der Pumpe');

    const datei = await request(app)
      .get(hochladen.body.dateiUrl)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(datei.status).toBe(200);
    expect(datei.headers['content-type']).toContain('image/png');
  });

  it('speichert, liefert und löscht ein Anlagenfoto', async () => {
    const png = Buffer.from(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      'base64',
    );

    // Flutter-Clients senden `application/octet-stream`; die Endung muss reichen.
    const hochladen = await request(app)
      .post(`/api/anlagen/${anlagenId}/foto`)
      .set('authorization', `Bearer ${technikerToken}`)
      .attach('foto', png, {
        filename: 'anlage.png',
        contentType: 'application/octet-stream',
      });

    expect(hochladen.status).toBe(200);
    expect(typeof hochladen.body.fotoPfad).toBe('string');

    const datei = await request(app)
      .get(`/api/anlagen/${anlagenId}/foto/datei`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(datei.status).toBe(200);
    expect(datei.headers['content-type']).toContain('image/png');

    const loeschen = await request(app)
      .delete(`/api/anlagen/${anlagenId}/foto`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(loeschen.status).toBe(200);

    const danach = await request(app)
      .get(`/api/anlagen/${anlagenId}/foto/datei`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(danach.status).toBe(404);
  });

  it('lehnt Uploads ohne Bildendung ab', async () => {
    const hochladen = await request(app)
      .post(`/api/anlagen/${anlagenId}/foto`)
      .set('authorization', `Bearer ${technikerToken}`)
      .attach('foto', Buffer.from('kein bild'), {
        filename: 'notiz.txt',
        contentType: 'application/octet-stream',
      });

    expect(hochladen.status).toBe(400);
  });
});

describe('Synchronisierung', () => {
  it('liefert einen vollständigen Snapshot', async () => {
    const antwort = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(200);
    expect(antwort.body.kunden).toHaveLength(1);
    expect(antwort.body.komponenten).toHaveLength(1);
    expect(antwort.body.wartungshistorie).toHaveLength(1);
    expect(antwort.body.fotos).toHaveLength(1);
    expect(antwort.body.fotos[0].beschreibung).toBe('Defekt an der Pumpe');
    expect(antwort.body.cursor).toBeGreaterThan(0);
  });

  it('verarbeitet Statusoperationen idempotent', async () => {
    const operation = {
      deviceId: 'it-geraet',
      operationen: [
        {
          clientOpId: 'it-op-1',
          entity: 'status',
          entityId: komponenteId,
          operation: 'update',
          payload: { neuerStatus: 'inOrdnung', bemerkung: 'behoben' },
        },
      ],
    };

    const erst = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${technikerToken}`)
      .send(operation);

    expect(erst.status).toBe(200);
    expect(erst.body.ergebnisse[0]).toMatchObject({
      clientOpId: 'it-op-1',
      status: 'applied',
    });

    const zweit = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${technikerToken}`)
      .send(operation);

    expect(zweit.status).toBe(200);
    expect(zweit.body.ergebnisse[0]).toMatchObject({
      clientOpId: 'it-op-1',
      status: 'applied',
    });

    const historie = await request(app)
      .get(`/api/wartungshistorie?komponenteId=${komponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(historie.body).toHaveLength(2);
  });

  it('weist Techniker bei Stammdatenoperationen ab', async () => {
    const antwort = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({
        deviceId: 'it-geraet',
        operationen: [
          {
            clientOpId: 'it-op-2',
            entity: 'kunde',
            operation: 'create',
            payload: { name: 'Sync GmbH', nummer: 'IT-3' },
          },
        ],
      });

    expect(antwort.status).toBe(200);
    expect(antwort.body.ergebnisse[0]).toMatchObject({
      clientOpId: 'it-op-2',
      status: 'rejected',
    });
  });

  it('meldet Revisionskonflikte', async () => {
    const antwort = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        deviceId: 'it-geraet',
        operationen: [
          {
            clientOpId: 'it-op-3',
            entity: 'kunde',
            entityId: kundenId,
            operation: 'update',
            baseRevision: 99,
            payload: { name: 'Konflikt GmbH' },
          },
        ],
      });

    expect(antwort.status).toBe(200);
    expect(antwort.body.ergebnisse[0]).toMatchObject({
      clientOpId: 'it-op-3',
      status: 'conflict',
      serverRevision: 1,
    });
  });

  it('liefert Änderungen seit einem Cursor', async () => {
    const vorher = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);
    const cursor = vorher.body.cursor as number;
    expect(cursor).toBeGreaterThan(0);

    const update = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        deviceId: 'it-geraet',
        operationen: [
          {
            clientOpId: 'it-op-changes-1',
            entity: 'kunde',
            entityId: kundenId,
            operation: 'update',
            baseRevision: 1,
            payload: { name: 'Integration GmbH (geändert)' },
          },
        ],
      });

    expect(update.status).toBe(200);
    expect(update.body.ergebnisse[0].status).toBe('applied');

    const antwort = await request(app)
      .get(`/api/sync/changes?since=${cursor}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(200);
    expect(antwort.body.hasMore).toBe(false);
    expect(antwort.body.nextCursor).toBeGreaterThan(cursor);

    const aenderung = antwort.body.changes.find(
      (c: { entity: string; entityId: string }) =>
        c.entity === 'kunde' && c.entityId === kundenId,
    );

    expect(aenderung).toBeDefined();
    expect(aenderung.operation).toBe('upsert');
    expect(aenderung.revision).toBe(2);
    expect(aenderung.payload.name).toBe('Integration GmbH (geändert)');
    expect(aenderung.seq).toBeGreaterThan(cursor);
  });

  it('liefert Löschungen als operation delete', async () => {
    const bereich = await request(app)
      .post('/api/bereiche')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ kundenId, name: 'Testbereich Löschen' });

    expect(bereich.status).toBe(201);
    const neueBereichId = bereich.body.id as string;

    const snapshot = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);
    const cursor = snapshot.body.cursor as number;

    const loeschen = await request(app)
      .delete(`/api/bereiche/${neueBereichId}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(loeschen.status).toBe(204);

    const antwort = await request(app)
      .get(`/api/sync/changes?since=${cursor}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(200);

    const aenderung = antwort.body.changes.find(
      (c: { entity: string; entityId: string }) =>
        c.entity === 'bereich' && c.entityId === neueBereichId,
    );

    expect(aenderung).toBeDefined();
    expect(aenderung.operation).toBe('delete');
  });

  it('paginiert Änderungen über limit und hasMore', async () => {
    const antwort = await request(app)
      .get('/api/sync/changes?since=0&limit=1')
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(200);
    expect(antwort.body.changes).toHaveLength(1);
    expect(antwort.body.hasMore).toBe(true);
    expect(antwort.body.nextCursor).toBe(antwort.body.changes[0].seq);
  });
});

describe('Anlagenpläne', () => {
  it('legt einen Plan und ein Element an und filtert nach Bereich/Plan', async () => {
    const plan = await request(app)
      .post('/api/anlagenplaene')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ bereichId, name: 'IT-Anlagenplan' });

    expect(plan.status).toBe(201);
    expect(plan.body.breite).toBe(420);

    const liste = await request(app)
      .get(`/api/anlagenplaene?bereichId=${bereichId}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(liste.status).toBe(200);
    expect(liste.body).toHaveLength(1);

    const element = await request(app)
      .post('/api/plan-elemente')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        planId: plan.body.id,
        anlagenId,
        geometrie: {
          primitive: [
            { typ: 'rechteck', x: 0, y: 0, breite: 1, hoehe: 1 },
          ],
        },
        x: 10,
        y: 10,
        breite: 80,
        hoehe: 50,
      });

    expect(element.status).toBe(201);
    expect(element.body.anlagenId).toBe(anlagenId);

    const elemente = await request(app)
      .get(`/api/plan-elemente?planId=${plan.body.id}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(elemente.status).toBe(200);
    expect(elemente.body).toHaveLength(1);
    expect(elemente.body[0].anlagenId).toBe(anlagenId);
  });

  it('erlaubt Entwürfe ohne Anlage und weist Techniker beim Anlegen ab', async () => {
    const plan = await request(app)
      .get(`/api/anlagenplaene?bereichId=${bereichId}`)
      .set('authorization', `Bearer ${adminToken}`);

    const entwurf = await request(app)
      .post('/api/plan-elemente')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        planId: plan.body[0].id,
        geometrie: { primitive: [] },
        x: 120,
        y: 10,
        breite: 60,
        hoehe: 40,
      });

    expect(entwurf.status).toBe(201);
    expect(entwurf.body.anlagenId).toBeNull();

    const techniker = await request(app)
      .post('/api/anlagenplaene')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ bereichId, name: 'Verboten' });

    expect(techniker.status).toBe(403);
  });

  it('speichert Planelemente über den Sync-Push', async () => {
    const planListe = await request(app)
      .get(`/api/anlagenplaene?bereichId=${bereichId}`)
      .set('authorization', `Bearer ${adminToken}`);

    const planId = planListe.body[0].id;

    const create = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        deviceId: 'it-plan',
        operationen: [
          {
            clientOpId: 'it-plan-create-1',
            entity: 'plan_element',
            operation: 'create',
            payload: {
              planId,
              x: 20,
              y: 20,
              breite: 60,
              hoehe: 40,
              geometrie: { primitive: [] },
            },
          },
        ],
      });

    expect(create.status).toBe(200);
    expect(create.body.ergebnisse[0].status).toBe('applied');

    const elementId = create.body.ergebnisse[0].serverPayload.id;

    const update = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        deviceId: 'it-plan',
        operationen: [
          {
            clientOpId: 'it-plan-update-1',
            entity: 'plan_element',
            entityId: elementId,
            operation: 'update',
            baseRevision: 1,
            payload: { x: 30, y: 30 },
          },
        ],
      });

    expect(update.status).toBe(200);
    expect(update.body.ergebnisse[0].status).toBe('applied');

    const remove = await request(app)
      .post('/api/sync/push')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        deviceId: 'it-plan',
        operationen: [
          {
            clientOpId: 'it-plan-delete-1',
            entity: 'plan_element',
            entityId: elementId,
            operation: 'delete',
            baseRevision: 2,
            payload: {},
          },
        ],
      });

    expect(remove.status).toBe(200);
    expect(remove.body.ergebnisse[0].status).toBe('applied');
  });

  it('liefert Pläne im Sync-Snapshot', async () => {
    const snapshot = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);

    expect(snapshot.status).toBe(200);
    expect(Array.isArray(snapshot.body.anlagenplaene)).toBe(true);
    expect(snapshot.body.anlagenplaene.length).toBeGreaterThan(0);
    expect(Array.isArray(snapshot.body.planElemente)).toBe(true);
    expect(Array.isArray(snapshot.body.planSymbole)).toBe(true);
  });
});

describe('Anlagenvorlagen', () => {
  let symbolId: string;

  it('legt eine Vorlage als Admin an und ändert sie', async () => {
    const create = await request(app)
      .post('/api/plan-symbole')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        schluessel: 'it-vorlage',
        name: 'IT Vorlage',
        kategorie: 'Test',
        geometrie: { primitive: [] },
        standardBreite: 50,
        standardHoehe: 30,
        empfohlenerAnlagentyp: 'IT-Typ',
      });

    expect(create.status).toBe(201);
    expect(create.body.schluessel).toBe('it-vorlage');
    symbolId = create.body.id;

    const patch = await request(app)
      .patch(`/api/plan-symbole/${symbolId}`)
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'IT Vorlage geändert', baseRevision: 1 });

    expect(patch.status).toBe(200);
    expect(patch.body.name).toBe('IT Vorlage geändert');
  });

  it('weist Techniker beim Anlegen von Vorlagen ab', async () => {
    const antwort = await request(app)
      .post('/api/plan-symbole')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ name: 'Verboten' });

    expect(antwort.status).toBe(403);
  });

  it('löscht eine Vorlage als Admin', async () => {
    const antwort = await request(app)
      .delete(`/api/plan-symbole/${symbolId}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(204);
  });
});

describe('Komponentenrechte', () => {
  let eigeneKomponenteId: string;

  it('Techniker legt eine Komponente an', async () => {
    const antwort = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({
        anlagenId,
        name: 'Techniker-Komponente',
        nummer: 'TK-1',
      });

    expect(antwort.status).toBe(201);
    expect(antwort.body.erstelltVon).toBeTruthy();
    eigeneKomponenteId = antwort.body.id;
  });

  it('Techniker bearbeitet Felder, aber nicht den Status per PATCH', async () => {
    const patch = await request(app)
      .patch(`/api/komponenten/${eigeneKomponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({
        name: 'Techniker-Komponente neu',
        status: 'nichtInOrdnung',
        baseRevision: 1,
      });

    expect(patch.status).toBe(200);
    expect(patch.body.name).toBe('Techniker-Komponente neu');
    expect(patch.body.status).toBe('inOrdnung');
  });

  it('Techniker darf fremde Komponente nicht löschen', async () => {
    const antwort = await request(app)
      .delete(`/api/komponenten/${komponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(antwort.status).toBe(403);
  });

  it('Techniker darf eigene Komponente löschen', async () => {
    const antwort = await request(app)
      .delete(`/api/komponenten/${eigeneKomponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(antwort.status).toBe(204);
  });

  it('Techniker ändert Status und erzeugt Historie', async () => {
    const antwort = await request(app)
      .post(`/api/komponenten/${komponenteId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ neuerStatus: 'inBeobachtung', bemerkung: 'IT Test' });

    expect(antwort.status).toBe(201);
    expect(antwort.body.komponente.status).toBe('inBeobachtung');

    const historie = await request(app)
      .get(`/api/wartungshistorie?komponenteId=${komponenteId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(historie.body.length).toBeGreaterThan(0);
  });
});

describe('Kunden löschen (Kaskade)', () => {
  it('löscht den Kunden samt Bereichen, Anlagen und Komponenten', async () => {
    const kunde = await request(app)
      .post('/api/kunden')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'Kaskade GmbH', nummer: 'IT-KASKADE' });
    expect(kunde.status).toBe(201);
    const kaskadeKundenId = kunde.body.id as string;

    const bereich = await request(app)
      .post('/api/bereiche')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ kundenId: kaskadeKundenId, name: 'Kaskadenhalle' });
    expect(bereich.status).toBe(201);
    const kaskadeBereichId = bereich.body.id as string;

    const anlage = await request(app)
      .post('/api/anlagen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        bereicheId: kaskadeBereichId,
        name: 'Kaskadenpresse',
        nummer: 'A-KASKADE',
      });
    expect(anlage.status).toBe(201);
    const kaskadeAnlagenId = anlage.body.id as string;

    const komponente = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        anlagenId: kaskadeAnlagenId,
        name: 'Kaskadenpumpe',
        nummer: 'K-KASKADE',
      });
    expect(komponente.status).toBe(201);
    const kaskadeKomponenteId = komponente.body.id as string;

    const loeschen = await request(app)
      .delete(`/api/kunden/${kaskadeKundenId}`)
      .set('authorization', `Bearer ${adminToken}`);
    expect(loeschen.status).toBe(204);

    const snapshot = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);

    const idsVon = (schluessel: string) =>
      (snapshot.body[schluessel] as Array<{ id: string }>).map(
        (eintrag) => eintrag.id,
      );

    expect(idsVon('kunden')).not.toContain(kaskadeKundenId);
    expect(idsVon('bereiche')).not.toContain(kaskadeBereichId);
    expect(idsVon('anlagen')).not.toContain(kaskadeAnlagenId);
    expect(idsVon('komponenten')).not.toContain(kaskadeKomponenteId);
  });

  it('weist Techniker beim Löschen von Kunden ab', async () => {
    const antwort = await request(app)
      .delete(`/api/kunden/${kundenId}`)
      .set('authorization', `Bearer ${technikerToken}`);

    expect(antwort.status).toBe(403);
  });
});

describe('Wartungsplaner', () => {
  it('erstellt eine Wartung, prüft Komponenten und schließt ab', async () => {
    const technikerZeile = await db.query<{ id: string }>(
      `SELECT id FROM app.benutzer WHERE lower(email) = 'techniker@it.local'`,
    );
    const technikerId = technikerZeile.rows[0]!.id;

    const kunde = await request(app)
      .post('/api/kunden')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'Wartung GmbH', nummer: 'IT-WARTUNG' });
    expect(kunde.status).toBe(201);
    const wartungKundenId = kunde.body.id as string;

    const bereich = await request(app)
      .post('/api/bereiche')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ kundenId: wartungKundenId, name: 'Wartungshalle' });
    const wartungBereichId = bereich.body.id as string;

    const anlage = await request(app)
      .post('/api/anlagen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        bereicheId: wartungBereichId,
        name: 'Wartungspresse',
        nummer: 'A-W',
      });
    const wartungAnlagenId = anlage.body.id as string;

    const komponente = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        anlagenId: wartungAnlagenId,
        name: 'Wartungspumpe',
        nummer: 'K-W',
      });
    const wartungKomponenteId = komponente.body.id as string;

    const erstellt = await request(app)
      .post('/api/wartungen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        kundenId: wartungKundenId,
        bereichId: wartungBereichId,
        technikerId,
        titel: 'Jahreswartung',
        startDatum: '2026-01-01',
        endDatum: '2026-01-31',
      });

    expect(erstellt.status).toBe(201);
    expect(erstellt.body.status).toBe('geplant');
    expect(erstellt.body.startDatum).toBe('2026-01-01');
    const wartungId = erstellt.body.id as string;

    const verboten = await request(app)
      .post('/api/wartungen')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({
        kundenId: wartungKundenId,
        bereichId: wartungBereichId,
        technikerId,
        startDatum: '2026-01-01',
        endDatum: '2026-01-31',
      });
    expect(verboten.status).toBe(403);

    const zuFrueh = await request(app)
      .post(`/api/wartungen/${wartungId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ status: 'abgeschlossen' });
    expect(zuFrueh.status).toBe(400);

    const pruefung = await request(app)
      .post(`/api/komponenten/${wartungKomponenteId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ neuerStatus: 'inOrdnung', bemerkung: 'geprüft', wartungId });
    expect(pruefung.status).toBe(201);
    expect(pruefung.body.historie.wartungId).toBe(wartungId);

    const ohneKontext = await request(app)
      .post(`/api/komponenten/${wartungKomponenteId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ neuerStatus: 'inOrdnung', bemerkung: '' });
    expect(ohneKontext.status).toBe(400);

    const snapshot = await request(app)
      .get('/api/sync/snapshot')
      .set('authorization', `Bearer ${adminToken}`);
    expect(
      (snapshot.body.wartungen as Array<{ id: string }>).some(
        (eintrag) => eintrag.id === wartungId,
      ),
    ).toBe(true);

    const abschluss = await request(app)
      .post(`/api/wartungen/${wartungId}/status`)
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ status: 'abgeschlossen' });
    expect(abschluss.status).toBe(200);
    expect(abschluss.body.status).toBe('abgeschlossen');
  });

  it('weist einen nicht zugewiesenen Techniker ab', async () => {
    const zweiter = await request(app)
      .post('/api/benutzer')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        name: 'Zweiter Techniker',
        email: 'techniker2@it.local',
        passwort: 'geheim1234',
        rolle: 'techniker',
      });
    expect(zweiter.status).toBe(201);

    const login = await request(app)
      .post('/api/auth/login')
      .send({ email: 'techniker2@it.local', passwort: 'geheim1234' });
    expect(login.status).toBe(200);
    const zweiterToken = login.body.accessToken as string;

    const technikerZeile = await db.query<{ id: string }>(
      `SELECT id FROM app.benutzer WHERE lower(email) = 'techniker@it.local'`,
    );
    const technikerId = technikerZeile.rows[0]!.id;

    const kunde = await request(app)
      .post('/api/kunden')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'Wartung2 GmbH', nummer: 'IT-WARTUNG2' });
    const kundenId2 = kunde.body.id as string;

    const bereich = await request(app)
      .post('/api/bereiche')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ kundenId: kundenId2, name: 'Halle2' });
    const bereichId2 = bereich.body.id as string;

    const wartung = await request(app)
      .post('/api/wartungen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        kundenId: kundenId2,
        bereichId: bereichId2,
        technikerId,
        startDatum: '2026-02-01',
        endDatum: '2026-02-28',
      });
    const wartungId = wartung.body.id as string;

    const antwort = await request(app)
      .post(`/api/wartungen/${wartungId}/status`)
      .set('authorization', `Bearer ${zweiterToken}`)
      .send({ status: 'inArbeit' });

    expect(antwort.status).toBe(403);
  });
});

describe('Statistik', () => {
  it('liefert Unternehmens-Kennzahlen', async () => {
    const antwort = await request(app)
      .get('/api/statistik')
      .set('authorization', `Bearer ${adminToken}`);

    expect(antwort.status).toBe(200);

    for (const feld of [
      'kundenGesamt',
      'anlagenGesamt',
      'anlagenMitStoerungen',
      'technikerGesamt',
      'komponentenGesamt',
    ]) {
      expect(typeof antwort.body[feld]).toBe('number');
      expect(antwort.body[feld]).toBeGreaterThanOrEqual(0);
    }

    const anlagen = await db.query<{ n: string }>(
      'SELECT count(*)::text AS n FROM app.anlagen WHERE geloescht_am IS NULL',
    );
    expect(antwort.body.anlagenGesamt).toBe(Number(anlagen.rows[0]!.n));

    const komponenten = await db.query<{ n: string }>(
      'SELECT count(*)::text AS n FROM app.komponenten WHERE geloescht_am IS NULL',
    );
    expect(antwort.body.komponentenGesamt).toBe(
      Number(komponenten.rows[0]!.n),
    );
  });

  it('verweigert Anfragen ohne Token', async () => {
    const antwort = await request(app).get('/api/statistik');

    expect(antwort.status).toBe(401);
  });
});

describe('Anlagentypen', () => {
  it('legt einen Anlagentyp mit Standardkomponenten an und bearbeitet ihn', async () => {
    const erstellt = await request(app)
      .post('/api/anlagentypen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        name: 'Rollenbahn',
        beschreibung: 'Fördertechnik',
        komponenten: [
          { name: 'Motor', stueckzahl: 1, eigenschaften: { Leistung: '5 kW' } },
          { name: 'Antriebskette', stueckzahl: 2 },
          { name: 'Transportrollen', stueckzahl: 12 },
        ],
      });

    expect(erstellt.status).toBe(201);
    expect(erstellt.body.komponenten).toHaveLength(3);
    expect(erstellt.body.komponenten[0].name).toBe('Motor');
    expect(erstellt.body.komponenten[0].nummer).toBe('');
    expect(erstellt.body.komponenten[0].eigenschaften).toEqual({
      Leistung: '5 kW',
    });
    const typId = erstellt.body.id as string;

    const liste = await request(app)
      .get('/api/anlagentypen')
      .set('authorization', `Bearer ${adminToken}`);

    expect(liste.status).toBe(200);
    expect(
      (liste.body as Array<{ id: string }>).some(
        (eintrag) => eintrag.id === typId,
      ),
    ).toBe(true);

    const geaendert = await request(app)
      .patch(`/api/anlagentypen/${typId}`)
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        name: 'Rollenbahn',
        beschreibung: '',
        komponenten: [
          { name: 'Motor', stueckzahl: 1, eigenschaften: { Hersteller: 'Siemens' } },
        ],
      });

    expect(geaendert.status).toBe(200);
    expect(geaendert.body.komponenten).toHaveLength(1);
    expect(geaendert.body.komponenten[0].eigenschaften).toEqual({
      Hersteller: 'Siemens',
    });

    const verboten = await request(app)
      .post('/api/anlagentypen')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ name: 'X', komponenten: [] });

    expect(verboten.status).toBe(403);

    const geloescht = await request(app)
      .delete(`/api/anlagentypen/${typId}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(geloescht.status).toBe(204);
  });

  it('erlaubt eine leere Komponentennummer beim Anlegen', async () => {
    const antwort = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ anlagenId, name: 'Ohne Nummer', nummer: '' });

    expect(antwort.status).toBe(201);
    expect(antwort.body.nummer).toBe('');
  });
});

describe('Komponentenvorlagen', () => {
  it('legt eine Vorlage mit Feldern an und speichert Eigenschaften an einer Komponente', async () => {
    const angelegt = await request(app)
      .post('/api/komponentenvorlagen')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        name: 'Antriebswelle',
        beschreibung: 'Welle mit Passfeder',
        felder: [
          { name: 'Länge', typ: 'zahl', muster: '500' },
          {
            name: 'Werkstoff',
            typ: 'auswahl',
            optionen: ['Stahl', 'Edelstahl'],
            muster: 'Stahl',
          },
        ],
      });

    expect(angelegt.status).toBe(201);
    expect(angelegt.body.felder).toHaveLength(2);
    expect(angelegt.body.felder[1].optionen).toEqual(['Stahl', 'Edelstahl']);

    const liste = await request(app)
      .get('/api/komponentenvorlagen')
      .set('authorization', `Bearer ${adminToken}`);

    expect(liste.status).toBe(200);
    expect(liste.body).toHaveLength(1);

    const verboten = await request(app)
      .post('/api/komponentenvorlagen')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ name: 'X', felder: [] });

    expect(verboten.status).toBe(403);

    const komponente = await request(app)
      .post('/api/komponenten')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        anlagenId,
        name: 'Welle',
        nummer: 'K-9',
        eigenschaften: { Länge: '500', Werkstoff: 'Stahl' },
      });

    expect(komponente.status).toBe(201);
    expect(komponente.body.eigenschaften).toEqual({
      Länge: '500',
      Werkstoff: 'Stahl',
    });
  });
});

describe('Berichte', () => {
  let adminBerichtId: string;
  let technikerBerichtId: string;

  it('legt Berichte durch Admin und Techniker an', async () => {
    const adminBericht = await request(app)
      .post('/api/berichte')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        kundeId: kundenId,
        kundeName: 'Integration GmbH',
        bereichName: 'Halle',
        kundeNummer: 'IT-1',
        daten: { kundeNummer: 'IT-1', anlagen: [] },
      });

    expect(adminBericht.status).toBe(201);
    expect(adminBericht.body.id).toBeDefined();
    expect(adminBericht.body.kundeName).toBe('Integration GmbH');
    expect(adminBericht.body.kundeId).toBe(kundenId);
    expect(adminBericht.body.daten).toEqual({
      kundeNummer: 'IT-1',
      anlagen: [],
    });
    adminBerichtId = adminBericht.body.id;

    const technikerBericht = await request(app)
      .post('/api/berichte')
      .set('authorization', `Bearer ${technikerToken}`)
      .send({ kundeName: 'Techniker GmbH', bereichName: 'Halle 2', daten: {} });

    expect(technikerBericht.status).toBe(201);
    technikerBerichtId = technikerBericht.body.id;
  });

  it('liefert in der Liste nur Metadaten und filtert nach Kunde', async () => {
    const admin = await request(app)
      .get('/api/berichte')
      .set('authorization', `Bearer ${adminToken}`);

    expect(admin.status).toBe(200);
    const adminIds = admin.body.map((eintrag: { id: string }) => eintrag.id);
    expect(adminIds).toContain(adminBerichtId);
    expect(adminIds).toContain(technikerBerichtId);

    // Die Liste enthält den großen `daten`-Block nicht.
    const eintrag = admin.body.find(
      (eintrag: { id: string }) => eintrag.id === adminBerichtId,
    );
    expect(eintrag.daten).toBeUndefined();

    const gefiltert = await request(app)
      .get(`/api/berichte?kundeId=${kundenId}`)
      .set('authorization', `Bearer ${adminToken}`);
    const gefiltertIds = gefiltert.body.map(
      (eintrag: { id: string }) => eintrag.id,
    );
    expect(gefiltertIds).toContain(adminBerichtId);
    expect(gefiltertIds).not.toContain(technikerBerichtId);
  });

  it('liefert den vollständigen Bericht über die Detailroute', async () => {
    const detail = await request(app)
      .get(`/api/berichte/${adminBerichtId}`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(detail.status).toBe(200);
    expect(detail.body.daten).toEqual({ kundeNummer: 'IT-1', anlagen: [] });

    const fremd = await request(app)
      .get(`/api/berichte/${adminBerichtId}`)
      .set('authorization', `Bearer ${technikerToken}`);
    expect(fremd.status).toBe(403);
  });

  it('listet für Techniker nur eigene Berichte', async () => {
    const techniker = await request(app)
      .get('/api/berichte')
      .set('authorization', `Bearer ${technikerToken}`);

    expect(techniker.status).toBe(200);
    const technikerIds = techniker.body.map(
      (eintrag: { id: string }) => eintrag.id,
    );
    expect(technikerIds).toContain(technikerBerichtId);
    expect(technikerIds).not.toContain(adminBerichtId);
  });

  it('erlaubt Löschen nur durch Ersteller oder Admin', async () => {
    const fremd = await request(app)
      .delete(`/api/berichte/${adminBerichtId}`)
      .set('authorization', `Bearer ${technikerToken}`);
    expect(fremd.status).toBe(403);

    const eigen = await request(app)
      .delete(`/api/berichte/${technikerBerichtId}`)
      .set('authorization', `Bearer ${technikerToken}`);
    expect(eigen.status).toBe(204);

    const alsAdmin = await request(app)
      .delete(`/api/berichte/${adminBerichtId}`)
      .set('authorization', `Bearer ${adminToken}`);
    expect(alsAdmin.status).toBe(204);

    const danach = await request(app)
      .get('/api/berichte')
      .set('authorization', `Bearer ${adminToken}`);
    const ids = danach.body.map((eintrag: { id: string }) => eintrag.id);
    expect(ids).not.toContain(adminBerichtId);
    expect(ids).not.toContain(technikerBerichtId);
  });
});

describe('Authentifizierung und Sitzungen', () => {
  const passwort = 'geheim1234';

  async function legeBenutzerAn(email: string): Promise<string> {
    const antwort = await request(app)
      .post('/api/benutzer')
      .set('authorization', `Bearer ${adminToken}`)
      .send({ name: 'Sitzungstest', email, passwort, rolle: 'techniker' });

    expect(antwort.status).toBe(201);
    return antwort.body.id as string;
  }

  async function meldeAn(email: string): Promise<string> {
    const antwort = await request(app)
      .post('/api/auth/login')
      .send({ email, passwort });

    expect(antwort.status).toBe(200);
    return antwort.body.refreshToken as string;
  }

  it('weist eine unbekannte E-Mail ab', async () => {
    const antwort = await request(app)
      .post('/api/auth/login')
      .send({ email: 'gibt-es-nicht@it.local', passwort });

    expect(antwort.status).toBe(401);
  });

  it('löst einen Refresh-Token nur einmal ein', async () => {
    const email = 'refresh@it.local';
    await legeBenutzerAn(email);
    const refreshToken = await meldeAn(email);

    const erste = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken });
    expect(erste.status).toBe(200);
    expect(erste.body.refreshToken).not.toBe(refreshToken);

    const zweite = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken });
    expect(zweite.status).toBe(401);
  });

  it('erlaubt bei parallelem Refresh nur eine Einlösung', async () => {
    const email = 'parallel@it.local';
    await legeBenutzerAn(email);
    const refreshToken = await meldeAn(email);

    const [a, b] = await Promise.all([
      request(app).post('/api/auth/refresh').send({ refreshToken }),
      request(app).post('/api/auth/refresh').send({ refreshToken }),
    ]);

    expect([a.status, b.status].sort()).toEqual([200, 401]);
  });

  it('widerruft Sitzungen bei Passwortwechsel', async () => {
    const email = 'passwortwechsel@it.local';
    const id = await legeBenutzerAn(email);
    const refreshToken = await meldeAn(email);

    const geaendert = await request(app)
      .patch(`/api/benutzer/${id}`)
      .set('authorization', `Bearer ${adminToken}`)
      .send({ passwort: 'neues-passwort-123' });
    expect(geaendert.status).toBe(200);

    const nachher = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken });
    expect(nachher.status).toBe(401);
  });

  it('widerruft Sitzungen bei Deaktivierung', async () => {
    const email = 'deaktiviert@it.local';
    const id = await legeBenutzerAn(email);
    const refreshToken = await meldeAn(email);

    const deaktiviert = await request(app)
      .patch(`/api/benutzer/${id}`)
      .set('authorization', `Bearer ${adminToken}`)
      .send({ aktiv: false });
    expect(deaktiviert.status).toBe(200);

    const nachher = await request(app)
      .post('/api/auth/refresh')
      .send({ refreshToken });
    expect(nachher.status).toBe(401);
  });
});

describe('Rate-Limiting', () => {
  it('sperrt nach zu vielen Fehlversuchen mit 429', async () => {
    const email = 'sperre@it.local';

    // `authMax` ist im Test auf 3 gesetzt.
    for (let versuch = 0; versuch < 3; versuch += 1) {
      const antwort = await request(app)
        .post('/api/auth/login')
        .send({ email, passwort: 'falsch-falsch' });
      expect(antwort.status).toBe(401);
    }

    const gesperrt = await request(app)
      .post('/api/auth/login')
      .send({ email, passwort: 'falsch-falsch' });
    expect(gesperrt.status).toBe(429);
  });

  it('zählt erfolgreiche Anmeldungen nicht gegen das Limit', async () => {
    const email = 'zaehler@it.local';

    const angelegt = await request(app)
      .post('/api/benutzer')
      .set('authorization', `Bearer ${adminToken}`)
      .send({
        name: 'Zähler',
        email,
        passwort: 'geheim1234',
        rolle: 'techniker',
      });
    expect(angelegt.status).toBe(201);

    // Mehr als `authMax` (3) erfolgreiche Logins sind möglich.
    for (let versuch = 0; versuch < 5; versuch += 1) {
      const antwort = await request(app)
        .post('/api/auth/login')
        .send({ email, passwort: 'geheim1234' });
      expect(antwort.status).toBe(200);
    }
  });

  it('begrenzt alle API-Anfragen über den globalen Limiter', async () => {
    const begrenzt = createApp({
      db,
      rateLimit: {
        globalWindowSeconds: 60,
        globalMax: 2,
        authWindowSeconds: 60,
        authMax: 10,
        refreshWindowSeconds: 60,
        refreshMax: 100,
      },
    });

    expect((await request(begrenzt).get('/api/statistik')).status).toBe(401);
    expect((await request(begrenzt).get('/api/statistik')).status).toBe(401);
    expect((await request(begrenzt).get('/api/statistik')).status).toBe(429);
  });

  it('zählt im Postgres-Store atomar und setzt das Fenster zurück', async () => {
    await db.query('DELETE FROM app.rate_limit');

    const store = new PostgresRateLimitStore(db, 'test', 60);

    expect((await store.increment('kunde')).totalHits).toBe(1);
    expect((await store.increment('kunde')).totalHits).toBe(2);

    await store.resetKey('kunde');
    expect((await store.increment('kunde')).totalHits).toBe(1);

    await store.resetAll();
  });

  it('begrenzt über den geteilten Postgres-Store auch über „Instanzen“', async () => {
    await db.query('DELETE FROM app.rate_limit');

    const config = {
      globalWindowSeconds: 60,
      globalMax: 2,
      authWindowSeconds: 60,
      authMax: 10,
      refreshWindowSeconds: 60,
      refreshMax: 100,
      store: 'postgres' as const,
    };
    const appA = createApp({ db, rateLimit: config });
    const appB = createApp({ db, rateLimit: config });

    expect((await request(appA).get('/api/statistik')).status).toBe(401);
    expect((await request(appB).get('/api/statistik')).status).toBe(401);
    // Der dritte Treffer über die andere „Instanz“ wird ebenfalls begrenzt.
    expect((await request(appA).get('/api/statistik')).status).toBe(429);
  });
});

describe('Foto-Upload (Härtung)', () => {
  // Gültige PNG-Signatur (Rest beliebig).
  const pngBytes = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    Buffer.alloc(16),
  ]);

  it('nimmt ein gültiges PNG an und liefert es mit Cache-Header', async () => {
    const antwort = await request(app)
      .post('/api/fotos')
      .set('authorization', `Bearer ${adminToken}`)
      .field('komponenteId', komponenteId)
      .attach('foto', pngBytes, {
        filename: 'bild.png',
        contentType: 'image/png',
      });

    expect(antwort.status).toBe(201);
    expect(antwort.body.mimeTyp).toBe('image/png');

    const datei = await request(app)
      .get(`/api/fotos/${antwort.body.id}/datei`)
      .set('authorization', `Bearer ${adminToken}`);

    expect(datei.status).toBe(200);
    expect(String(datei.headers['content-type'])).toContain('image/png');
    expect(String(datei.headers['cache-control'])).toContain('private');
  });

  it('lehnt eine Datei mit falscher Signatur ab', async () => {
    const antwort = await request(app)
      .post('/api/fotos')
      .set('authorization', `Bearer ${adminToken}`)
      .field('komponenteId', komponenteId)
      .attach('foto', Buffer.from('kein echtes Bild, nur Text'), {
        filename: 'fake.jpg',
        contentType: 'image/jpeg',
      });

    expect(antwort.status).toBe(400);
  });

  it('lehnt zu große Dateien mit 413 ab', async () => {
    const zuGross = Buffer.alloc(11 * 1024 * 1024, 0x00);
    pngBytes.copy(zuGross, 0);

    const antwort = await request(app)
      .post('/api/fotos')
      .set('authorization', `Bearer ${adminToken}`)
      .field('komponenteId', komponenteId)
      .attach('foto', zuGross, {
        filename: 'gross.png',
        contentType: 'image/png',
      });

    expect(antwort.status).toBe(413);
  });

  it('entfernt EXIF/GPS aus dem gespeicherten Foto', async () => {
    const exifInhalt = Buffer.concat([
      Buffer.from('Exif\0\0', 'latin1'),
      Buffer.from('GPS-ORT', 'latin1'),
    ]);
    const app1 = Buffer.concat([
      Buffer.from([0xff, 0xe1, 0x00, exifInhalt.length + 2]),
      exifInhalt,
    ]);
    const exifJpeg = Buffer.concat([
      Buffer.from([0xff, 0xd8]),
      app1,
      Buffer.from([0xff, 0xda, 0x00, 0x02, 0x11, 0x22, 0xff, 0xd9]),
    ]);

    const antwort = await request(app)
      .post('/api/fotos')
      .set('authorization', `Bearer ${adminToken}`)
      .field('komponenteId', komponenteId)
      .attach('foto', exifJpeg, {
        filename: 'foto.jpg',
        contentType: 'image/jpeg',
      });

    expect(antwort.status).toBe(201);

    const { rows } = await db.query<{ dateipfad: string }>(
      'SELECT dateipfad FROM app.fotos WHERE id = $1',
      [antwort.body.id],
    );
    const pfad = rows[0]!.dateipfad;

    // Lokaler Speicher → Datei direkt lesen; Objektspeicher → über die API holen.
    let gespeichert: Buffer;
    if (pfad.startsWith('fotos/')) {
      const basis = env.SUPABASE_URL!.replace(/\/$/, '');
      const bucket = encodeURIComponent(env.SUPABASE_STORAGE_BUCKET);
      const kodiert = pfad.split('/').map(encodeURIComponent).join('/');
      const abruf = await fetch(`${basis}/storage/v1/object/${bucket}/${kodiert}`, {
        headers: { Authorization: `Bearer ${env.SUPABASE_SERVICE_ROLE_KEY!}` },
      });
      gespeichert = Buffer.from(await abruf.arrayBuffer());
    } else {
      gespeichert = await fs.readFile(pfad);
    }

    expect(gespeichert.includes(Buffer.from('GPS-ORT'))).toBe(false);
    expect(gespeichert.includes(Buffer.from('Exif'))).toBe(false);
  });
});

describe('Datenbankrollen', () => {
  it('begrenzt die Laufzeitrolle auf DML ohne DDL', async () => {
    const sql = await fs.readFile(
      path.resolve(process.cwd(), 'scripts/db-rollen.sql'),
      'utf8',
    );
    await db.query(sql);

    // Lesen ist erlaubt.
    const gelesen = await db.transaction(async (tx) => {
      await tx.query('SET LOCAL ROLE wartungs_app');
      const { rows } = await tx.query<{ n: number }>(
        'SELECT count(*)::int AS n FROM app.kunden',
      );
      return rows[0]!.n;
    });
    expect(typeof gelesen).toBe('number');

    // Kein DDL: Tabellen anlegen ist untersagt.
    await expect(
      db.transaction(async (tx) => {
        await tx.query('SET LOCAL ROLE wartungs_app');
        await tx.query('CREATE TABLE app.verboten (id int)');
      }),
    ).rejects.toThrow();

    // Kein DELETE auf Stammdaten (nur Soft-Delete).
    await expect(
      db.transaction(async (tx) => {
        await tx.query('SET LOCAL ROLE wartungs_app');
        await tx.query('DELETE FROM app.kunden WHERE false');
      }),
    ).rejects.toThrow();

    // Rate-Limit-Zähler dürfen gelöscht werden (Aufräumen/Reset).
    await expect(
      db.transaction(async (tx) => {
        await tx.query('SET LOCAL ROLE wartungs_app');
        await tx.query('DELETE FROM app.rate_limit WHERE false');
      }),
    ).resolves.toBeUndefined();

    // Append-only-Tabellen sind nicht änderbar.
    await expect(
      db.transaction(async (tx) => {
        await tx.query('SET LOCAL ROLE wartungs_app');
        await tx.query(
          'UPDATE app.wartungshistorie SET bemerkung = bemerkung',
        );
      }),
    ).rejects.toThrow();
  });
});
