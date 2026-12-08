import 'dart:ui';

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
  // set up push notifications and register this phone with the server.
  // If Firebase is not configured yet, the app still opens fine.
  try {
    await PushService.init(api);
  } catch (e) {
    debugPrint('Push setup skipped: $e');
  }

  runApp(SeatCheckerApp(api: api));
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

/// Bottom navigation with a floating glass bar.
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

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(api: widget.api),
      NotificationsScreen(api: widget.api),
      SettingsScreen(api: widget.api),
    ];

    return Container(
      decoration: AppTheme.background,
      child: Scaffold(
        appBar: AppBar(title: Text(_titles[_index])),
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (var i = 0; i < _titles.length; i++)
                        _navItem(i),
                    ],
                  ),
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
      onTap: () => setState(() => _index = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accent.withOpacity(0.22)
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
