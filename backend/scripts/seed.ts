import 'dotenv/config';

import bcrypt from 'bcryptjs';
import pg from 'pg';

const { Pool } = pg;

const pool = new Pool({
  connectionString:
    process.env.DATABASE_URL ??
    'postgres://wartung:wartung@localhost:5432/wartung',
});

const benutzer = [
  {
    name: 'Administrator',
    email: 'admin@wartung.local',
    passwort: 'admin1234',
    rolle: 'admin',
  },
  {
    name: 'Techniker Demo',
    email: 'techniker@wartung.local',
    passwort: 'techniker1234',
    rolle: 'techniker',
  },
] as const;

type Primitiv = Record<string, unknown>;

const rechteck = (
  x = 0.04,
  y = 0.08,
  breite = 0.92,
  hoehe = 0.84,
): Primitiv => ({ typ: 'rechteck', x, y, breite, hoehe });

const linie = (
  x1: number,
  y1: number,
  x2: number,
  y2: number,
): Primitiv => ({ typ: 'linie', x1, y1, x2, y2 });

const kreis = (cx = 0.5, cy = 0.5, r = 0.35): Primitiv => ({
  typ: 'kreis',
  cx,
  cy,
  r,
});

const polylinie = (...punkte: Array<{ x: number; y: number }>): Primitiv => ({
  typ: 'polylinie',
  punkte,
});

interface Vorlage {
  schluessel: string;
  name: string;
  kategorie: string;
  breite: number;
  hoehe: number;
  typ: string;
  primitive: Primitiv[];
}

