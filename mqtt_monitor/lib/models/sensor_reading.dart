class SensorReading {
  final int? id;
  final String type; // 'suhu' or 'humidity'
  final double value;
  final String timestamp; // ISO 8601 datetime

  SensorReading({
    this.id,
    required this.type,
    required this.value,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'value': value,
      'timestamp': timestamp,
    };
  }

  factory SensorReading.fromMap(Map<String, dynamic> map) {
    return SensorReading(
      id: map['id'],
      type: map['type'] ?? '',
      value: map['value'] ?? 0.0,
      timestamp: map['timestamp'] ?? '',
    );
  }
}
