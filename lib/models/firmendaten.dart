class Firmendaten {
  const Firmendaten({
    this.name = '',
    this.adresse = '',
    this.telefon = '',
    this.email = '',
    this.webseite = '',
    this.logoPfad,
  });

  final String name;
  final String adresse;
  final String telefon;
  final String email;
  final String webseite;

  /// Lokaler Pfad zum Firmenlogo (optional).
  final String? logoPfad;

  bool get istLeer =>
      name.isEmpty &&
      adresse.isEmpty &&
      telefon.isEmpty &&
      email.isEmpty &&
      webseite.isEmpty &&
      logoPfad == null;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'adresse': adresse,
      'telefon': telefon,
      'email': email,
      'webseite': webseite,
      'logoPfad': logoPfad,
    };
  }

  factory Firmendaten.ausJson(Map<String, dynamic> json) {
    return Firmendaten(
      name: _text(json['name']),
      adresse: _text(json['adresse']),
      telefon: _text(json['telefon']),
      email: _text(json['email']),
      webseite: _text(json['webseite']),
      logoPfad: _textOderNull(json['logoPfad']),
    );
  }

  Firmendaten copyWith({
    String? name,
    String? adresse,
    String? telefon,
    String? email,
    String? webseite,
    String? logoPfad,
  }) {
    return Firmendaten(
      name: name ?? this.name,
      adresse: adresse ?? this.adresse,
      telefon: telefon ?? this.telefon,
      email: email ?? this.email,
      webseite: webseite ?? this.webseite,
      logoPfad: logoPfad ?? this.logoPfad,
    );
  }

  Firmendaten ohneLogo() {
    return Firmendaten(
      name: name,
      adresse: adresse,
      telefon: telefon,
      email: email,
      webseite: webseite,
    );
  }
}

String _text(Object? wert) => wert is String ? wert : '';

String? _textOderNull(Object? wert) {
  if (wert is String && wert.isNotEmpty) return wert;
  return null;
}
