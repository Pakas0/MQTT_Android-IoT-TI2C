# Product Requirements Document

## Flutter MQTT Monitor & Controller App

**Version:** 1.0.0  
**Platform:** Android  
**Tech Stack:** Flutter, SQLite (sqflite), MQTT (mqtt_client)

---

## 1. Overview

A Flutter Android application that connects to a local MQTT broker, allows users to monitor IoT sensor data (temperature & humidity from ESP32), control an LED actuator, view historical data with charts, and receive smart suggestions based on environmental readings.

---

## 2. Core Features

| #   | Feature             | Description                                           |
| --- | ------------------- | ----------------------------------------------------- |
| F1  | MQTT Authentication | Login form with broker host, port, username, password |
| F2  | LED Control         | Toggle button to publish `1`/`0` to LED topic         |
| F3  | Sensor Monitoring   | Real-time display of temperature and humidity         |
| F4  | Dashboard & History | List of historical sensor readings                    |
| F5  | Chart Visualization | Line chart showing last 10 readings per sensor        |
| F6  | Smart Suggestions   | Rule-based tips based on current temp/humidity        |
| F7  | Logout              | Disconnect from MQTT broker and return to login       |

---

## 3. MQTT Topics

| Topic                          | Direction | Payload       | Description                 |
| ------------------------------ | --------- | ------------- | --------------------------- |
| `polines/data/sensor/suhu`     | Subscribe | `float`       | Temperature data from ESP32 |
| `polines/data/sensor/humidity` | Subscribe | `float`       | Humidity data from ESP32    |
| `polines/data/aktuator/led`    | Publish   | `"1"` / `"0"` | LED on/off command          |

---

## 4. Application Flow

### 4.1 Login Flow

1. User opens app → Login Screen
2. User fills: Host, Port, Username, Password
3. App attempts MQTT connection
4. On success → navigate to Dashboard
5. On failure → show error snackbar

### 4.2 Dashboard Flow

1. App auto-subscribes to sensor topics
2. Incoming messages stored to SQLite and displayed in real-time
3. User can toggle LED (publish to actuator topic)
4. User scrolls history list; chart updates with last 10 entries
5. User taps Logout → disconnect MQTT → return to Login

### 4.3 Suggestion Logic (Rule-based)

| Condition      | Suggestion                              |
| -------------- | --------------------------------------- |
| Temp > 35°C    | "High temperature! Ensure ventilation." |
| Temp < 18°C    | "Low temperature! Consider heating."    |
| Humidity > 80% | "High humidity! Risk of condensation."  |
| Humidity < 30% | "Low humidity! Consider a humidifier."  |
| Normal range   | "Environment is stable."                |

---

## 5. Database Schema (SQLite)

### Table: `sensor_readings`

| Column      | Type    | Constraints               | Description              |
| ----------- | ------- | ------------------------- | ------------------------ |
| `id`        | INTEGER | PRIMARY KEY AUTOINCREMENT | Row ID                   |
| `type`      | TEXT    | NOT NULL                  | `'suhu'` or `'humidity'` |
| `value`     | REAL    | NOT NULL                  | Sensor value             |
| `timestamp` | TEXT    | NOT NULL                  | ISO 8601 datetime        |

### Table: `mqtt_config` _(optional persistence)_

| Column     | Type    | Constraints | Description           |
| ---------- | ------- | ----------- | --------------------- |
| `id`       | INTEGER | PRIMARY KEY | Always 1 (single row) |
| `host`     | TEXT    | NOT NULL    | Broker IP/hostname    |
| `port`     | INTEGER | NOT NULL    | Default: 1883         |
| `username` | TEXT    |             | MQTT username         |
| `password` | TEXT    |             | MQTT password         |

> Note: `mqtt_config` is optional. Credentials may be kept in-memory only (not persisted) for security. Implement based on UX preference.

---

## 6. Sequence Diagrams

### 6.1 Login & Connect

```mermaid
sequenceDiagram
    actor User
    participant LoginScreen
    participant MQTTService
    participant BrokerServer

    User->>LoginScreen: Fill host, port, username, password
    User->>LoginScreen: Tap Connect
    LoginScreen->>MQTTService: connect(config)
    MQTTService->>BrokerServer: CONNECT (MQTT handshake)
    BrokerServer-->>MQTTService: CONNACK (success/fail)
    alt Connection Success
        MQTTService-->>LoginScreen: onConnected()
        LoginScreen->>DashboardScreen: navigate()
        MQTTService->>BrokerServer: SUBSCRIBE polines/data/sensor/suhu
        MQTTService->>BrokerServer: SUBSCRIBE polines/data/sensor/humidity
    else Connection Failed
        MQTTService-->>LoginScreen: onError(message)
        LoginScreen->>User: Show error snackbar
    end
```

### 6.2 Sensor Data Flow

```mermaid
sequenceDiagram
    participant ESP32
    participant BrokerServer
    participant MQTTService
    participant DatabaseService
    participant DashboardScreen

    ESP32->>BrokerServer: PUBLISH polines/data/sensor/suhu (e.g. "28.5")
    ESP32->>BrokerServer: PUBLISH polines/data/sensor/humidity (e.g. "65.0")
    BrokerServer->>MQTTService: onMessage(topic, payload)
    MQTTService->>DatabaseService: insertReading(type, value, timestamp)
    DatabaseService-->>MQTTService: ok
    MQTTService->>DashboardScreen: notifyListeners() [via Provider/BLoC]
    DashboardScreen->>DashboardScreen: Refresh sensor display
    DashboardScreen->>DashboardScreen: Update chart (last 10)
    DashboardScreen->>DashboardScreen: Evaluate suggestion rules
```

