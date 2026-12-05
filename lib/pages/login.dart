import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme.dart';

/// Steam's own login page, shown as-is. The app never reads the form.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final WebViewController c;
  bool _done = false;
  bool _loading = true;

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(true);
  }

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() => _loading = true);
        },
        onPageFinished: (url) {
          if (mounted) setState(() => _loading = false);
          final u = Uri.tryParse(url);
          if (u != null &&
              u.host == 'store.steampowered.com' &&
              !u.path.startsWith('/login')) {
            _finish();
          }
        },
      ))
      ..loadRequest(Uri.parse('https://store.steampowered.com/login/'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: const Row(children: [
          Icon(Icons.lock, size: 16, color: C.green),
          SizedBox(width: 6),
          Text('store.steampowered.com',
              textDirection: TextDirection.ltr, style: TextStyle(fontSize: 14)),
        ]),
        actions: [
          TextButton(onPressed: _finish, child: const Text('تم')),
        ],
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2, color: C.blue),
              )
            : null,
      ),
      body: WebViewWidget(controller: c),
    );
  }
}
