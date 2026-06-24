#include <WiFi.h>
#include <PubSubClient.h>

// Konfigurasi WiFi
const char* ssid = "ok bwangg";
const char* password = "Pakassss";

// Konfigurasi MQTT Broker
const char* mqtt_server = "10.38.163.135";
const char* mqtt_user = "mqtt";
const char* mqtt_password = "12345678";

// Pin LED (Pin 2 adalah LED bawaan pada sebagian besar board ESP32)
const int ledPin = 2;

WiFiClient espClient;
PubSubClient client(espClient);

long lastMsg = 0;

void setup_wifi() {
  delay(10);
  Serial.println();
  Serial.print("Connecting to ");
  Serial.println(ssid);

  WiFi.begin(ssid, password);

  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  Serial.println("");
  Serial.println("WiFi connected");
  Serial.println("IP address: ");
  Serial.println(WiFi.localIP());
}

void callback(char* topic, byte* message, unsigned int length) {
  Serial.print("Message arrived on topic: ");
  Serial.print(topic);
  Serial.print(". Message: ");
  String messageTemp;
  
  for (int i = 0; i < length; i++) {
    Serial.print((char)message[i]);
    messageTemp += (char)message[i];
  }
  Serial.println();

  // Memeriksa jika topik adalah aktuator LED
  if (String(topic) == "polines/data/aktuator/led") {
    if(messageTemp == "1"){
      digitalWrite(ledPin, HIGH);
      Serial.println("LED turned ON");
    }
    else if(messageTemp == "0"){
      digitalWrite(ledPin, LOW);
      Serial.println("LED turned OFF");
    }
  }
}

void reconnect() {
  // Looping sampai terhubung kembali
  while (!client.connected()) {
    Serial.print("Attempting MQTT connection...");
    // Membuat Client ID acak
    String clientId = "ESP32Client-";
    clientId += String(random(0xffff), HEX);
    
    // Attempt to connect
    if (client.connect(clientId.c_str(), mqtt_user, mqtt_password)) {
      Serial.println("connected");
      // Subscribe ke topik LED
      client.subscribe("polines/data/aktuator/led");
    } else {
      Serial.print("failed, rc=");
      Serial.print(client.state());
      Serial.println(" try again in 5 seconds");
      delay(5000);
    }
  }
}

void setup() {
  pinMode(ledPin, OUTPUT);
  digitalWrite(ledPin, LOW); // Set awal LED mati
  
  Serial.begin(115200);
  
  // Seed untuk angka random
  randomSeed(analogRead(0));
  
  setup_wifi();
  
  client.setServer(mqtt_server, 1883);
  client.setCallback(callback);
}

void loop() {
  if (!client.connected()) {
    reconnect();
  }
  client.loop();

  long now = millis();
  // Kirim data setiap 5 detik
  if (now - lastMsg > 5000) {
    lastMsg = now;
    
    // Generate suhu random antara 20.0 C hingga 38.0 C
    float t = 20.0 + (random(0, 180) / 10.0);
    // Generate kelembaban random antara 40.0 % hingga 85.0 %
    float h = 40.0 + (random(0, 450) / 10.0);

    char tempString[8];
    dtostrf(t, 1, 2, tempString);
    Serial.print("Publishing Temperature: ");
    Serial.println(tempString);
    client.publish("polines/data/sensor/suhu", tempString);

    char humString[8];
    dtostrf(h, 1, 2, humString);
    Serial.print("Publishing Humidity: ");
    Serial.println(humString);
    client.publish("polines/data/sensor/humidity", humString);
  }
}
