String money(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

String ago(int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inSeconds < 10) return 'الآن';
  if (d.inMinutes < 1) return 'قبل ${d.inSeconds} ث';
  if (d.inHours < 1) return 'قبل ${d.inMinutes} د';
  if (d.inDays < 1) return 'قبل ${d.inHours} س';
  return 'قبل ${d.inDays} يوم';
}

String clock(int sec) {
  final m = sec ~/ 60;
  final s = sec % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String? expiresIn(int? unix) {
  if (unix == null) return null;
  final d =
      DateTime.fromMillisecondsSinceEpoch(unix * 1000).difference(DateTime.now());
  if (d.isNegative) return 'انتهى العرض';
  if (d.inDays >= 1) return 'ينتهي بعد ${d.inDays} يوم و ${d.inHours % 24} س';
  if (d.inHours >= 1) return 'ينتهي بعد ${d.inHours} س و ${d.inMinutes % 60} د';
  return 'ينتهي بعد ${d.inMinutes} د';
}
