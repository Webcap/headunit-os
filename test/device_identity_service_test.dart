import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:headunit_os/services/device_identity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeviceIdentityService Tests', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('huos_devid_test_');
      DeviceIdentityService.customConfigDirPath = tempDir.path;
      DeviceIdentityService.customFactorySerialPath = null;
      DeviceIdentityService.customFactoryModelPath = null;
    });

    tearDown(() async {
      DeviceIdentityService.customConfigDirPath = null;
      DeviceIdentityService.customFactorySerialPath = null;
      DeviceIdentityService.customFactoryModelPath = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('getDeviceIdentity returns non-empty identity fields', () async {
      final identity = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);

      expect(identity.serialNumber, isNotEmpty);
      expect(identity.modelNumber, isNotEmpty);
      expect(identity.macAddress, isNotEmpty);
    });

    test('serial number is stable across repeated calls and persists to storage', () async {
      final firstCall = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      final secondCall = await DeviceIdentityService.getDeviceIdentity(forceRefresh: false);

      expect(secondCall.serialNumber, equals(firstCall.serialNumber));

      // Force refresh to reload from persisted storage file
      final thirdCall = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      expect(thirdCall.serialNumber, equals(firstCall.serialNumber));

      // Verify the file was written
      final storageFile = File('${tempDir.path}/device_identity.json');
      expect(await storageFile.exists(), isTrue);

      final content = jsonDecode(await storageFile.readAsString()) as Map<String, dynamic>;
      expect(content['serial_number'], equals(firstCall.serialNumber));
    });

    test('modelNumber defaults to PORTAL-SIM in test/host environment', () async {
      final identity = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      expect(identity.modelNumber, equals('PORTAL-SIM'));
    });

    test('toJson returns correct dictionary structure', () async {
      final identity = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      final json = identity.toJson();

      expect(json['serial_number'], equals(identity.serialNumber));
      expect(json['model_number'], equals(identity.modelNumber));
      expect(json['mac_address'], equals(identity.macAddress));
    });

    test('factory serial file takes precedence when present', () async {
      final factorySerialFile = File('${tempDir.path}/factory_serial');
      await factorySerialFile.writeAsString('PRT-2636-RB-00042\n');

      DeviceIdentityService.customFactorySerialPath = factorySerialFile.path;

      final identity = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      expect(identity.serialNumber, equals('PRT-2636-RB-00042'));
    });

    test('factory model file takes precedence when present', () async {
      final factoryModelFile = File('${tempDir.path}/factory_model');
      await factoryModelFile.writeAsString('PORTAL-CB-RB\n');

      DeviceIdentityService.customFactoryModelPath = factoryModelFile.path;

      final identity = await DeviceIdentityService.getDeviceIdentity(forceRefresh: true);
      expect(identity.modelNumber, equals('PORTAL-CB-RB'));
    });
  });
}
