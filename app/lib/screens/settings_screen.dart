import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../services/api_service.dart';
import '../services/push_service.dart';
import '../theme.dart';

/// Settings: server address, connection test, FCM status, and test alert.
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
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _saveUrl() async {
    HapticFeedback.lightImpact();
    await AppConfig.saveServerUrl(_urlController.text);
    _snack('Server address saved');
  }

  Future<void> _testConnection() async {
    HapticFeedback.lightImpact();
    setState(() => _busy = true);
    await AppConfig.saveServerUrl(_urlController.text);
    final ok = await widget.api.ping();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(ok ? 'Connected to server' : 'Cannot reach the server');
  }

  Future<void> _registerPhone() async {
    HapticFeedback.lightImpact();
    setState(() => _busy = true);
    final ok = await PushService.registerAgain(widget.api);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(ok
        ? 'This phone is registered for alerts'
        : 'Registration failed. Is the server running?');
  }

  Future<void> _testPush() async {
    HapticFeedback.mediumImpact();
    setState(() => _busy = true);
    try {
      final sent = await widget.api.sendTestNotification();
      if (!mounted) return;
      _snack(sent > 0
          ? 'Test alert sent to $sent phone(s)'
          : 'No phones got it. Check Firebase setup on the server.');
    } catch (e) {
      if (!mounted) return;
      _snack('Failed: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final tokenReady = PushService.currentToken != null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 112),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.dns_rounded, size: 18, color: AppTheme.accent),
                  SizedBox(width: 8),
                  Text(
                    'Server Connection',
                    style: TextStyle(
                      color: AppTheme.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Backend address for live seat checks. Defaults to .env SERVER_URL.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                style: const TextStyle(color: AppTheme.textMain, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: 'https://your-server.coolify.app',
                  prefixIcon: Icon(
                    Icons.link_rounded,
                    size: 18,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _button('Save', Icons.save_rounded, _saveUrl),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _button(
                      'Test ping',
                      Icons.wifi_tethering_rounded,
                      _busy ? null : _testConnection,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                    color: AppTheme.accent,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Push & Call Alerts',
                    style: TextStyle(
                      color: AppTheme.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Pill(
                    text: tokenReady ? 'ACTIVE' : 'PENDING',
                    color: tokenReady ? AppTheme.good : AppTheme.warn,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Seat alerts ring continuously like an incoming call until you tap Stop Alert.',
                style: TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 14),
              _button(
                'Register this phone again',
                Icons.phone_android_rounded,
                _busy ? null : _registerPhone,
                fullWidth: true,
              ),
              const SizedBox(height: 10),
              _button(
                'Send test notification',
                Icons.campaign_rounded,
                _busy ? null : _testPush,
                fullWidth: true,
                accentColor: AppTheme.good,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const GlassCard(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 17, color: AppTheme.textMuted),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tip: Disable Battery Optimization for this app so alerts ring instantly even when killed.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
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
    Color accentColor = AppTheme.accent,
  }) {
    final button = FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: accentColor.withValues(alpha: 0.16),
        foregroundColor: AppTheme.textMain,
        disabledBackgroundColor: Colors.white.withValues(alpha: 0.06),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accentColor.withValues(alpha: 0.42)),
        ),
      ),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}