### 6.3 LED Control

```mermaid
sequenceDiagram
    actor User
    participant DashboardScreen
    participant MQTTService
    participant BrokerServer
    participant ESP32

    User->>DashboardScreen: Tap LED toggle button
    DashboardScreen->>MQTTService: publish("polines/data/aktuator/led", "1" or "0")
    MQTTService->>BrokerServer: PUBLISH polines/data/aktuator/led
    BrokerServer->>ESP32: forward message
    ESP32->>ESP32: Set LED GPIO HIGH/LOW
    DashboardScreen->>DashboardScreen: Update button UI state
```

### 6.4 Logout

```mermaid
sequenceDiagram
    actor User
    participant DashboardScreen
    participant MQTTService
    participant BrokerServer

    User->>DashboardScreen: Tap Logout
    DashboardScreen->>MQTTService: disconnect()
    MQTTService->>BrokerServer: DISCONNECT
    MQTTService->>MQTTService: Clear client state
    DashboardScreen->>LoginScreen: navigate (replace, clear stack)
```

---

## 7. Class Diagram

```mermaid
classDiagram
    class MqttConfig {
        +String host
        +int port
        +String username
        +String password
    }

    class SensorReading {
        +int? id
        +String type
        +double value
        +String timestamp
        +Map toMap()
        +SensorReading fromMap(Map)
    }

    class DatabaseService {
        -Database? _db
        +Future init()
        +Future insertReading(SensorReading)
        +Future~List~SensorReading~~ getReadings(String type)
        +Future~List~SensorReading~~ getLastN(String type, int n)
    }

    class MqttService {
        -MqttServerClient _client
        -MqttConfig? _config
        +bool isConnected
        +Stream~MqttMessage~ messageStream
        +Future~bool~ connect(MqttConfig)
        +void disconnect()
        +void publish(String topic, String payload)
        +void subscribe(String topic)
    }

    class SuggestionService {
        +String getSuggestion(double temp, double humidity)
    }

    class LoginViewModel {
        -MqttService mqttService
        +String host
        +String port
        +String username
        +String password
        +bool isLoading
        +String? errorMessage
        +Future~bool~ connect()
    }

    class DashboardViewModel {
        -MqttService mqttService
        -DatabaseService dbService
        -SuggestionService suggService
        +double? currentTemp
        +double? currentHumidity
        +bool ledState
        +List~SensorReading~ tempHistory
        +List~SensorReading~ humidityHistory
        +String suggestion
        +void toggleLed()
        +Future loadHistory()
        +void logout()
    }

    class LoginScreen {
        -LoginViewModel viewModel
        +Widget build()
    }

    class DashboardScreen {
        -DashboardViewModel viewModel
        +Widget build()
    }

    class SensorCard {
        +String label
        +double? value
        +String unit
        +Widget build()
    }

    class SensorChart {
        +List~SensorReading~ data
        +String label
        +Widget build()
    }

    class LedControlWidget {
        +bool ledState
        +VoidCallback onToggle
        +Widget build()
    }

    LoginScreen --> LoginViewModel
    DashboardScreen --> DashboardViewModel
    DashboardScreen --> SensorCard
    DashboardScreen --> SensorChart
    DashboardScreen --> LedControlWidget

    LoginViewModel --> MqttService
    DashboardViewModel --> MqttService
    DashboardViewModel --> DatabaseService
    DashboardViewModel --> SuggestionService

    MqttService --> MqttConfig
    DatabaseService --> SensorReading
```

---

## 8. Project Structure

```
lib/
├── main.dart
├── models/
│   ├── mqtt_config.dart
│   └── sensor_reading.dart
├── services/
│   ├── mqtt_service.dart
│   ├── database_service.dart
│   └── suggestion_service.dart
├── viewmodels/
│   ├── login_viewmodel.dart
│   └── dashboard_viewmodel.dart
├── screens/
│   ├── login_screen.dart
│   └── dashboard_screen.dart
└── widgets/
    ├── sensor_card.dart
    ├── sensor_chart.dart
    └── led_control_widget.dart
```

---

## 9. Key Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  mqtt_client: ^10.x.x # MQTT protocol client
  sqflite: ^2.x.x # SQLite local database
  path: ^1.x.x # DB path helper
  provider: ^6.x.x # State management
  fl_chart: ^0.x.x # Line/bar charts
  intl: ^0.x.x # Date formatting
```

---

## 10. Non-Functional Requirements

| Requirement      | Detail                                                          |
| ---------------- | --------------------------------------------------------------- |
| MQTT QoS         | QoS 1 (at least once) for sensor data; QoS 0 acceptable for LED |
| Reconnect        | Auto-reconnect on connection drop with exponential backoff      |
| Data retention   | SQLite keeps all historical records (no auto-purge)             |
| Offline handling | Show last known values when MQTT disconnects                    |
| State management | Provider pattern (ViewModel-based)                              |
| Min SDK          | Android API 21 (Android 5.0)                                    |

---

## 11. Out of Scope (v1.0)

- Remote/cloud MQTT broker support
- Push notifications
- Multi-device / multi-user management
- OTA firmware update for ESP32
- Export data to CSV/Excel
