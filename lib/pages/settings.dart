import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.s});
  final AppState s;

  static const _intervals = <(int, String)>[
    (30, '30 ثانية'),
    (60, 'دقيقة'),
    (300, '5 دقائق'),
    (900, '15 دقيقة'),
    (1800, '30 دقيقة'),
    (3600, 'ساعة'),
    (0, 'يدوي'),
  ];

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Text(t,
            style: const TextStyle(
                color: C.blue, fontSize: 13, fontWeight: FontWeight.w700)),
      );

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
              const Text('الإعدادات',
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
              _title('التحديث التلقائي'),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final o in _intervals)
                          ChoiceChip(
                            label: Text(o.$2),
                            selected: s.intervalSec == o.$1,
                            showCheckmark: false,
                            selectedColor: C.line,
                            backgroundColor: C.card,
                            side: const BorderSide(color: C.line),
                            onSelected: (_) => s.setInterval(o.$1),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'التحديث يعمل أثناء فتح التطبيق. الفترات القصيرة جداً تستهلك البطارية '
                      'وقد يحظر ستيم الطلبات المتكررة، لذلك الأفضل 5 دقائق أو أكثر.',
                      style: TextStyle(color: C.dim, fontSize: 12, height: 1.6),
                    ),
                  ],
                ),
              ),
              _title('المطالبة'),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.autoClaim,
                  onChanged: s.user == null ? null : s.setAuto,
                  title: const Text('مطالبة تلقائية بالألعاب الجديدة',
                      style: TextStyle(color: Colors.white, fontSize: 14)),
                  subtitle: Text(
                    s.user == null
                        ? 'سجّل الدخول أولاً من تبويب «حسابي»'
                        : 'تُضاف اللعبة إلى مكتبتك فور ظهورها (والتطبيق مفتوح)',
                    style: const TextStyle(color: C.dim, fontSize: 12),
                  ),
                ),
              ),
              _title('العرض'),
              Panel(
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'value', label: Text('الأعلى قيمة')),
                      ButtonSegment(value: 'name', label: Text('الاسم')),
                    ],
                    selected: {s.sort},
                    onSelectionChanged: (v) => s.setSort(v.first),
                    style: SegmentedButton.styleFrom(
                      backgroundColor: C.card,
                      selectedBackgroundColor: C.line,
                      foregroundColor: C.text,
                      selectedForegroundColor: Colors.white,
                    ),
                  ),
                ),
              ),
              _title('البيانات'),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: s.clearCache,
                      icon: const Icon(Icons.cleaning_services_outlined, size: 18),
                      label: const Text('مسح الذاكرة المؤقتة وإعادة التحميل'),
                    ),
                    if (s.user != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: s.claiming ? null : s.logout,
                        style: OutlinedButton.styleFrom(foregroundColor: C.red),
                        icon: const Icon(Icons.logout, size: 18),
                        label: const Text('تسجيل الخروج من ستيم'),
                      ),
                    ],
                  ],
                ),
              ),
              _title('حول'),
              const Panel(
                child: Text(
                  'صائد الألعاب 1.0\n'
                  'تطبيق مستقل غير تابع لشركة Valve. «Steam» علامة تجارية لأصحابها.\n'
                  'كلمة مرورك لا تمر عبر التطبيق ولا تُخزَّن فيه.',
                  style: TextStyle(color: C.dim, fontSize: 12, height: 1.8),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