const vorlagen: Vorlage[] = [
  {
    schluessel: 'rollenbahn',
    name: 'Rollenbahn',
    kategorie: 'Fördertechnik',
    breite: 140,
    hoehe: 35,
    typ: 'Rollenbahn',
    primitive: [
      rechteck(),
      ...Array.from({ length: 6 }, (_, index) =>
        linie(0.12 + index * 0.14, 0.2, 0.12 + index * 0.14, 0.8),
      ),
    ],
  },
  {
    schluessel: 'gurtfoerderer',
    name: 'Gurtförderer',
    kategorie: 'Fördertechnik',
    breite: 140,
    hoehe: 35,
    typ: 'Gurtförderer',
    primitive: [rechteck(), linie(0.05, 0.35, 0.95, 0.35), linie(0.05, 0.65, 0.95, 0.65)],
  },
  {
    schluessel: 'steigfoerderer',
    name: 'Steigförderer',
    kategorie: 'Fördertechnik',
    breite: 120,
    hoehe: 60,
    typ: 'Steigförderer',
    primitive: [
      rechteck(),
      polylinie(
        { x: 0.08, y: 0.8 },
        { x: 0.5, y: 0.15 },
        { x: 0.92, y: 0.8 },
      ),
    ],
  },
  {
    schluessel: 'kettenfoerderer',
    name: 'Kettenförderer',
    kategorie: 'Fördertechnik',
    breite: 140,
    hoehe: 35,
    typ: 'Kettenförderer',
    primitive: [
      rechteck(),
      linie(0.05, 0.35, 0.95, 0.35),
      linie(0.05, 0.65, 0.95, 0.65),
      kreis(0.1, 0.5, 0.08),
      kreis(0.9, 0.5, 0.08),
    ],
  },
  {
    schluessel: 'plattenfoerderer',
    name: 'Plattenförderer',
    kategorie: 'Fördertechnik',
    breite: 140,
    hoehe: 35,
    typ: 'Plattenförderer',
    primitive: [
      rechteck(),
      ...[0.2, 0.4, 0.6, 0.8].map((x) => linie(x, 0.1, x, 0.9)),
    ],
  },
  {
    schluessel: 'drehtisch',
    name: 'Drehtisch',
    kategorie: 'Fördertechnik',
    breite: 60,
    hoehe: 60,
    typ: 'Drehtisch',
    primitive: [
      kreis(0.5, 0.5, 0.42),
      linie(0.5, 0.08, 0.5, 0.92),
      linie(0.08, 0.5, 0.92, 0.5),
    ],
  },
  {
    schluessel: 'hubtisch',
    name: 'Hubtisch',
    kategorie: 'Fördertechnik',
    breite: 70,
    hoehe: 55,
    typ: 'Hubtisch',
    primitive: [
      rechteck(),
      linie(0.15, 0.15, 0.85, 0.85),
      linie(0.85, 0.15, 0.15, 0.85),
    ],
  },
  {
    schluessel: 'uebergabeeinheit',
    name: 'Übergabeeinheit',
    kategorie: 'Fördertechnik',
    breite: 80,
    hoehe: 40,
    typ: 'Übergabeeinheit',
    primitive: [rechteck(0.02, 0.15, 0.62, 0.7), kreis(0.82, 0.5, 0.16)],
  },
  {
    schluessel: 'motor',
    name: 'Motor',
    kategorie: 'Antrieb',
    breite: 50,
    hoehe: 35,
    typ: 'Motor',
    primitive: [
      rechteck(0.02, 0.2, 0.66, 0.6),
      kreis(0.82, 0.5, 0.16),
      linie(0.5, 0.3, 0.5, 0.7),
    ],
  },
  {
    schluessel: 'antriebstrommel',
    name: 'Antriebstrommel',
    kategorie: 'Antrieb',
    breite: 35,
    hoehe: 35,
    typ: 'Antriebstrommel',
    primitive: [kreis(0.5, 0.5, 0.38), linie(0.5, 0.12, 0.5, 0.88)],
  },
  {
    schluessel: 'umlenktrommel',
    name: 'Umlenktrommel',
    kategorie: 'Antrieb',
    breite: 30,
    hoehe: 30,
    typ: 'Umlenktrommel',
    primitive: [kreis(0.5, 0.5, 0.36), linie(0.12, 0.5, 0.88, 0.5)],
  },
  {
    schluessel: 'tragrolle',
    name: 'Tragrolle',
    kategorie: 'Rollen',
    breite: 20,
    hoehe: 20,
    typ: 'Tragrolle',
    primitive: [kreis(0.5, 0.5, 0.44), linie(0.08, 0.5, 0.92, 0.5)],
  },
  {
    schluessel: 'spannrolle',
    name: 'Spannrolle',
    kategorie: 'Rollen',
    breite: 20,
    hoehe: 20,
    typ: 'Spannrolle',
    primitive: [kreis(0.5, 0.5, 0.4), linie(0.5, 0.08, 0.5, 0.92)],
  },
  {
    schluessel: 'antriebskette',
    name: 'Antriebskette',
    kategorie: 'Antrieb',
    breite: 120,
    hoehe: 20,
    typ: 'Antriebskette',
    primitive: [
      polylinie(
        { x: 0.05, y: 0.6 },
        { x: 0.2, y: 0.4 },
        { x: 0.35, y: 0.6 },
        { x: 0.5, y: 0.4 },
        { x: 0.65, y: 0.6 },
        { x: 0.8, y: 0.4 },
        { x: 0.95, y: 0.6 },
      ),
    ],
  },
];

