import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../models/mqtt_config.dart';

class MqttMessageData {
  final String topic;
  final String payload;
  MqttMessageData(this.topic, this.payload);
}

class MqttService {
  MqttServerClient? _client;
  bool isConnected = false;
  
  final _messageController = StreamController<MqttMessageData>.broadcast();
  Stream<MqttMessageData> get messageStream => _messageController.stream;

  Future<bool> connect(MqttConfig config) async {
    _client = MqttServerClient(config.host, 'flutter_client_${DateTime.now().millisecondsSinceEpoch}');
    _client!.port = config.port;
    _client!.keepAlivePeriod = 20;
    _client!.onDisconnected = _onDisconnected;
    _client!.onConnected = _onConnected;
    _client!.onSubscribed = _onSubscribed;
    _client!.logging(on: false);

    final connMess = MqttConnectMessage()
        .withClientIdentifier(_client!.clientIdentifier)
        .startClean();
        
    if (config.username.isNotEmpty || config.password.isNotEmpty) {
      connMess.authenticateAs(config.username, config.password);
    }

    _client!.connectionMessage = connMess;

    try {
      await _client!.connect();
    } catch (e) {
      print('Exception: $e');
      _client!.disconnect();
      return false;
    }

    if (_client!.connectionStatus!.state == MqttConnectionState.connected) {
      isConnected = true;
      print('MQTT Client Connected');
      
      _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
        final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
        final String payloadStr = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
        final String topic = c[0].topic;
        print('Topic: $topic, Payload: $payloadStr');
        
        _messageController.add(MqttMessageData(topic, payloadStr));
      });
      return true;
    } else {
      print('MQTT Client connection failed - state: ${_client!.connectionStatus!.state}');
      _client!.disconnect();
      return false;
    }
  }

  void _onConnected() {
    print('MQTT_LOGS:: Connected');
  }

  void _onDisconnected() {
    print('MQTT_LOGS:: Disconnected');
    isConnected = false;
  }

  void _onSubscribed(String topic) {
    print('MQTT_LOGS:: Subscribed topic: $topic');
  }

  void subscribe(String topic) {
    _client?.subscribe(topic, MqttQos.atLeastOnce);
  }

  void publish(String topic, String payload) {
    if (_client != null && _client!.connectionStatus!.state == MqttConnectionState.connected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(payload);
      _client!.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
    }
  }

  void disconnect() {
    _client?.disconnect();
    isConnected = false;
  }
}
