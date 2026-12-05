import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'session.dart';
import 'steam_api.dart';

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  late SharedPreferences _p;

  // settings
  int intervalSec = 300;
  bool autoClaim = false;
  String sort = 'value'; // value | name

  // data
  List<Deal> deals = [];
  final Set<int> _seen = {};
  final Set<int> fresh = {};
  Set<int> owned = {};
  List<ClaimRecord> history = [];
  SteamUser? user;
  bool userChecked = false;

  // status
  bool loadingDeals = false;
  String? dealsError;
  int? lastUpdateMs;
  bool claiming = false;
  int claimDone = 0;
  int claimTotal = 0;
  final List<String> log = [];

  final ValueNotifier<int> secondsLeft = ValueNotifier<int>(0);
  final StreamController<String> toasts = StreamController<String>.broadcast();

  Timer? _tick;
  DateTime _nextAt = DateTime.now();
  bool _foreground = true;
  bool _firstRun = true;

  int get savedCents => history.fold(0, (a, b) => a + b.cents);
  int get totalValue => deals.fold(0, (a, b) => a + b.initialCents);
  List<Deal> get missing => deals.where((d) => !owned.contains(d.id)).toList();

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    intervalSec = _p.getInt('interval') ?? 300;
    autoClaim = _p.getBool('auto') ?? false;
    sort = _p.getString('sort') ?? 'value';
    lastUpdateMs = _p.getInt('last');
    final seen = _p.getStringList('seen');
    _firstRun = seen == null;
    if (seen != null) _seen.addAll(seen.map(int.parse));
    try {
      final d = _p.getString('deals');
      if (d != null) {
        deals = (jsonDecode(d) as List)
            .map((e) => Deal.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      final h = _p.getString('history');
      if (h != null) {
        history = (jsonDecode(h) as List)
            .map((e) => ClaimRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {}
    _applySort();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    notifyListeners();
    refresh();
    refreshUser();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    toasts.close();
    super.dispose();
  }

  void _onTick() {
    if (intervalSec <= 0) {
      if (secondsLeft.value != 0) secondsLeft.value = 0;
      return;
    }
    final left = _nextAt.difference(DateTime.now()).inSeconds;
    secondsLeft.value = left < 0 ? 0 : left;
    if (left <= 0 && _foreground && !loadingDeals) refresh();
  }

  void _schedule() {
    _nextAt = DateTime.now().add(Duration(seconds: intervalSec > 0 ? intervalSec : 0));
    secondsLeft.value = intervalSec > 0 ? intervalSec : 0;
  }

  void _applySort() {
    if (sort == 'name') {
      deals.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } else {
      deals.sort((a, b) => b.initialCents.compareTo(a.initialCents));
    }
  }

  // ---------------------------------------------------------------- deals

  Future<void> refresh() async {
    if (loadingDeals) return;
    loadingDeals = true;
    dealsError = null;
    notifyListeners();
    var newIds = <int>[];
    try {
      final list = await SteamApi.freeDeals();
      deals = list;
      _applySort();
      final ids = list.map((d) => d.id).toList();
      if (!_firstRun) newIds = ids.where((i) => !_seen.contains(i)).toList();
      fresh.addAll(newIds);
      fresh.removeWhere((i) => !ids.contains(i));
      _seen.addAll(ids);
      _firstRun = false;
      lastUpdateMs = DateTime.now().millisecondsSinceEpoch;
      await _saveDeals();
    } catch (_) {
      dealsError = 'تعذّر التحديث — تحقق من الاتصال';
    } finally {
      loadingDeals = false;
      _schedule();
      notifyListeners();
    }

    if (newIds.isNotEmpty) {
      final fresher = deals.where((d) => newIds.contains(d.id)).toList();
      final names = fresher.take(2).map((d) => d.name).join('، ');
      toasts.add('🎮 ظهرت ${newIds.length} لعبة مجانية جديدة: $names');
      if (user != null) {
        await refreshOwned();
        if (autoClaim) await claimList(fresher);
      }
    } else if (user != null) {
      await refreshOwned();
    }
  }

  void clearFresh() {
    if (fresh.isEmpty) return;
    fresh.clear();
    notifyListeners();
  }

  Future<void> _saveDeals() async {
    while (_seen.length > 600) {
      _seen.remove(_seen.first);
    }
    await _p.setString('deals', jsonEncode(deals.map((d) => d.toJson()).toList()));
    await _p.setStringList('seen', _seen.map((e) => '$e').toList());
    if (lastUpdateMs != null) await _p.setInt('last', lastUpdateMs!);
  }

  Future<void> _saveHistory() async {
    await _p.setString('history', jsonEncode(history.map((h) => h.toJson()).toList()));
  }

  // -------------------------------------------------------------- account

  Future<void> refreshUser() async {
    try {
      user = await SteamSession.i.user();
    } catch (_) {}
    userChecked = true;
    notifyListeners();
    if (user != null) await refreshOwned();
  }

  Future<void> refreshOwned() async {
    try {
      owned = await SteamSession.i.owned();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> afterLogin() async {
    await SteamSession.i.reload();
    await refreshUser();
  }

  Future<void> logout() async {
    await SteamSession.i.logout();
    user = null;
    owned = {};
    log.clear();
    notifyListeners();
  }

  // --------------------------------------------------------------- claims

  void _log(String s) {
    log.add(s);
    notifyListeners();
  }

  Future<void> claimAll() async {
    await refreshOwned();
    await claimList(deals);
  }

  Future<void> claimOne(Deal d) async {
    await claimList([d]);
    if (log.isNotEmpty && !log.last.startsWith('✓')) toasts.add(log.last);
  }

  Future<void> claimList(List<Deal> list) async {
    if (claiming || user == null) return;
    claiming = true;
    log.clear();
    claimDone = 0;
    final todo = list.where((d) => !owned.contains(d.id)).take(40).toList();
    claimTotal = todo.length;
    notifyListeners();
    if (todo.isEmpty) _log('كل الألعاب موجودة في مكتبتك ✓');
    var added = 0;
    try {
      for (final d in todo) {
        final sub = await SteamApi.subIdFor(d.id);
        if (sub == null) {
          _log('✗ ${d.name} — لا توجد حزمة مجانية');
          claimDone++;
          continue;
        }
        ClaimResult r;
        try {
          r = await SteamSession.i.claim(d.id, sub);
        } catch (_) {
          r = const ClaimResult(false, 'error');
        }
        if (r.ok) {
          owned.add(d.id);
          if (r.msg == 'added') {
            added++;
            history.insert(
              0,
              ClaimRecord(
                id: d.id,
                name: d.name,
                cents: d.initialCents,
                at: DateTime.now().millisecondsSinceEpoch,
              ),
            );
          }
          _log('✓ ${d.name}');
        } else if (r.msg == 'rate') {
          _log('⚠ ستيم طلب التمهّل، أعد المحاولة بعد ساعة تقريباً');
          break;
        } else if (r.msg == 'no_session') {
          user = null;
          _log('⚠ انتهت الجلسة، سجّل الدخول مرة أخرى');
          break;
        } else {
          _log('✗ ${d.name} — تعذّر التأكيد، جرّب بعد قليل');
        }
        claimDone++;
        notifyListeners();
        await Future.delayed(const Duration(seconds: 2));
      }
    } finally {
      claiming = false;
      if (history.length > 200) history = history.sublist(0, 200);
      await _saveHistory();
      notifyListeners();
    }
    if (added > 0) toasts.add('✓ أُضيفت $added لعبة إلى مكتبتك');
  }

  // ------------------------------------------------------------- settings

  void setInterval(int sec) {
    intervalSec = sec;
    _p.setInt('interval', sec);
    _schedule();
    notifyListeners();
  }

  void setAuto(bool v) {
    autoClaim = v;
    _p.setBool('auto', v);
    notifyListeners();
  }

  void setSort(String v) {
    sort = v;
    _p.setString('sort', v);
    _applySort();
    notifyListeners();
  }

  Future<void> clearCache() async {
    deals = [];
    _seen.clear();
    fresh.clear();
    _firstRun = true;
    lastUpdateMs = null;
    await _p.remove('deals');
    await _p.remove('seen');
    await _p.remove('last');
    notifyListeners();
    refresh();
  }
}
