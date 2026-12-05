import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets.dart';
import 'login.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, required this.s});
  final AppState s;

  Future<void> _login(BuildContext context) async {
    final ok = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
    if (ok == true) await s.afterLogin();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Text('حسابي',
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
              const SizedBox(height: 14),
              if (!s.userChecked)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator(color: C.blue)),
                )
              else if (s.user == null)
                _loggedOut(context)
              else
                ..._loggedIn(context),
            ],
          );
        },
      ),
    );
  }

  Widget _loggedOut(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.lock_outline, size: 46, color: C.blue),
          const SizedBox(height: 12),
          const Text('اربط حسابك على ستيم',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
            'يتم تسجيل الدخول داخل صفحة ستيم الرسمية نفسها، فلا يرى التطبيق كلمة مرورك ولا يحفظها. '
            'بعد الدخول تستطيع المطالبة بكل الألعاب المجانية بضغطة واحدة.',
            textAlign: TextAlign.center,
            style: TextStyle(color: C.dim, height: 1.7, fontSize: 13),
          ),
          const SizedBox(height: 18),
          GradButton(
            icon: Icons.login,
            label: 'تسجيل الدخول عبر ستيم',
            onTap: () => _login(context),
          ),
        ],
      ),
    );
  }

  List<Widget> _loggedIn(BuildContext context) {
    final u = s.user!;
    final missing = s.missing;
    final showLog = s.claiming || s.log.isNotEmpty;
    return [
      Panel(
        child: Row(children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: C.line,
            backgroundImage:
                u.avatar != null ? CachedNetworkImageProvider(u.avatar!) : null,
            child: u.avatar == null
                ? const Icon(Icons.person, color: C.text, size: 30)
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${s.owned.length} لعبة في مكتبتك',
                    style: const TextStyle(color: C.dim, fontSize: 12)),
              ],
            ),
          ),
          const Pill('متصل', color: C.green),
        ]),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: _stat('${s.history.length}', 'أُضيفت عبر التطبيق')),
        const SizedBox(width: 10),
        Expanded(child: _stat(money(s.savedCents), 'قيمتها الأصلية')),
      ]),
      const SizedBox(height: 10),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('المطالبة بالألعاب المجانية',
                style: TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              missing.isEmpty
                  ? 'كل الألعاب المجانية الحالية في مكتبتك ✓'
                  : '${missing.length} لعبة متاحة للإضافة إلى حسابك الآن',
              style: const TextStyle(color: C.dim, fontSize: 12),
            ),
            const SizedBox(height: 12),
            GradButton(
              green: true,
              icon: Icons.download_done,
              busy: s.claiming,
              label: s.claiming
                  ? 'جارٍ المطالبة… ${s.claimDone}/${s.claimTotal}'
                  : (missing.isEmpty
                      ? 'لا شيء جديد للمطالبة'
                      : 'طالِب بكل الألعاب (${missing.length})'),
              onTap: (s.claiming || missing.isEmpty) ? null : s.claimAll,
            ),
            if (showLog) ...[
              const SizedBox(height: 12),
              if (s.claiming)
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: s.claimTotal == 0 ? null : s.claimDone / s.claimTotal,
                    minHeight: 4,
                    backgroundColor: C.line,
                    color: C.green,
                  ),
                ),
              const SizedBox(height: 8),
              for (final l in s.log.reversed.take(8))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    l,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: l.startsWith('✓')
                          ? C.green
                          : l.startsWith('⚠')
                              ? C.amber
                              : C.red,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      if (s.history.isNotEmpty) ...[
        const SizedBox(height: 18),
        const Text('آخر ما أُضيف',
            style: TextStyle(
                color: C.blue, fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final h in s.history.take(15))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(width: 84, height: 40, child: Img(h.image, w: 250)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w600)),
                      Text(ago(h.at),
                          style: const TextStyle(color: C.dim, fontSize: 11)),
                    ],
                  ),
                ),
                Text(money(h.cents),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(color: C.green, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
      ],
      const SizedBox(height: 12),
      Center(
        child: TextButton.icon(
          onPressed: s.claiming ? null : s.logout,
          icon: const Icon(Icons.logout, size: 18, color: C.red),
          label: const Text('تسجيل الخروج', style: TextStyle(color: C.red)),
        ),
      ),
    ];
  }

  Widget _stat(String value, String label) {
    return Panel(
      child: Column(children: [
        Text(value,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.dim, fontSize: 11)),
      ]),
    );
  }
}
