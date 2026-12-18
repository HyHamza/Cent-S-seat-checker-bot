import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/settings_screen.dart';
import 'services/api_service.dart';
import 'services/push_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.bgBase,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  await dotenv.load(fileName: '.env');

  final api = ApiService();
  runApp(SeatCheckerApp(api: api));

  // Initialize Firebase & FCM after the first frame so startup is instant.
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

/// Main shell with persistent tab state and floating obsidian nav bar.
class MainShell extends StatefulWidget {
  final ApiService api;
  const MainShell({super.key, required this.api});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _titles = ['Seat Checker', 'Alerts', 'Settings'];
  static const _subtitles = [
    'CISIA CENT@HOME Live Monitor',
    'Recent Seat & Test Notifications',
    'Server & Push Configuration',
  ];
  static const _icons = [
    Icons.radar_rounded,
    Icons.notifications_active_rounded,
    Icons.tune_rounded,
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
        extendBody: true,
        appBar: AppBar(
          toolbarHeight: 68,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_titles[_index]),
              const SizedBox(height: 2),
              Text(
                _subtitles[_index],
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        body: IndexedStack(index: _index, children: _pages),
        bottomNavigationBar: SafeArea(
          child: RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xF20D1426),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_index == i) return;
          HapticFeedback.selectionClick();
          setState(() => _index = i);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.accent.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppTheme.accent.withValues(alpha: 0.30)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _icons[i],
                size: 20,
                color: selected ? AppTheme.accent : AppTheme.textMuted,
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    i == 0 ? 'Monitor' : _titles[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.textMain,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
