import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/seat.dart';
import '../services/api_service.dart';
import '../theme.dart';

enum _SeatFilter { all, available, full }

/// Home: live checker status + filterable CENT@HOME sessions.
class HomeScreen extends StatefulWidget {
  final ApiService api;
  const HomeScreen({super.key, required this.api});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CheckerStatus? _status;
  List<Seat> _seats = [];
  String? _error;
  bool _loading = true;
  bool _refreshing = false;
  _SeatFilter _filter = _SeatFilter.all;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool manual = false}) async {
    if (manual) {
      HapticFeedback.lightImpact();
      setState(() => _refreshing = true);
    }
    try {
      final results = await Future.wait([
        widget.api.fetchStatus(),
        widget.api.fetchSeats(),
      ]);
      final status = results[0] as CheckerStatus;
      final seats = List<Seat>.from(results[1] as List<Seat>)
        ..sort((a, b) {
          if (a.available == b.available) return 0;
          return a.available ? -1 : 1;
        });

      if (!mounted) return;
      setState(() {
        _status = status;
        _seats = seats;
        _error = null;
        _loading = false;
        _refreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Cannot reach the server. Check SERVER_URL in Settings.';
        _loading = false;
        _refreshing = false;
      });
    }
  }

  List<Seat> get _filteredSeats {
    switch (_filter) {
      case _SeatFilter.available:
        return _seats.where((s) => s.available).toList();
      case _SeatFilter.full:
        return _seats.where((s) => !s.available).toList();
      case _SeatFilter.all:
        return _seats;
    }
  }

  String _timeText(String? iso) {
    if (iso == null) return 'Never';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('d MMM, h:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredSeats;
    final showEmpty = !_loading && visible.isEmpty;

    return RefreshIndicator(
      onRefresh: () => _load(manual: true),
      color: AppTheme.accent,
      backgroundColor: AppTheme.surfaceElevated,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 112),
        itemCount: _loading || showEmpty ? 3 : visible.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) return _statusCard();
          if (index == 1) return _sectionHeader();

          if (_loading) {
            return const Padding(
              padding: EdgeInsets.all(42),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.accent),
              ),
            );
          }

          if (showEmpty) {
            return GlassCard(
              child: Row(
                children: [
                  const Icon(
                    Icons.event_busy_rounded,
                    color: AppTheme.textMuted,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _seats.isEmpty
                          ? 'No CENT@HOME sessions on the calendar right now.'
                          : 'No sessions match this filter.',
                      style: const TextStyle(color: AppTheme.textSoft),
                    ),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _seatCard(visible[index - 2]),
          );
        },
      ),
    );
  }

  Widget _statusCard() {
    final status = _status;
    final available = status?.availableCount ?? 0;
    final isOk = _error == null && status?.lastCheckOk == true;
    final dotColor = _error != null
        ? AppTheme.bad
        : (isOk ? AppTheme.good : AppTheme.warn);

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderColor: available > 0
          ? AppTheme.good.withValues(alpha: 0.65)
          : (_error != null ? AppTheme.bad.withValues(alpha: 0.45) : null),
      glowColor: available > 0 ? AppTheme.good : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LiveDot(color: dotColor, pulse: _error == null),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _error != null
                      ? 'Server Offline'
                      : (available > 0
                          ? '$available Seat${available > 1 ? 's' : ''} Open Now!'
                          : 'Monitoring Live'),
                  style: const TextStyle(
                    color: AppTheme.textMain,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (status != null)
                Pill(
                  text: status.pushEnabled ? 'PUSH ON' : 'PUSH OFF',
                  icon: status.pushEnabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_rounded,
                  color: status.pushEnabled ? AppTheme.accent : AppTheme.bad,
                ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _refreshing ? null : () => _load(manual: true),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _refreshing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.accent,
                          ),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          color: AppTheme.textSoft,
                          size: 18,
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Text(
              _error!,
              style: const TextStyle(color: AppTheme.textSoft, height: 1.4),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _statTile(
                    Icons.access_time_rounded,
                    'Last check',
                    _timeText(status?.lastCheckAt),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    Icons.speed_rounded,
                    'Interval',
                    'Every ${status?.checkIntervalSeconds ?? 60}s',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _statTile(
                    Icons.laptop_mac_rounded,
                    'Sessions',
                    '${status?.homeRows ?? 0} @HOME',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    Icons.smartphone_rounded,
                    'Devices',
                    '${status?.registeredPhones ?? 0} active',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgBase.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.accent.withValues(alpha: 0.85)),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.textMain,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

  Widget _sectionHeader() {
    final openCount = _seats.where((s) => s.available).length;
    final fullCount = _seats.length - openCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'CENT@HOME Sessions',
                style: TextStyle(
                  color: AppTheme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (_seats.isNotEmpty)
                Text(
                  '${_seats.length} total',
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                    fontFeatures: AppTheme.tabular,
                  ),
                ),
            ],
          ),
          if (_seats.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                _filterChip(_SeatFilter.all, 'All (${_seats.length})'),
                const SizedBox(width: 8),
                _filterChip(_SeatFilter.available, 'Open ($openCount)'),
                const SizedBox(width: 8),
                _filterChip(_SeatFilter.full, 'Full ($fullCount)'),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterChip(_SeatFilter value, String label) {
    final selected = _filter == value;
    return GestureDetector(
      onTap: () {
        if (_filter == value) return;
        HapticFeedback.selectionClick();
        setState(() => _filter = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accent.withValues(alpha: 0.16)
              : AppTheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? AppTheme.accent.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.accent : AppTheme.textSoft,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFeatures: AppTheme.tabular,
          ),
        ),
      ),
    );
  }

  Widget _seatCard(Seat seat) {
    final accentColor = seat.available ? AppTheme.good : AppTheme.bad;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor:
          seat.available ? AppTheme.good.withValues(alpha: 0.6) : null,
      glowColor: seat.available ? AppTheme.good : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3.5,
            height: 58,
            margin: const EdgeInsets.only(top: 2, right: 12),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        seat.university,
                        style: const TextStyle(
                          color: AppTheme.textMain,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    seat.available
                        ? Pill(
                            text: '${seat.seats} OPEN',
                            color: AppTheme.good,
                          )
                        : const Pill(text: 'FULL', color: AppTheme.bad),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${seat.city}  ·  Test ${seat.date}',
                        style: const TextStyle(
                          color: AppTheme.textSoft,
                          fontSize: 12.5,
                          fontFeatures: AppTheme.tabular,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Book before ${seat.bookingDeadline}',
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontFeatures: AppTheme.tabular,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
