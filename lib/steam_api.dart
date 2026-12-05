import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class _Cand {
  const _Cand(this.name, this.expires);
  final String name;
  final int? expires;
}

/// Public (no login) Steam store endpoints.
class SteamApi {
  static const _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9',
  };

  static Future<http.Response> _get(String url) =>
      http.get(Uri.parse(url), headers: _headers).timeout(const Duration(seconds: 20));

  static String unescape(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&trade;', '™')
      .replaceAll('&reg;', '®')
      .trim();

  /// Games that are currently 100% off (originally paid). Two sources are
  /// merged, then every candidate is verified against the price API.
  static Future<List<Deal>> freeDeals() async {
    final results = await Future.wait<Map<int, _Cand>?>([_featured(), _search()]);
    final a = results[0];
    final b = results[1];
    if (a == null && b == null) throw Exception('network');

    final cand = <int, _Cand>{};
    for (final m in [a, b]) {
      if (m == null) continue;
      m.forEach((k, v) => cand.putIfAbsent(k, () => v));
    }
    if (cand.isEmpty) return [];
    return _verify(cand);
  }

  static Future<Map<int, _Cand>?> _featured() async {
    try {
      final r = await _get(
          'https://store.steampowered.com/api/featuredcategories?cc=us&l=english');
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final items = (j['specials'] as Map?)?['items'] as List? ?? const [];
      final out = <int, _Cand>{};
      for (final it in items) {
        if (it is! Map) continue;
        if (it['discount_percent'] == 100 && it['id'] is int) {
          out[it['id'] as int] =
              _Cand(unescape('${it['name']}'), it['discount_expiration'] as int?);
        }
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<int, _Cand>?> _search() async {
    try {
      final r = await _get(
          'https://store.steampowered.com/search/results/?query&start=0&count=100&maxprice=free&specials=1&category1=998&infinite=1&cc=us&l=english');
      if (r.statusCode != 200) return null;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final html = (j['results_html'] ?? '') as String;
      final re = RegExp(
          r'data-ds-appid="(\d+)[^"]*"[\s\S]*?<span class="title">([^<]*)</span>');
      final out = <int, _Cand>{};
      for (final m in re.allMatches(html)) {
        final id = int.tryParse(m.group(1)!);
        if (id != null) out[id] = _Cand(unescape(m.group(2)!), null);
      }
      return out;
    } catch (_) {
      return null;
    }
  }

  static Future<List<Deal>> _verify(Map<int, _Cand> cand) async {
    final ids = cand.keys.toList();
    final out = <Deal>[];
    for (var i = 0; i < ids.length; i += 40) {
      final end = i + 40 > ids.length ? ids.length : i + 40;
      final chunk = ids.sublist(i, end);
      final r = await _get(
          'https://store.steampowered.com/api/appdetails?appids=${chunk.join(',')}&filters=price_overview&cc=us');
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      for (final id in chunk) {
        final e = j['$id'];
        if (e is! Map || e['success'] != true) continue;
        final d = e['data'];
        if (d is! Map) continue;
        final p = d['price_overview'];
        if (p is! Map) continue;
        final initial = (p['initial'] as num?)?.toInt() ?? 0;
        if (p['discount_percent'] == 100 && initial > 0) {
          final c = cand[id]!;
          out.add(Deal(
            id: id,
            name: c.name,
            initialCents: initial,
            initialText: '${p['initial_formatted'] ?? ''}'.isEmpty
                ? '\$${(initial / 100).toStringAsFixed(2)}'
                : '${p['initial_formatted']}',
            expires: c.expires,
          ));
        }
      }
    }
    return out;
  }

  /// The package (sub) id that gives the game for free right now.
  static Future<int?> subIdFor(int appId) async {
    try {
      final r = await _get(
          'https://store.steampowered.com/api/appdetails?appids=$appId&cc=us&l=english');
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final d = (j['$appId'] as Map?)?['data'];
      if (d is! Map) return null;
      for (final g in (d['package_groups'] as List? ?? const [])) {
        for (final s in ((g as Map)['subs'] as List? ?? const [])) {
          if ((s as Map)['price_in_cents_with_discount'] == 0) {
            return (s['packageid'] as num).toInt();
          }
        }
      }
      final p = d['packages'] as List?;
      if (p != null && p.isNotEmpty) return (p.first as num).toInt();
    } catch (_) {}
    return null;
  }
}
