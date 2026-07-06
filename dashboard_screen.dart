import 'dart:async';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// Real MQTT connection between this app and your ESP8266 devices.
///
/// Topic scheme (matches the ESP8266 firmware in /esp8266_firmware):
///   hellohome/<deviceId>/set    -> app publishes "ON" / "OFF" here
///   hellohome/<deviceId>/state  -> device publishes its actual state here
///   hellohome/<deviceId>/energy -> optional: device publishes watts (float string)
///
/// Uses your own broker (e.g. Mosquitto on a Raspberry Pi, a VPS, or a
/// managed broker like HiveMQ Cloud / CloudMQTT). Do NOT use the public
/// test.mosquitto.org broker for anything beyond initial testing — it is
/// unauthenticated and world-readable, so anyone could see or control your
/// devices.
class MqttService {
  MqttServerClient? _client;
  final _stateController = StreamController<MapEntry<String, String>>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  /// Emits (deviceId, payload) whenever a device reports state or energy.
  Stream<MapEntry<String, String>> get stateUpdates => _stateController.stream;

  /// Emits true/false when the broker connection goes up or down.
  Stream<bool> get connectionStatus => _connectionController.stream;

  bool get isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<bool> connect({
    required String host,
    int port = 1883,
    String? username,
    String? password,
    String clientIdPrefix = 'hellohome_app',
  }) async {
    final clientId =
        '${clientIdPrefix}_${DateTime.now().millisecondsSinceEpoch}';
    _client = MqttServerClient(host, clientId);
    _client!.port = port;
    _client!.keepAlivePeriod = 30;
    _client!.autoReconnect = true;
    _client!.logging(on: false);

    _client!.onConnected = () => _connectionController.add(true);
    _client!.onDisconnected = () => _connectionController.add(false);
    _client!.onAutoReconnect = () {};

    final connMessage = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .startClean();
    _client!.connectionMessage = connMessage;

    try {
      if (username != null && username.isNotEmpty) {
        await _client!.connect(username, password);
      } else {
        await _client!.connect();
      }
    } catch (_) {
      _client?.disconnect();
      _connectionController.add(false);
      return false;
    }

    if (_client!.connectionStatus?.state != MqttConnectionState.connected) {
      _connectionController.add(false);
      return false;
    }

    // Subscribe to every device's state and energy topics.
    _client!.subscribe('hellohome/+/state', MqttQos.atLeastOnce);
    _client!.subscribe('hellohome/+/energy', MqttQos.atLeastOnce);

    _client!.updates!.listen((events) {
      final rec = events[0].payload as MqttPublishMessage;
      final topic = events[0].topic;
      final payload =
          MqttPublishPayload.bytesToStringAsString(rec.payload.message);
      // topic looks like: hellohome/<deviceId>/state
      final parts = topic.split('/');
      if (parts.length >= 3) {
        final deviceId = parts[1];
        _stateController.add(MapEntry(deviceId, payload));
      }
    });

    _connectionController.add(true);
    return true;
  }

  void setDevice(String deviceId, bool on) {
    if (!isConnected) return;
    final builder = MqttClientPayloadBuilder();
    builder.addString(on ? 'ON' : 'OFF');
    _client!.publishMessage(
      'hellohome/$deviceId/set',
      MqttQos.atLeastOnce,
      builder.payload!,
    );
  }

  void disconnect() {
    _client?.disconnect();
  }
}
