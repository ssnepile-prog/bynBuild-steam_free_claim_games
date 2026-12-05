import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets.dart';

class DealsPage extends StatefulWidget {
  const DealsPage({super.key, required this.s});
  final AppState s;

  @override
  State<DealsPage> createState() => _DealsPageState();
}

class _DealsPageState extends State<DealsPage> {
  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          var list = s.deals;
          if (filter == 'missing') {
            list = list.where((d) => !s.owned.contains(d.id)).toList();
          } else if (filter == 'new') {
            list = list.where((d) => s.fresh.contains(d.id)).toList();
          }
          final filters = <(String, String)>[
            ('all', 'الكل'),
            if (s.user != null) ('missing', 'غير مملوكة'),
            ('new', 'جديدة'),
          ];

          return RefreshIndicator(
            color: C.blue,
            backgroundColor: C.card,
            onRefresh: s.refresh,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _header(s)),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final f in filters)
                          ChoiceChip(
                            label: Text(f.$2),
                            selected: filter == f.$1,
                            showCheckmark: false,
                            selectedColor: C.line,
                            backgroundColor: C.card,
                            side: const BorderSide(color: C.line),
                            onSelected: (_) => setState(() => filter = f.$1),
                          ),
                      ],
                    ),
                  ),
                ),
                if (s.dealsError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Panel(
                        child: Row(children: [
                          const Icon(Icons.wifi_off, color: C.amber, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(s.dealsError!,
                                style: const TextStyle(color: C.amber)),
                          ),
                        ]),
                      ),
                    ),
                  ),
                if (list.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(s),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => i == 0 && filter == 'all'
                          ? HeroDeal(d: list[i], s: s)
                          : DealRow(d: list[i], s: s),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(AppState s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(
              child: Text(
                'العروض المجانية',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
              ),
            ),
            IconButton(
              onPressed: s.loadingDeals ? null : s.refresh,
              icon: s.loadingDeals
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: C.blue),
                    )
                  : const Icon(Icons.refresh, color: C.blue),
            ),
          ]),
          const SizedBox(height: 6),
          Panel(
            child: Column(children: [
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s.deals.length}',
                          style: const TextStyle(
                              fontSize: 34, fontWeight: FontWeight.w800, color: C.green)),
                      const Text('لعبة مجانية الآن',
                          style: TextStyle(color: C.dim, fontSize: 12)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(s.totalValue),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                    const Text('قيمتها الأصلية',
                        style: TextStyle(color: C.dim, fontSize: 12)),
                  ],
                ),
              ]),
              const SizedBox(height: 12),
              ValueListenableBuilder<int>(
                valueListenable: s.secondsLeft,
                builder: (_, left, __) {
                  final p = s.intervalSec <= 0
                      ? 0.0
                      : (1 - left / s.intervalSec).clamp(0.0, 1.0).toDouble();
                  return Column(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.loadingDeals ? null : p,
                        minHeight: 4,
                        backgroundColor: C.line,
                        color: C.blue,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          s.lastUpdateMs == null
                              ? 'لم يتم التحديث بعد'
                              : 'آخر تحديث: ${ago(s.lastUpdateMs!)}',
                          style: const TextStyle(color: C.dim, fontSize: 11),
                        ),
                        Text(
                          s.intervalSec <= 0
                              ? 'تحديث يدوي'
                              : 'التالي بعد ${clock(left)}',
                          style: const TextStyle(color: C.dim, fontSize: 11),
                        ),
                      ],
                    ),
                  ]);
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _empty(AppState s) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(s.loadingDeals ? Icons.hourglass_top : Icons.sports_esports,
              size: 56, color: C.line),
          const SizedBox(height: 12),
          Text(
            s.loadingDeals
                ? 'جارٍ البحث عن الألعاب المجانية…'
                : 'لا توجد ألعاب هنا الآن.\nسنُنبّهك فور ظهور لعبة مجانية جديدة.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: C.dim, height: 1.6),
          ),
        ],
      ),
    );
  }
}

