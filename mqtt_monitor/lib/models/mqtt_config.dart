class MqttConfig {
  final String host;
  final int port;
  final String username;
  final String password;

  MqttConfig({
    required this.host,
    required this.port,
    this.username = '',
    this.password = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': 1, // always 1 for single row
      'host': host,
      'port': port,
      'username': username,
      'password': password,
    };
  }

  factory MqttConfig.fromMap(Map<String, dynamic> map) {
    return MqttConfig(
      host: map['host'] ?? '',
      port: map['port'] ?? 1883,
      username: map['username'] ?? '',
      password: map['password'] ?? '',
    );
  }
}
