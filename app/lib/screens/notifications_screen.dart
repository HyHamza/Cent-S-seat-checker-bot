import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/app_notification.dart';
import '../services/api_service.dart';
import '../theme.dart';

/// Recent alerts sent by the server (newest first).
class NotificationsScreen extends StatefulWidget {
  final ApiService api;
  const NotificationsScreen({super.key, required this.api});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _alerts = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool manual = false}) async {
    if (manual) HapticFeedback.lightImpact();
    try {
      final alerts = await widget.api.fetchHistory();
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Cannot reach the server.';
        _loading = false;
      });
    }
  }

  String _timeText(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('d MMM yyyy, h:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _load(manual: true),
      color: AppTheme.accent,
      backgroundColor: AppTheme.surfaceElevated,
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            )
          : (_error != null || _alerts.isEmpty)
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 112),
                  children: [
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: (_error != null
                                      ? AppTheme.bad
                                      : AppTheme.accent)
                                  .withValues(alpha: 0.14),
                            ),
                            child: Icon(
                              _error != null
                                  ? Icons.cloud_off_rounded
                                  : Icons.notifications_none_rounded,
                              color: _error != null
                                  ? AppTheme.bad
                                  : AppTheme.accent,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _error ?? 'No alerts yet',
                            style: const TextStyle(
                              color: AppTheme.textMain,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _error != null
                                ? 'Make sure your server URL is reachable.'
                                : 'When a CENT@HOME seat opens, it will appear here '
                                    'and your phone will ring like an incoming call.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textSoft,
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => _load(manual: true),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry'),
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    AppTheme.accent.withValues(alpha: 0.18),
                                foregroundColor: AppTheme.textMain,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 112),
                  itemCount: _alerts.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _alertCard(_alerts[index]),
                  ),
                ),
    );
  }

  Widget _alertCard(AppNotification alert) {
    final badgeColor = alert.isSeatAlert ? AppTheme.good : AppTheme.accent;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor:
          alert.isSeatAlert ? AppTheme.good.withValues(alpha: 0.45) : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: badgeColor.withValues(alpha: 0.16),
              border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
            ),
            child: Icon(
              alert.isSeatAlert
                  ? Icons.event_available_rounded
                  : Icons.notifications_active_rounded,
              color: badgeColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        alert.title,
                        style: const TextStyle(
                          color: AppTheme.textMain,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pill(
                      text: alert.isSeatAlert ? 'SEAT' : 'TEST',
                      color: badgeColor,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  alert.body,
                  style: const TextStyle(
                    color: AppTheme.textSoft,
                    fontSize: 13.5,
                    height: 1.38,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _timeText(alert.createdAt),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
