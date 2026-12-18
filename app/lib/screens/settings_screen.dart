import 'package:flutter/material.dart';

import '../config.dart';
import '../services/api_service.dart';
import '../services/push_service.dart';
import '../theme.dart';

/// Settings: server address, connection test, test notification.
class SettingsScreen extends StatefulWidget {
  final ApiService api;
  const SettingsScreen({super.key, required this.api});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlController = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    AppConfig.serverUrl().then((url) {
      if (mounted) _urlController.text = url;
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  Future<void> _saveUrl() async {
    await AppConfig.saveServerUrl(_urlController.text);
    _snack('Server address saved');
  }

  Future<void> _testConnection() async {
    setState(() => _busy = true);
    await AppConfig.saveServerUrl(_urlController.text);
    final ok = await widget.api.ping();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(ok ? 'Connected to server' : 'Cannot reach the server');
  }

  Future<void> _registerPhone() async {
    setState(() => _busy = true);
    final ok = await PushService.registerAgain(widget.api);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(ok
        ? 'This phone is registered for alerts'
        : 'Registration failed. Is the server running?');
  }

  Future<void> _testPush() async {
    setState(() => _busy = true);
    try {
      final sent = await widget.api.sendTestNotification();
      if (!mounted) return;
      _snack(sent > 0
          ? 'Test notification sent to $sent phone(s)'
          : 'No phones got it. Check Firebase setup on the server.');
    } catch (e) {
      if (!mounted) return;
      _snack('Failed: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Server address',
                style: TextStyle(
                  color: AppTheme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Where the seat checker server is running. '
                'Default comes from the .env file.',
                style: TextStyle(color: AppTheme.textSoft, height: 1.35),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                style: const TextStyle(color: AppTheme.textMain),
                decoration: const InputDecoration(
                  hintText: 'http://192.168.1.10:8000',
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _button('Save', Icons.save_rounded, _saveUrl),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _button(
                      'Test connection',
                      Icons.wifi_rounded,
                      _busy ? null : _testConnection,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Notifications',
                    style: TextStyle(
                      color: AppTheme.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Pill(
                    text: PushService.currentToken != null
                        ? 'TOKEN READY'
                        : 'NO TOKEN',
                    color: PushService.currentToken != null
                        ? AppTheme.good
                        : AppTheme.warn,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'This phone registers itself automatically. '
                'Use these buttons if something looks wrong.',
                style: TextStyle(color: AppTheme.textSoft, height: 1.35),
              ),
              const SizedBox(height: 14),
              _button(
                'Register this phone again',
                Icons.phone_android_rounded,
                _busy ? null : _registerPhone,
                fullWidth: true,
              ),
              const SizedBox(height: 12),
              _button(
                'Send test notification',
                Icons.notifications_active_rounded,
                _busy ? null : _testPush,
                fullWidth: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback? onTap, {
    bool fullWidth = false,
  }) {
    final button = FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.accent.withValues(alpha: 0.22),
        foregroundColor: AppTheme.textMain,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppTheme.accent.withValues(alpha: 0.55)),
        ),
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}
