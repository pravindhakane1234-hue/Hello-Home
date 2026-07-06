/*
  Hello Home - ESP8266 firmware
  ------------------------------
  Controls one relay-driven device (light/fan/switch/plug) over MQTT,
  matching the topic scheme used by the Flutter app's MqttService.

  Required libraries (install via Arduino IDE Library Manager):
    - PubSubClient       by Nick O'Leary
    - ArduinoOTA          (bundled with the ESP8266 board package)

  Board package: install "esp8266" boards via Arduino IDE Boards Manager
  (Preferences -> Additional Board URLs ->
   http://arduino.esp8266.com/stable/package_esp8266com_index.json)

  Wiring (typical relay module):
    ESP8266 GPIO (e.g. D1/GPIO5) -> relay module IN
    Relay module VCC -> 5V (or 3.3V if your relay board supports it)
    Relay module GND -> ESP8266 GND
    Relay COM/NO screw terminals -> your mains-powered device
    *** Mains wiring is dangerous. If you are not confident working with
    mains voltage, use a pre-built smart relay/socket instead of wiring
    one yourself, or have a qualified electrician help. ***

  Each physical device gets its own DEVICE_ID, matching what you type into
  the "Device ID" field when adding the device in the Hello Home app.
*/

#include <ESP8266WiFi.h>
#include <ESP8266mDNS.h>
#include <ArduinoOTA.h>
#include <PubSubClient.h>

// ---------- CONFIGURE THESE ----------
const char* WIFI_SSID     = "YOUR_WIFI_NAME";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";

const char* MQTT_HOST = "192.168.1.50";   // your broker's IP or hostname
const int   MQTT_PORT = 1883;
const char* MQTT_USER = "";               // leave "" if broker has no auth
const char* MQTT_PASS = "";

const char* DEVICE_ID = "livingroom_light";  // must match the app's Device ID field
const int   RELAY_PIN = 5;                   // D1 on most NodeMCU boards
const bool  RELAY_ACTIVE_LOW = true;         // most relay boards trigger LOW = ON
// --------------------------------------

char topicSet[64];
char topicState[64];

WiFiClient espClient;
PubSubClient mqtt(espClient);

bool relayOn = false;

void setRelay(bool on) {
  relayOn = on;
  digitalWrite(RELAY_PIN, (on != RELAY_ACTIVE_LOW) ? HIGH : LOW);
  mqtt.publish(topicState, on ? "ON" : "OFF", true); // retained, so app sees last state on reconnect
  Serial.printf("Relay -> %s\n", on ? "ON" : "OFF");
}

void mqttCallback(char* topic, byte* payload, unsigned int length) {
  String msg;
  for (unsigned int i = 0; i < length; i++) msg += (char)payload[i];
  msg.toUpperCase();
  Serial.printf("MQTT message [%s]: %s\n", topic, msg.c_str());

  if (String(topic) == topicSet) {
    if (msg == "ON") setRelay(true);
    else if (msg == "OFF") setRelay(false);
    else if (msg == "TOGGLE") setRelay(!relayOn);
  }
}

void connectWifi() {
  Serial.printf("Connecting to WiFi: %s\n", WIFI_SSID);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(400);
    Serial.print(".");
  }
  Serial.printf("\nWiFi connected, IP: %s\n", WiFi.localIP().toString().c_str());
}

void setupOTA() {
  ArduinoOTA.setHostname(DEVICE_ID);
  ArduinoOTA.onStart([]() { Serial.println("OTA update starting..."); });
  ArduinoOTA.onEnd([]() { Serial.println("OTA update complete."); });
  ArduinoOTA.onError([](ota_error_t error) {
    Serial.printf("OTA error [%u]\n", error);
  });
  ArduinoOTA.begin();
  Serial.println("OTA ready. In Arduino IDE: Tools -> Port -> select this device over network.");
}

void reconnectMqtt() {
  while (!mqtt.connected()) {
    Serial.print("Connecting to MQTT broker...");
    bool ok;
    if (strlen(MQTT_USER) > 0) {
      ok = mqtt.connect(DEVICE_ID, MQTT_USER, MQTT_PASS);
    } else {
      ok = mqtt.connect(DEVICE_ID);
    }
    if (ok) {
      Serial.println("connected.");
      mqtt.subscribe(topicSet);
      mqtt.publish(topicState, relayOn ? "ON" : "OFF", true);
    } else {
      Serial.printf("failed, rc=%d, retrying in 3s\n", mqtt.state());
      delay(3000);
    }
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(RELAY_PIN, OUTPUT);
  setRelay(false);

  snprintf(topicSet, sizeof(topicSet), "hellohome/%s/set", DEVICE_ID);
  snprintf(topicState, sizeof(topicState), "hellohome/%s/state", DEVICE_ID);

  connectWifi();
  setupOTA();

  mqtt.setServer(MQTT_HOST, MQTT_PORT);
  mqtt.setCallback(mqttCallback);
}

void loop() {
  ArduinoOTA.handle();

  if (WiFi.status() != WL_CONNECTED) {
    connectWifi();
  }
  if (!mqtt.connected()) {
    reconnectMqtt();
  }
  mqtt.loop();
}
