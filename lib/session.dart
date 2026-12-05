import 'dart:async';
import 'dart:convert';

import 'package:webview_flutter/webview_flutter.dart';

import 'models.dart';
import 'steam_api.dart';

class ClaimResult {
  const ClaimResult(this.ok, this.msg);
  final bool ok;
  final String msg;
}

/// A single hidden WebView that stays on store.steampowered.com. All logged-in
/// requests run inside it, so the app never sees or stores the password or the
/// login cookies: Steam's own page keeps them.
class SteamSession {
  SteamSession._();
  static final SteamSession i = SteamSession._();

  static const _store = 'https://store.steampowered.com';

  late final WebViewController controller;
  bool _inited = false;
  int _seq = 0;
  final Map<int, Completer<dynamic>> _pending = {};
  Completer<void>? _loaded;
  Future<void>? _ensuring;

  void init() {
    if (_inited) return;
    _inited = true;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('App', onMessageReceived: _onMsg)
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (url) {
        final c = _loaded;
        if (c != null && !c.isCompleted && url.startsWith(_store)) c.complete();
      }));
  }

  void _onMsg(JavaScriptMessage m) {
    try {
      final j = jsonDecode(m.message) as Map<String, dynamic>;
      final c = _pending[j['id']];
      if (c == null || c.isCompleted) return;
      if (j['ok'] == true) {
        c.complete(j['r']);
      } else {
        c.completeError('${j['e']}');
      }
    } catch (_) {}
  }

  Future<void> _ensureStore() => _ensuring ??= _doEnsure().whenComplete(() {
        _ensuring = null;
      });

  Future<void> _doEnsure() async {
    final url = await controller.currentUrl();
    if (url != null && url.startsWith(_store)) return;
    _loaded = Completer<void>();
    await controller.loadRequest(Uri.parse('$_store/'));
    await _loaded!.future.timeout(const Duration(seconds: 25));
  }

  Future<void> reload() async {
    _loaded = Completer<void>();
    await controller.loadRequest(Uri.parse('$_store/'));
    try {
      await _loaded!.future.timeout(const Duration(seconds: 25));
    } catch (_) {}
  }

  Future<void> logout() async {
    await WebViewCookieManager().clearCookies();
    await reload();
  }

  Future<dynamic> _run(String body, {int timeoutSec = 30}) async {
    await _ensureStore();
    final id = ++_seq;
    final c = Completer<dynamic>();
    _pending[id] = c;
    final js = '(async()=>{try{const r=await (async()=>{$body})();'
        'App.postMessage(JSON.stringify({id:$id,ok:true,r:r}));}'
        'catch(e){App.postMessage(JSON.stringify({id:$id,ok:false,e:String(e)}));}})();';
    try {
      await controller.runJavaScript(js);
      return await c.future.timeout(Duration(seconds: timeoutSec));
    } finally {
      _pending.remove(id);
    }
  }

  static const _userJs = r'''
    const t = await (await fetch('/', {credentials: 'include'})).text();
    const m = t.match(/id="account_pulldown"[^>]*>\s*([^<]+?)\s*</);
    if (!m) return null;
    const a = t.match(/class="user_avatar[^"]*"[^>]*>\s*<img src="([^"]+)"/);
    return {name: m[1], avatar: a ? a[1] : null};
  ''';

  Future<SteamUser?> user() async {
    final r = await _run(_userJs);
    if (r is! Map) return null;
    return SteamUser(SteamApi.unescape('${r['name']}'), r['avatar'] as String?);
  }

  Future<Set<int>> owned() async {
    final r = await _run(r'''
      const j = await (await fetch('/dynamicstore/userdata/?_=' + Date.now(), {credentials: 'include'})).json();
      return j.rgOwnedApps || [];
    ''');
    if (r is! List) return {};
    return r.map((e) => (e as num).toInt()).toSet();
  }

  static const _claimJs = r'''
    const cm = document.cookie.match(/(?:^|; )sessionid=([^;]+)/);
    const sid = cm ? cm[1] : ((typeof g_sessionID !== 'undefined') ? g_sessionID : null);
    if (!sid) return {ok: false, msg: 'no_session'};
    const own = async () => {
      try {
        const j = await (await fetch('/dynamicstore/userdata/?_=' + Date.now(), {credentials: 'include'})).json();
        return (j.rgOwnedApps || []).includes(__APP__);
      } catch (e) { return false; }
    };
    if (await own()) return {ok: true, msg: 'owned'};
    const sleep = ms => new Promise(r => setTimeout(r, ms));
    let last = '';
    for (const u of ['/freelicense/addfreelicense/__SUB__', '/checkout/addfreelicense/__SUB__']) {
      const res = await fetch(u, {
        method: 'POST',
        credentials: 'include',
        headers: {'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'},
        body: 'action=add_to_cart&sessionid=' + encodeURIComponent(sid)
      });
      if (res.status === 429) return {ok: false, msg: 'rate'};
      last = String(res.status);
      await sleep(1500);
      if (await own()) return {ok: true, msg: 'added'};
    }
    return {ok: false, msg: 'failed:' + last};
  ''';

  Future<ClaimResult> claim(int appId, int subId) async {
    final js = _claimJs
        .replaceAll('__APP__', '$appId')
        .replaceAll('__SUB__', '$subId');
    final r = await _run(js, timeoutSec: 45);
    if (r is Map) return ClaimResult(r['ok'] == true, '${r['msg']}');
    return const ClaimResult(false, 'error');
  }
}
