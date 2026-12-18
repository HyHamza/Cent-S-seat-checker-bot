import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/settings_screen.dart';
import 'services/api_service.dart';
import 'services/push_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');

  final api = ApiService();
  runApp(SeatCheckerApp(api: api));

  // Initialize Firebase & FCM after the first frame so startup is instant
  // and does not block the UI thread.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      PushService.init(api).catchError((Object e) {
        debugPrint('Push setup skipped: $e');
      }),
    );
  });
}

class SeatCheckerApp extends StatelessWidget {
  final ApiService api;
  const SeatCheckerApp({super.key, required this.api});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CEnT-S Seat Checker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: MainShell(api: api),
    );
  }
}

/// Bottom navigation with a lightweight floating glass bar.
class MainShell extends StatefulWidget {
  final ApiService api;
  const MainShell({super.key, required this.api});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _titles = ['Seat Checker', 'Alerts', 'Settings'];
  static const _icons = [
    Icons.event_seat_rounded,
    Icons.notifications_rounded,
    Icons.settings_rounded,
  ];

  late final List<Widget> _pages = [
    HomeScreen(api: widget.api),
    NotificationsScreen(api: widget.api),
    SettingsScreen(api: widget.api),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.background,
      child: Scaffold(
        appBar: AppBar(title: Text(_titles[_index])),
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: SafeArea(
          child: RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xEB131936),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var i = 0; i < _titles.length; i++) _navItem(i),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i) {
    final selected = _index == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _index = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accent.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            Icon(
              _icons[i],
              size: 21,
              color: selected ? AppTheme.accent : AppTheme.textSoft,
            ),
            if (selected) ...[
              const SizedBox(width: 7),
              Text(
                _titles[i],
                style: const TextStyle(
                  color: AppTheme.textMain,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
