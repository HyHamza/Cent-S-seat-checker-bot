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
    } catch (e) {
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
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
              children: [
                if (_error != null)
                  GlassCard(
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppTheme.textSoft),
                    ),
                  )
                else if (_alerts.isEmpty)
                  const GlassCard(
                    child: Text(
                      'No alerts yet.\nWhen a CENT@HOME seat opens, it will show up here '
                      'and you will get a push notification.',
                      style: TextStyle(color: AppTheme.textSoft, height: 1.4),
                    ),
                  )
                else
                  ..._alerts.map((alert) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _alertCard(alert),
                      )),
              ],
            ),
    );
  }

  Widget _alertCard(AppNotification alert) {
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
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
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    color: AppTheme.textMain,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  alert.body,
                  style: const TextStyle(
                    color: AppTheme.textSoft,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _timeText(alert.createdAt),
                  style: TextStyle(
                    color: AppTheme.textSoft.withOpacity(0.75),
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
