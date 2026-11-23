enum BenutzerRolle {
  admin('Administrator'),
  techniker('Techniker');

  const BenutzerRolle(this.label);

  final String label;

  static BenutzerRolle ausApi(String wert) {
    return switch (wert) {
      'admin' => BenutzerRolle.admin,
      'techniker' => BenutzerRolle.techniker,
      _ => throw FormatException('Unbekannte Rolle: $wert'),
    };
  }
}

class Benutzer {
  const Benutzer({
    required this.id,
    required this.name,
    required this.email,
    required this.rolle,
  });

  final String id;
  final String name;
  final String email;
  final BenutzerRolle rolle;

  bool get istAdmin => rolle == BenutzerRolle.admin;

  factory Benutzer.ausApi(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final email = json['email'];
    final rolle = json['rolle'];

    if (id is! String ||
        name is! String ||
        email is! String ||
        rolle is! String) {
      throw const FormatException('Ungültige Benutzerdaten');
    }

    return Benutzer(
      id: id,
      name: name,
      email: email,
      rolle: BenutzerRolle.ausApi(rolle),
    );
  }
}
