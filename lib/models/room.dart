class ResortRoom {
  const ResortRoom({
    required this.id,
    required this.name,
    required this.category,
    required this.capacity,
    required this.nightlyRate,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String category;
  final int capacity;
  final double nightlyRate;
  final bool isActive;

  ResortRoom copyWith({
    String? name,
    String? category,
    int? capacity,
    double? nightlyRate,
    bool? isActive,
  }) => ResortRoom(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    capacity: capacity ?? this.capacity,
    nightlyRate: nightlyRate ?? this.nightlyRate,
    isActive: isActive ?? this.isActive,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'capacity': capacity,
    'nightlyRate': nightlyRate,
    'isActive': isActive,
  };

  factory ResortRoom.fromJson(Map<String, dynamic> json) => ResortRoom(
    id: json['id'].toString(),
    name: json['name'] as String,
    category: json['category'] as String,
    capacity: (json['capacity'] as num).toInt(),
    nightlyRate: (json['nightlyRate'] as num).toDouble(),
    isActive:
        json['isActive'] == true ||
        json['isActive'] == 1 ||
        json['isActive'] == '1',
  );
}