try {
  for (const eintrag of benutzer) {
    const vorhanden = await pool.query(
      'SELECT 1 FROM app.benutzer WHERE lower(email) = lower($1)',
      [eintrag.email],
    );

    if (vorhanden.rowCount) continue;

    const hash = await bcrypt.hash(eintrag.passwort, 10);
    await pool.query(
      `INSERT INTO app.benutzer (name, email, passwort_hash, rolle)
       VALUES ($1, $2, $3, $4)`,
      [eintrag.name, eintrag.email, hash, eintrag.rolle],
    );
    console.log(`Benutzer angelegt: ${eintrag.email}`);
  }

  const kundenAnzahl = await pool.query(
    'SELECT count(*)::int AS anzahl FROM app.kunden',
  );

  if (kundenAnzahl.rows[0].anzahl === 0) {
    const kunde = await pool.query<{ id: string }>(
      `INSERT INTO app.kunden (name, nummer, adresse, ansprechpartner, telefon, email)
       VALUES ('Muster Industrie GmbH', 'K-1001',
               'Industriestraße 12, 76189 Karlsruhe',
               'Max Mustermann', '0721 123456', 'info@muster-industrie.de')
       RETURNING id`,
    );
    const kundenId = kunde.rows[0]!.id;

    const bereich = await pool.query<{ id: string }>(
      `INSERT INTO app.bereiche (kunden_id, name, beschreibung)
       VALUES ($1, 'Produktion', 'Halle 1')
       RETURNING id`,
      [kundenId],
    );
    const bereichId = bereich.rows[0]!.id;

    const anlage = await pool.query<{ id: string }>(
      `INSERT INTO app.anlagen
         (bereiche_id, name, nummer, typ, beschreibung)
       VALUES ($1, 'Hydraulikpresse', 'A-100', 'Presse', '')
       RETURNING id`,
      [bereichId],
    );
    const anlagenId = anlage.rows[0]!.id;

    await pool.query(
      `INSERT INTO app.komponenten
         (anlagen_id, name, nummer, stueckzahl, beschreibung, status)
       VALUES
         ($1, 'Hydraulikpumpe', 'K-01', 2, 'Hauptpumpe', 'inOrdnung'),
         ($1, 'Drucksensor', 'K-02', 1, '', 'inBeobachtung'),
         ($1, 'Not-Aus-Schalter', 'K-03', 1, '', 'nichtInOrdnung')`,
      [anlagenId],
    );

    console.log('Demodaten angelegt (Kunde K-1001 mit Anlage A-100).');
  }

  for (const vorlage of vorlagen) {
    const vorhanden = await pool.query(
      'SELECT 1 FROM app.plan_symbole WHERE schluessel = $1',
      [vorlage.schluessel],
    );

    if (vorhanden.rowCount) continue;

    await pool.query(
      `INSERT INTO app.plan_symbole
         (schluessel, name, kategorie, geometrie,
          standard_breite, standard_hoehe, empfohlener_anlagentyp)
       VALUES ($1, $2, $3, $4::jsonb, $5, $6, $7)`,
      [
        vorlage.schluessel,
        vorlage.name,
        vorlage.kategorie,
        JSON.stringify({ primitive: vorlage.primitive }),
        vorlage.breite,
        vorlage.hoehe,
        vorlage.typ,
      ],
    );
    console.log(`Vorlage angelegt: ${vorlage.name}`);
  }

  const ersterBereich = await pool.query<{ id: string; name: string }>(
    'SELECT id, name FROM app.bereiche ORDER BY name LIMIT 1',
  );

  if (ersterBereich.rows[0]) {
    const bereich = ersterBereich.rows[0];

    let plan = await pool.query<{ id: string }>(
      `SELECT id FROM app.anlagenplaene
        WHERE bereich_id = $1 AND geloescht_am IS NULL`,
      [bereich.id],
    );

    if (!plan.rows[0]) {
      plan = await pool.query<{ id: string }>(
        `INSERT INTO app.anlagenplaene (bereich_id, name)
         VALUES ($1, $2)
         RETURNING id`,
        [bereich.id, `${bereich.name} – Anlagenplan`],
      );
      console.log(`Anlagenplan angelegt: ${bereich.name}`);
    }

    const planId = plan.rows[0]!.id;
    const anlagen = await pool.query<{ id: string; nummer: string }>(
      `SELECT id, nummer FROM app.anlagen
        WHERE bereiche_id = $1 AND geloescht_am IS NULL
        ORDER BY name`,
      [bereich.id],
    );

    for (const [index, anlage] of anlagen.rows.entries()) {
      const vorhanden = await pool.query(
        `SELECT 1 FROM app.plan_elemente
          WHERE plan_id = $1 AND anlagen_id = $2 AND geloescht_am IS NULL`,
        [planId, anlage.id],
      );

      if (vorhanden.rowCount) continue;

      const spalte = index % 4;
      const zeile = Math.floor(index / 4);

      await pool.query(
        `INSERT INTO app.plan_elemente
           (plan_id, anlagen_id, geometrie, x, y, breite, hoehe,
            z_index, bezeichnung)
         VALUES ($1, $2, $3::jsonb, $4, $5, 80, 55, $6, $7)`,
        [
          planId,
          anlage.id,
          JSON.stringify({
            primitive: [
              rechteck(0.04, 0.08, 0.92, 0.84),
              linie(0.12, 0.5, 0.88, 0.5),
            ],
          }),
          30 + spalte * 95,
          30 + zeile * 70,
          index + 1,
          anlage.nummer,
        ],
      );
    }

    console.log(`Demo-Anlagenplan für ${bereich.name} vorbereitet.`);
  }

  console.log('Seed abgeschlossen.');
} finally {
  await pool.end();
}
