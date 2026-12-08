/// One CENT@HOME row from the server (/api/seats).
class Seat {
  final String university;
  final String city;
  final String date;
  final String bookingDeadline;
  final int seats;
  final String state;
  final bool available;

  const Seat({
    required this.university,
    required this.city,
    required this.date,
    required this.bookingDeadline,
    required this.seats,
    required this.state,
    required this.available,
  });

  factory Seat.fromJson(Map<String, dynamic> json) {
    return Seat(
      university: json['university']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      bookingDeadline: json['booking_deadline']?.toString() ?? '',
      seats: (json['seats'] as num?)?.toInt() ?? 0,
      state: json['state']?.toString() ?? '',
      available: json['available'] == true,
    );
  }
}

/// Live checker status from the server (/api/status).
class CheckerStatus {
  final String? lastCheckAt;
  final bool lastCheckOk;
  final int checkIntervalSeconds;
  final int homeRows;
  final int availableCount;
  final int registeredPhones;
  final bool pushEnabled;
  final String calendarUrl;

  const CheckerStatus({
    required this.lastCheckAt,
    required this.lastCheckOk,
    required this.checkIntervalSeconds,
    required this.homeRows,
    required this.availableCount,
    required this.registeredPhones,
    required this.pushEnabled,
    required this.calendarUrl,
  });

  factory CheckerStatus.fromJson(Map<String, dynamic> json) {
    return CheckerStatus(
      lastCheckAt: json['last_check_at']?.toString(),
      lastCheckOk: json['last_check_ok'] == true,
      checkIntervalSeconds:
          (json['check_interval_seconds'] as num?)?.toInt() ?? 60,
      homeRows: (json['home_rows'] as num?)?.toInt() ?? 0,
      availableCount: (json['available_count'] as num?)?.toInt() ?? 0,
      registeredPhones: (json['registered_phones'] as num?)?.toInt() ?? 0,
      pushEnabled: json['push_enabled'] == true,
      calendarUrl: json['calendar_url']?.toString() ?? '',
    );
  }
}
