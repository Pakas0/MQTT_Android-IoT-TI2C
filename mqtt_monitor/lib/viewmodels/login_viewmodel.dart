import 'package:flutter/foundation.dart';
import '../services/mqtt_service.dart';
import '../services/database_service.dart';
import '../models/mqtt_config.dart';

class LoginViewModel extends ChangeNotifier {
  final MqttService _mqttService;
  final DatabaseService _dbService;

  String host = '';
  int port = 1883;
  String username = '';
  String password = '';

  bool isLoading = false;
  String? errorMessage;

  LoginViewModel(this._mqttService, this._dbService) {
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final config = await _dbService.getConfig();
    if (config != null) {
      host = config.host;
      port = config.port;
      username = config.username;
      password = config.password;
      notifyListeners();
    }
  }

  Future<bool> connect() async {
    if (host.isEmpty) {
      errorMessage = "Host cannot be empty";
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final config = MqttConfig(
      host: host,
      port: port,
      username: username,
      password: password,
    );

    final success = await _mqttService.connect(config);

    if (success) {
      await _dbService.saveConfig(config);
    } else {
      errorMessage = "Failed to connect to broker";
    }

    isLoading = false;
    notifyListeners();
    return success;
  }
}
