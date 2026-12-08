/// One alert from the server history (/api/history).
class AppNotification {
  final String type;
  final String title;
  final String body;
  final String? university;
  final String? date;
  final int? seats;
  final String? bookingDeadline;
  final String createdAt;

  const AppNotification({
    required this.type,
    required this.title,
    required this.body,
    this.university,
    this.date,
    this.seats,
    this.bookingDeadline,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      type: json['type']?.toString() ?? 'info',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      university: json['university']?.toString(),
      date: json['date']?.toString(),
      seats: (json['seats'] as num?)?.toInt(),
      bookingDeadline: json['booking_deadline']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  bool get isSeatAlert => type == 'seat_available';
}
