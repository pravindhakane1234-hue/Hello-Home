import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/device.dart';

/// NOTE: This is a local/offline stand-in for the real backend.
/// Later this class is where you'd swap in MQTT + your cloud API calls
/// (publish on toggle, subscribe for device state updates, etc).
class DeviceService {
  static const _key = 'hello_home_devices';

  Future<List<Device>> loadDevices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      final defaults = _defaultDevices();
      await saveDevices(defaults);
      return defaults;
    }
    final list = jsonDecode(raw) as List;
    return list.map((e) => Device.fromJson(e)).toList();
  }

  Future<void> saveDevices(List<Device> devices) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(devices.map((d) => d.toJson()).toList());
    await prefs.setString(_key, raw);
  }

  List<Device> _defaultDevices() => [
        Device(
            id: 'd1',
            name: 'Living Room Light',
            room: 'Living Room',
            type: DeviceType.light,
            isOn: true),
        Device(
            id: 'd2',
            name: 'Ceiling Fan',
            room: 'Living Room',
            type: DeviceType.fan),
        Device(
            id: 'd3',
            name: 'Bedroom Light',
            room: 'Bedroom',
            type: DeviceType.light),
        Device(
            id: 'd4',
            name: 'Water Heater Switch',
            room: 'Bathroom',
            type: DeviceType.switchDevice),
      ];
}
