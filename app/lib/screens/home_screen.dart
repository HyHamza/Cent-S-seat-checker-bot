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
    // keep the screen fresh without the user doing anything
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final status = await widget.api.fetchStatus();
      final seats = await widget.api.fetchSeats();
      if (!mounted) return;
      setState(() {
        _status = status;
        _seats = seats;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Cannot reach the server.\nCheck SERVER_URL in .env or Settings.';
        _loading = false;
      });
    }
  }

  String _timeText(String? iso) {
    if (iso == null) return 'never';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('d MMM, h:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.accent,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 110),
        children: [
          _statusCard(),
          const SizedBox(height: 22),
          const Text(
            'CENT@HOME sessions',
            style: TextStyle(
              color: AppTheme.textMain,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: AppTheme.accent),
              ),
            )
          else if (_seats.isEmpty)
            const GlassCard(
              child: Text(
                'No CENT@HOME sessions on the calendar right now.',
                style: TextStyle(color: AppTheme.textSoft),
              ),
            )
          else
            ..._seats.map((seat) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _seatCard(seat),
                )),
        ],
      ),
    );
  }

  Widget _statusCard() {
    final status = _status;
    final available = status?.availableCount ?? 0;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _error != null
                      ? AppTheme.bad
                      : (status?.lastCheckOk == true
                          ? AppTheme.good
                          : Colors.amber),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _error != null
                    ? 'Server not reachable'
                    : 'Checker is running',
                style: const TextStyle(
                  color: AppTheme.textMain,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (available > 0)
                Pill(text: '$available AVAILABLE', color: AppTheme.good),
            ],
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppTheme.textSoft))
          else ...[
            _row('Last check', _timeText(status?.lastCheckAt)),
            _row('Checks every', '${status?.checkIntervalSeconds ?? 60} seconds'),
            _row('Sessions watched', '${status?.homeRows ?? 0}'),
            _row('Phones registered', '${status?.registeredPhones ?? 0}'),
            _row(
              'Push notifications',
              status?.pushEnabled == true ? 'On' : 'Off (Firebase not set up)',
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSoft)),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textMain,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _seatCard(Seat seat) {
    return GlassCard(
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
                    fontSize: 16,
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
          Text(
            '${seat.city}  ·  Test ${seat.date}',
            style: const TextStyle(color: AppTheme.textSoft),
          ),
          const SizedBox(height: 2),
          Text(
            'Booking deadline: ${seat.bookingDeadline}',
            style: const TextStyle(color: AppTheme.textSoft),
          ),
        ],
      ),
    );
  }
}
