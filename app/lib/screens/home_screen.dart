import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/seat.dart';
import '../services/api_service.dart';
import '../theme.dart';

/// Home: live checker status + current CENT@HOME seats.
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

  Future<void> _load() async {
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
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Cannot reach the server.\nCheck SERVER_URL in .env or Settings.';
        _loading = false;
      });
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
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.accent,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
        itemCount: _loading || _seats.isEmpty ? 3 : _seats.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) return _statusCard();
          if (index == 1) return _sectionHeader();

          if (_loading) {
            return const Padding(
              padding: EdgeInsets.all(36),
              child: Center(
                child: CircularProgressIndicator(color: AppTheme.accent),
              ),
            );
          }

          if (_seats.isEmpty) {
            return const GlassCard(
              child: Text(
                'No CENT@HOME sessions on the calendar right now.',
                style: TextStyle(color: AppTheme.textSoft),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _seatCard(_seats[index - 2]),
          );
        },
      ),
    );
  }

  Widget _sectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 2, 12),
      child: Row(
        children: [
          const Text(
            'CENT@HOME sessions',
            style: TextStyle(
              color: AppTheme.textMain,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          if (_seats.isNotEmpty)
            Text(
              '${_seats.length} total',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
            ),
        ],
      ),
    );
  }

  Widget _statusCard() {
    final status = _status;
    final available = status?.availableCount ?? 0;
    final dotColor = _error != null
        ? AppTheme.bad
        : (status?.lastCheckOk == true ? AppTheme.good : AppTheme.warn);

    return GlassCard(
      padding: const EdgeInsets.all(18),
      borderColor: available > 0
          ? AppTheme.good.withValues(alpha: 0.65)
          : (_error != null ? AppTheme.bad.withValues(alpha: 0.45) : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dotColor,
                  boxShadow: [
                    BoxShadow(
                      color: dotColor.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _error != null
                      ? 'Server not reachable'
                      : (available > 0 ? 'Seat available now!' : 'Watching live'),
                  style: const TextStyle(
                    color: AppTheme.textMain,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (available > 0)
                Pill(text: '$available OPEN', color: AppTheme.good)
              else if (status != null)
                Pill(
                  text: status.pushEnabled ? 'PUSH ON' : 'PUSH OFF',
                  color: status.pushEnabled ? AppTheme.accent : AppTheme.bad,
                ),
              const SizedBox(width: 4),
              IconButton(
                onPressed: _load,
                tooltip: 'Refresh now',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: AppTheme.textSoft,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppTheme.textSoft))
          else ...[
            Row(
              children: [
                Expanded(
                  child: _statTile('Last check', _timeText(status?.lastCheckAt)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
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
                  child: _statTile('Sessions', '${status?.homeRows ?? 0} @HOME'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    'Phones',
                    '${status?.registeredPhones ?? 0} registered',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppTheme.textMain,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _seatCard(Seat seat) {
    return GlassCard(
      borderColor:
          seat.available ? AppTheme.good.withValues(alpha: 0.7) : null,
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
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              seat.available
                  ? Pill(text: '${seat.seats} SEATS', color: AppTheme.good)
                  : const Pill(text: 'FULL', color: AppTheme.bad),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 14, color: AppTheme.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${seat.city}  ·  Test ${seat.date}',
                  style: const TextStyle(color: AppTheme.textSoft, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 14, color: AppTheme.textMuted),
              const SizedBox(width: 4),
              Text(
                'Deadline: ${seat.bookingDeadline}',
                style: const TextStyle(color: AppTheme.textSoft, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
