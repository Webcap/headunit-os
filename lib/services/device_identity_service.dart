import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

/// Data transfer object holding unique device identity parameters.
class DeviceIdentityData {
  final String serialNumber;
  final String modelNumber;
  final String macAddress;

  const DeviceIdentityData({
    required this.serialNumber,
    required this.modelNumber,
    required this.macAddress,
  });

  Map<String, dynamic> toJson() => {
    'serial_number': serialNumber,
    'model_number': modelNumber,
    'mac_address': macAddress,
  };
}

/// Service managing device identity for HeadUnit OS hardware and simulators.
///
/// Implements layered resolution for:
/// - Serial Number: Factory provisioned -> SoC hardware OTP/CPUINFO -> Persisted UUID fallback.
/// - Model Number: Build-time define -> Factory file -> Runtime hardware detection -> Simulator default.
/// - MAC Address: Hardware sysfs network interfaces (preferring wlan0) -> 'Not Available'.
class DeviceIdentityService {
  static const String _defaultProductName = String.fromEnvironment('PRODUCT_NAME', defaultValue: 'Portal');
  static const String _buildTimeModelNumber = String.fromEnvironment('HUOS_MODEL_NUMBER');

  static DeviceIdentityData? _cachedIdentity;

  /// Visible for testing to redirect storage paths or override files.
  @visibleForTesting
  static String? customConfigDirPath;

  @visibleForTesting
  static String? customFactorySerialPath;

  @visibleForTesting
  static String? customFactoryModelPath;

  /// Retrieve the device identity data.
  /// Results are cached in memory after the first call unless [forceRefresh] is true.
  static Future<DeviceIdentityData> getDeviceIdentity({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedIdentity != null) {
      return _cachedIdentity!;
    }

    final serial = await _resolveSerialNumber();
    final model = await _resolveModelNumber();
    final mac = await _resolveMacAddress();

    _cachedIdentity = DeviceIdentityData(
      serialNumber: serial,
      modelNumber: model,
      macAddress: mac,
    );

    return _cachedIdentity!;
  }

  /// Resolves the Serial Number using a 3-layer fallback.
  static Future<String> _resolveSerialNumber() async {
    // Layer 1: Factory provisioned file (/etc/headunit/serial)
    final factoryPath = customFactorySerialPath ?? '/etc/headunit/serial';
    try {
      final factoryFile = File(factoryPath);
      if (await factoryFile.exists()) {
        final content = (await factoryFile.readAsString()).trim();
        if (content.isNotEmpty) {
          return content;
        }
      }
    } catch (e) {
      if (kDebugMode) print('[DeviceIdentityService] Error reading factory serial: $e');
    }

    // Layer 2: SoC Hardware Serial (Raspberry Pi cpuinfo or Rockchip/DeviceTree)
    if (Platform.isLinux) {
      // 2a. Device tree serial-number (Common on RK3566 / Radxa boards)
      for (final dtPath in ['/proc/device-tree/serial-number', '/sys/firmware/devicetree/base/serial-number']) {
        try {
          final dtFile = File(dtPath);
          if (await dtFile.exists()) {
            final content = (await dtFile.readAsString()).replaceAll('\u0000', '').trim();
            if (content.isNotEmpty && !content.contains(RegExp(r'^0+$'))) {
              return content;
            }
          }
        } catch (_) {}
      }

      // 2b. /proc/cpuinfo Serial line (Common on Raspberry Pi BCM2837/BCM2711)
      try {
        final cpuInfoFile = File('/proc/cpuinfo');
        if (await cpuInfoFile.exists()) {
          final lines = await cpuInfoFile.readAsLines();
          for (final line in lines) {
            final match = RegExp(r'^Serial\s*:\s*([0-9a-fA-F]+)', caseSensitive: false).firstMatch(line.trim());
            if (match != null) {
              final serialCandidate = match.group(1)!.trim();
              if (serialCandidate.isNotEmpty && !serialCandidate.contains(RegExp(r'^0+$'))) {
                return serialCandidate;
              }
            }
          }
        }
      } catch (_) {}
    }

    // Layer 3: Generated + persisted UUID fallback in device_identity.json
    return await _resolveOrGeneratePersistedUuid();
  }

  /// Resolves or generates a persistent RFC 4122 v4 UUID in device_identity.json.
  static Future<String> _resolveOrGeneratePersistedUuid() async {
    try {
      final file = await _getDeviceIdentityFile();
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.trim().isNotEmpty) {
          final data = jsonDecode(content) as Map<String, dynamic>;
          if (data['serial_number'] != null && data['serial_number'].toString().trim().isNotEmpty) {
            return data['serial_number'].toString().trim();
          }
          if (data['serialNumber'] != null && data['serialNumber'].toString().trim().isNotEmpty) {
            return data['serialNumber'].toString().trim();
          }
        }
      }

