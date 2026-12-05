import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'pages/account.dart';
import 'pages/deals.dart';
import 'pages/settings.dart';
import 'session.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: C.header,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  SteamSession.i.init();
  runApp(const App());
}

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final AppState s = AppState();
  final GlobalKey<ScaffoldMessengerState> messenger =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = s.toasts.stream.listen((m) {
      messenger.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(m)));
    });
    s.init();
  }

  @override
  void dispose() {
    _sub?.cancel();
    s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صائد الألعاب',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messenger,
      theme: buildTheme(),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(fit: StackFit.expand, children: [
          child!,
          // Hidden 1x1 browser that keeps the Steam session alive.
          Positioned(
            left: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: WebViewWidget(controller: SteamSession.i.controller),
          ),
        ]),
      ),
      home: Shell(s: s),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.s});
  final AppState s;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Backdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: i,
          children: [
            DealsPage(s: s),
            AccountPage(s: s),
            SettingsPage(s: s),
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: s,
          builder: (context, _) => NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) {
              if (i == 0 && v != 0) s.clearFresh();
              setState(() => i = v);
            },
            destinations: [
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: s.fresh.isNotEmpty,
                  label: Text('${s.fresh.length}'),
                  child: const Icon(Icons.local_fire_department_outlined),
                ),
                selectedIcon: const Icon(Icons.local_fire_department),
                label: 'العروض',
              ),
              const NavigationDestination(
                icon: Icon(Icons.account_circle_outlined),
                selectedIcon: Icon(Icons.account_circle),
                label: 'حسابي',
              ),
              const NavigationDestination(
                icon: Icon(Icons.tune),
                selectedIcon: Icon(Icons.tune),
                label: 'الإعدادات',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
