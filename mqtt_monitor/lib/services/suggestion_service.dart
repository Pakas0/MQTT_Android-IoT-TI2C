class SuggestionService {
  String getSuggestion(double? temp, double? humidity) {
    if (temp == null || humidity == null) {
      return "Waiting for data...";
    }

    if (temp > 35.0) {
      return "High temperature! Ensure ventilation.";
    } else if (temp < 18.0) {
      return "Low temperature! Consider heating.";
    } else if (humidity > 80.0) {
      return "High humidity! Risk of condensation.";
    } else if (humidity < 30.0) {
      return "Low humidity! Consider a humidifier.";
    } else {
      return "Environment is stable.";
    }
  }
}
