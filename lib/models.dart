class Deal {
  const Deal({
    required this.id,
    required this.name,
    required this.initialCents,
    required this.initialText,
    this.expires,
  });

  final int id;
  final String name;
  final int initialCents;
  final String initialText;
  final int? expires; // unix seconds

  String get image =>
      'https://cdn.cloudflare.steamstatic.com/steam/apps/$id/header.jpg';
  String get storeUrl => 'https://store.steampowered.com/app/$id/';

  Map<String, dynamic> toJson() => {
        'id': id,
        'n': name,
        'c': initialCents,
        't': initialText,
        'e': expires,
      };

  factory Deal.fromJson(Map<String, dynamic> j) => Deal(
        id: j['id'] as int,
        name: j['n'] as String,
        initialCents: j['c'] as int,
        initialText: j['t'] as String,
        expires: j['e'] as int?,
      );
}

class ClaimRecord {
  const ClaimRecord({
    required this.id,
    required this.name,
    required this.cents,
    required this.at,
  });

  final int id;
  final String name;
  final int cents;
  final int at; // epoch millis

  String get image =>
      'https://cdn.cloudflare.steamstatic.com/steam/apps/$id/header.jpg';

  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'c': cents, 'a': at};

  factory ClaimRecord.fromJson(Map<String, dynamic> j) => ClaimRecord(
        id: j['id'] as int,
        name: j['n'] as String,
        cents: j['c'] as int,
        at: j['a'] as int,
      );
}

class SteamUser {
  const SteamUser(this.name, this.avatar);
  final String name;
  final String? avatar;
}
