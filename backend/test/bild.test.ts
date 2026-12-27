import { describe, expect, it } from 'vitest';

import { erkenneBildTyp } from '../src/lib/bild.js';

function mitSignatur(signatur: number[]): Buffer {
  return Buffer.from([...signatur, ...new Array(12).fill(0)]);
}

describe('erkenneBildTyp', () => {
  it('erkennt JPEG', () => {
    const typ = erkenneBildTyp(mitSignatur([0xff, 0xd8, 0xff, 0xe0]));

    expect(typ).toEqual({ mimeTyp: 'image/jpeg', endung: '.jpg' });
  });

  it('erkennt PNG', () => {
    const typ = erkenneBildTyp(
      mitSignatur([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    );

    expect(typ).toEqual({ mimeTyp: 'image/png', endung: '.png' });
  });

  it('erkennt WebP', () => {
    const buffer = Buffer.concat([
      Buffer.from('RIFF', 'ascii'),
      Buffer.from([0x00, 0x00, 0x00, 0x00]),
      Buffer.from('WEBP', 'ascii'),
      Buffer.alloc(8),
    ]);

    expect(erkenneBildTyp(buffer)).toEqual({
      mimeTyp: 'image/webp',
      endung: '.webp',
    });
  });

  it('erkennt HEIC', () => {
    const buffer = Buffer.concat([
      Buffer.alloc(4),
      Buffer.from('ftypheic', 'ascii'),
      Buffer.alloc(8),
    ]);

    expect(erkenneBildTyp(buffer)).toEqual({
      mimeTyp: 'image/heic',
      endung: '.heic',
    });
  });

  it('lehnt andere Inhalte ab', () => {
    expect(erkenneBildTyp(Buffer.from('kein Bild, nur Text'))).toBeNull();
    expect(erkenneBildTyp(Buffer.alloc(4))).toBeNull();
  });
});
