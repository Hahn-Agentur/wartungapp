enum KomponentenStatus {
  inOrdnung('In Ordnung'),
  inBeobachtung('In Beobachtung'),
  nichtInOrdnung('Nicht in Ordnung');

  const KomponentenStatus(this.label);

  final String label;
}
