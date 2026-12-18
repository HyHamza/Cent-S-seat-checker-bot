import 'package:flutter/material.dart';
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

  Future<void> _load() async {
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
      onRefresh: _load,
      color: AppTheme.accent,
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            )
          : (_error != null || _alerts.isEmpty)
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                  children: [
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _error ??
                                'No alerts yet.\nWhen a CENT@HOME seat opens, it will show up here '
                                    'and your phone will ring.',
                            style: const TextStyle(
                              color: AppTheme.textSoft,
                              height: 1.45,
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            TextButton.icon(
                              onPressed: _load,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Retry'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
                  itemCount: _alerts.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _alertCard(_alerts[index]),
                  ),
                ),
    );
  }

  Widget _alertCard(AppNotification alert) {
    return GlassCard(
      borderColor: alert.isSeatAlert
          ? AppTheme.good.withValues(alpha: 0.45)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: alert.isSeatAlert
                    ? [AppTheme.good, AppTheme.accent]
                    : [AppTheme.accent, AppTheme.accent2],
              ),
            ),
            child: Icon(
              alert.isSeatAlert
                  ? Icons.event_seat_rounded
                  : Icons.notifications_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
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
                      color: alert.isSeatAlert ? AppTheme.good : AppTheme.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  alert.body,
                  style: const TextStyle(
                    color: AppTheme.textSoft,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _timeText(alert.createdAt),
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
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