class HeroDeal extends StatelessWidget {
  const HeroDeal({super.key, required this.d, required this.s});
  final Deal d;
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final owned = s.owned.contains(d.id);
    final exp = expiresIn(d.expires);
    return Material(
      color: C.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: C.line.withAlpha(140)),
      ),
      child: InkWell(
        onTap: () => showDealSheet(context, s, d),
        child: AspectRatio(
          aspectRatio: 460 / 215,
          child: Stack(fit: StackFit.expand, children: [
            Img(d.image, w: 800),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xE6000000)],
                  stops: [0.4, 1],
                ),
              ),
            ),
            PositionedDirectional(
              top: 10,
              start: 10,
              child: Row(children: [
                const DiscountTag(big: true),
                if (s.fresh.contains(d.id)) ...[
                  const SizedBox(width: 6),
                  const Pill('جديد'),
                ],
                if (owned) ...[
                  const SizedBox(width: 6),
                  const Pill('في مكتبتك', color: C.green),
                ],
              ]),
            ),
            PositionedDirectional(
              bottom: 12,
              start: 14,
              end: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    Text(d.initialText,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: C.dim,
                            fontSize: 13)),
                    const SizedBox(width: 8),
                    const Text('مجاني',
                        style: TextStyle(
                            color: C.green, fontWeight: FontWeight.w800, fontSize: 15)),
                    if (exp != null) ...[
                      const Spacer(),
                      Text(exp, style: const TextStyle(color: C.text, fontSize: 11)),
                    ],
                  ]),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class DealRow extends StatelessWidget {
  const DealRow({super.key, required this.d, required this.s});
  final Deal d;
  final AppState s;

  @override
  Widget build(BuildContext context) {
    final owned = s.owned.contains(d.id);
    final isNew = s.fresh.contains(d.id);
    final exp = expiresIn(d.expires);
    return Panel(
      padding: const EdgeInsets.all(8),
      onTap: () => showDealSheet(context, s, d),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(width: 128, height: 60, child: Img(d.image)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                d.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
              ),
              const SizedBox(height: 4),
              if (owned)
                const Pill('في مكتبتك', color: C.green)
              else if (isNew)
                const Pill('جديد')
              else if (exp != null)
                Text(exp, style: const TextStyle(color: C.dim, fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const DiscountTag(),
            const SizedBox(height: 4),
            Text(d.initialText,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    decoration: TextDecoration.lineThrough, color: C.dim, fontSize: 11)),
            const Text('مجاني',
                style: TextStyle(color: C.green, fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ]),
    );
  }
}

void showDealSheet(BuildContext context, AppState s, Deal d) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.header,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => ListenableBuilder(
      listenable: s,
      builder: (ctx, __) {
        final owned = s.owned.contains(d.id);
        final exp = expiresIn(d.expires);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 460 / 215,
                    child: Img(d.image, w: 800),
                  ),
                ),
                const SizedBox(height: 12),
                Text(d.name,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(children: [
                  const DiscountTag(),
                  const SizedBox(width: 10),
                  Text(d.initialText,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                          decoration: TextDecoration.lineThrough, color: C.dim)),
                  const SizedBox(width: 10),
                  const Text('مجاني',
                      style: TextStyle(
                          color: C.green, fontWeight: FontWeight.w800, fontSize: 18)),
                ]),
                if (exp != null) ...[
                  const SizedBox(height: 6),
                  Text(exp, style: const TextStyle(color: C.dim, fontSize: 12)),
                ],
                const SizedBox(height: 16),
                if (owned)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text('✓ اللعبة في مكتبتك',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: C.green, fontWeight: FontWeight.w700)),
                  )
                else if (s.user != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GradButton(
                      green: true,
                      icon: Icons.add_circle_outline,
                      label: 'أضِفها إلى مكتبتي',
                      busy: s.claiming,
                      onTap: s.claiming ? null : () => s.claimOne(d),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text('سجّل الدخول من تبويب «حسابي» لإضافتها بضغطة واحدة',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: C.dim, fontSize: 12)),
                  ),
                GradButton(
                  icon: Icons.open_in_new,
                  label: 'فتح في ستيم',
                  onTap: () => launchUrl(Uri.parse(d.storeUrl),
                      mode: LaunchMode.externalApplication),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
