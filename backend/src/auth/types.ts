export type Rolle = 'admin' | 'techniker';

export interface Benutzer {
  id: string;
  name: string;
  email: string;
  rolle: Rolle;
}

export interface BenutzerMitHash extends Benutzer {
  passwortHash: string;
  aktiv: boolean;
}