      // Generate new v4 UUID
      final newUuid = _generateUuidV4();
      final payload = {
        'serial_number': newUuid,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'note': 'Generated fallback identity for simulator or unprovisioned hardware',
      };

      final tmpFile = File('${file.path}.tmp');
      await tmpFile.writeAsString(jsonEncode(payload));
      await tmpFile.rename(file.path);

      return newUuid;
    } catch (e) {
      if (kDebugMode) print('[DeviceIdentityService] Exception persisting device identity UUID: $e');
      return _generateUuidV4();
    }
  }

  /// Locates the persistent device identity storage file.
  static Future<File> _getDeviceIdentityFile() async {
    Directory dir;
    if (customConfigDirPath != null) {
      dir = Directory(customConfigDirPath!);
    } else if (Platform.isLinux || Platform.isMacOS) {
      final home = Platform.environment['HOME'] ?? '.';
      dir = Directory('$home/.config/headunit-os');
    } else if (Platform.isWindows) {
      final appData = Platform.environment['APPDATA'] ?? '.';
      dir = Directory('$appData\\headunit-os');
    } else {
      dir = Directory.systemTemp;
    }

    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    return File('${dir.path}${Platform.pathSeparator}device_identity.json');
  }

  /// Generates a standard RFC 4122 version 4 UUID.
  static String _generateUuidV4() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));

    // Set version to 4 (0100)
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    // Set variant to RFC 4122 (10xx)
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
  }

  /// Resolves the Model Number based on build-time define, factory configuration, or hardware detection.
  static Future<String> _resolveModelNumber() async {
    // 1. Build-time define override (--dart-define=HUOS_MODEL_NUMBER=...)
    if (_buildTimeModelNumber.trim().isNotEmpty) {
      return _buildTimeModelNumber.trim();
    }

    // 2. Factory provisioned model file (/etc/headunit/model)
    final factoryPath = customFactoryModelPath ?? '/etc/headunit/model';
    try {
      final factoryFile = File(factoryPath);
      if (await factoryFile.exists()) {
        final content = (await factoryFile.readAsString()).trim();
        if (content.isNotEmpty) {
          return content;
        }
      }
    } catch (_) {}

    // 3. Runtime hardware detection fallback
    final prefix = _defaultProductName.toUpperCase();

    if (Platform.isLinux) {
      try {
        final modelFile = File('/proc/device-tree/model');
        if (await modelFile.exists()) {
          final content = (await modelFile.readAsString()).toLowerCase();
          if (content.contains('raspberry pi')) {
            return '$prefix-RPI-DEV';
          }
          if (content.contains('radxa') || content.contains('rk3566') || content.contains('rockchip')) {
            return '$prefix-CB-RB';
          }
        }
      } catch (_) {}

      // Generic Linux simulator / desktop test
      return '$prefix-SIM';
    }

    // Windows / macOS host simulator
    return '$prefix-SIM';
  }

  /// Resolves the primary MAC address from Linux sysfs (/sys/class/net), prioritizing wlan0.
  static Future<String> _resolveMacAddress() async {
    if (!Platform.isLinux) {
      return 'Not Available';
    }

    try {
      // 1. Check primary Wi-Fi interface (wlan0)
      final wlanAddressFile = File('/sys/class/net/wlan0/address');
      if (await wlanAddressFile.exists()) {
        final mac = (await wlanAddressFile.readAsString()).trim();
        if (_isValidMac(mac)) {
          return mac.toUpperCase();
        }
      }

      // 2. Fall back to enumerating /sys/class/net/*
      final netDir = Directory('/sys/class/net');
      if (await netDir.exists()) {
        final entities = await netDir.list().toList();
        for (final entity in entities) {
          final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
          // Skip loopback and virtual/container interfaces
          if (name == 'lo' ||
              name.startsWith('veth') ||
              name.startsWith('docker') ||
              name.startsWith('br-') ||
              name.startsWith('dummy') ||
              name.startsWith('virbr') ||
              name.startsWith('tun') ||
              name.startsWith('tap')) {
            continue;
          }

          final addrFile = File('${entity.path}/address');
          if (await addrFile.exists()) {
            final mac = (await addrFile.readAsString()).trim();
            if (_isValidMac(mac)) {
              return mac.toUpperCase();
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) print('[DeviceIdentityService] Exception reading MAC address: $e');
    }

    return 'Not Available';
  }

  static bool _isValidMac(String mac) {
    if (mac.isEmpty || mac == '00:00:00:00:00:00') return false;
    return RegExp(r'^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$').hasMatch(mac);
  }
}
