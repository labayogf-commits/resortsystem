enum ServiceRequestStatus { pending, inProgress, resolved }

extension ServiceRequestStatusLabel on ServiceRequestStatus {
  String get label => switch (this) {
    ServiceRequestStatus.pending => 'Pending',
    ServiceRequestStatus.inProgress => 'In progress',
    ServiceRequestStatus.resolved => 'Resolved',
  };
}

class ResortServiceRequest {
  const ResortServiceRequest({
    required this.id,
    required this.guestName,
    required this.category,
    required this.details,
    required this.status,
    required this.createdAt,
    this.roomName = '',
  });

  final String id;
  final String guestName;
  final String roomName;
  final String category;
  final String details;
  final ServiceRequestStatus status;
  final DateTime createdAt;

  factory ResortServiceRequest.fromJson(Map<String, dynamic> json) =>
      ResortServiceRequest(
        id: json['id'].toString(),
        guestName: json['guestName'] as String,
        roomName: json['roomName'] as String? ?? '',
        category: json['category'] as String,
        details: json['details'] as String,
        status: ServiceRequestStatus.values.byName(json['status'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
