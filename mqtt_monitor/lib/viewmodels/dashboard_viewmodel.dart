import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/mqtt_service.dart';
import '../services/database_service.dart';
import '../services/suggestion_service.dart';
import '../models/sensor_reading.dart';

class DashboardViewModel extends ChangeNotifier {
  final MqttService _mqttService;
  final DatabaseService _dbService;
  final SuggestionService _suggService;

  double? currentTemp;
  double? currentHumidity;
  bool ledState = false;
  String suggestion = "Waiting for data...";

  List<SensorReading> tempHistory = [];
  List<SensorReading> humidityHistory = [];

  StreamSubscription? _mqttSubscription;

  DashboardViewModel(this._mqttService, this._dbService, this._suggService) {
    _initDashboard();
  }

  void _initDashboard() {
    _mqttService.subscribe('polines/data/sensor/suhu');
    _mqttService.subscribe('polines/data/sensor/humidity');

    _loadHistory();

    _mqttSubscription = _mqttService.messageStream.listen((data) {
      _handleIncomingMessage(data.topic, data.payload);
    });
  }

  Future<void> _loadHistory() async {
    tempHistory = await _dbService.getLastN('suhu', 10);
    humidityHistory = await _dbService.getLastN('humidity', 10);
    
    if (tempHistory.isNotEmpty) {
      currentTemp = tempHistory.last.value;
    }
    if (humidityHistory.isNotEmpty) {
      currentHumidity = humidityHistory.last.value;
    }
    
    _updateSuggestion();
    notifyListeners();
  }

  void _handleIncomingMessage(String topic, String payload) async {
    print('MQTT DATA RECEIVED - Topic: $topic, Payload: $payload');
    
    // Clean payload from any non-numeric or non-dot characters (like \r, \n, \0)
    String cleanPayload = payload.replaceAll(RegExp(r'[^0-9.]'), '');
    double? value = double.tryParse(cleanPayload);
    
    if (value == null) {
      print('Failed to parse clean payload: $cleanPayload');
      return;
    }

    String type = '';
    if (topic == 'polines/data/sensor/suhu') {
      type = 'suhu';
      currentTemp = value;
    } else if (topic == 'polines/data/sensor/humidity') {
      type = 'humidity';
      currentHumidity = value;
    }

    if (type.isNotEmpty) {
      final reading = SensorReading(
        type: type,
        value: value,
        timestamp: DateTime.now().toIso8601String(),
      );
      
      await _dbService.insertReading(reading);
      
      if (type == 'suhu') {
        tempHistory.add(reading);
        if (tempHistory.length > 10) tempHistory.removeAt(0);
      } else {
        humidityHistory.add(reading);
        if (humidityHistory.length > 10) humidityHistory.removeAt(0);
      }

      _updateSuggestion();
      notifyListeners();
    }
  }

  void _updateSuggestion() {
    suggestion = _suggService.getSuggestion(currentTemp, currentHumidity);
  }

  void toggleLed(bool value) {
    ledState = value;
    _mqttService.publish('polines/data/aktuator/led', ledState ? "1" : "0");
    notifyListeners();
  }

  void logout() {
    _mqttSubscription?.cancel();
    _mqttService.disconnect();
  }

  @override
  void dispose() {
    _mqttSubscription?.cancel();
    super.dispose();
  }
}
