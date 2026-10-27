import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_untils/msx_intercom_profile.dart';
import 'package:msx/msx_untils/msx_intercom_device_repository.dart';

void main() {
  final manager = MSXAppInfoManager();
  MSXAppInfo? previous;
  setUp(() {
    previous = manager.appInfo;
    manager.appInfo = null;
  });
  tearDown(() => manager.appInfo = previous);

  for (final model in ['Android-test-model', 'iPhone15,3']) {
    test(
        'anonymous profile includes device snapshot and no business identity: $model',
        () async {
      final user = MSXUserInfoModel()
        ..userId = 1
        ..accountId = 2
        ..nickName = 'Test'
        ..email = 'test@example.test';
      final devices = MSXIntercomDeviceRepository(
          loader: () async => MSXIntercomDeviceInfo(
              model: model, osVersion: 'test-os', buildNumber: '123'));
      final loaded =
          await MSXIntercomProfile.loadCurrent(user, devices: devices);
      expect(loaded.userId, '1');
      expect(loaded.accountId, '2');
      final reference = loaded.forSession(owner: '1', identified: false);
      expect(reference.attributes, isEmpty);
      expect(reference.name, 'Test');
      expect(reference.email, 'test@example.test');
      final profile = loaded.anonymous();
      expect(profile.name, isNull);
      expect(profile.email, isNull);
      expect(profile.attributes['device_model'], model);
      expect(profile.attributes['os_version'], 'test-os');
      expect(profile.attributes['app_build_number'], '123');
      expect(profile.attributes.keys, isNot(contains('userId')));
      expect(profile.attributes.keys, isNot(contains('accountId')));
    });
  }

  test(
      'configured build is reused and anonymous missing data does not invent values',
      () async {
    manager.appInfo =
        MSXAppInfo(versionCode: ' 456 ', versionName: '1.0', envMode: 'test');
    final devices = MSXIntercomDeviceRepository(
        loader: () async => const MSXIntercomDeviceInfo(
            model: '', osVersion: ' ', buildNumber: '123'));
    final profile =
        await MSXIntercomProfile.loadCurrent(null, devices: devices);
    expect(profile.attributes['app_build_number'], '456');
    expect(profile.attributes['app_version'], '1.0');
    expect(profile.attributes, isNot(contains('device_model')));
    expect(profile.attributes, isNot(contains('os_version')));
  });

  test('collection failure retains base profile and retries next time',
      () async {
    var calls = 0;
    manager.appInfo = MSXAppInfo(versionCode: '10');
    final devices = MSXIntercomDeviceRepository(loader: () async {
      if (++calls == 1) throw StateError('mock unavailable');
      return const MSXIntercomDeviceInfo(
          model: 'test-model', osVersion: 'test-os', buildNumber: '10');
    });
    final first = await MSXIntercomProfile.loadCurrent(null, devices: devices);
    expect(first.attributes['app_build_number'], '10');
    expect(first.attributes, isNot(contains('device_model')));
    final retry = await MSXIntercomProfile.loadCurrent(null, devices: devices);
    expect(retry.attributes['device_model'], 'test-model');
    expect(calls, 2);
  });

  test('complete collection is cached and concurrent reads are coalesced',
      () async {
    var calls = 0;
    final response = Completer<MSXIntercomDeviceInfo>();
    final devices = MSXIntercomDeviceRepository(loader: () {
      calls++;
      return response.future;
    });
    final a = devices.read();
    final b = devices.read();
    response.complete(const MSXIntercomDeviceInfo(
        model: 'test-model', osVersion: 'test-os', buildNumber: '10'));
    expect(await a, same(await b));
    await devices.read();
    expect(calls, 1);
  });

  test('partial collection is not cached permanently', () async {
    var calls = 0;
    final devices = MSXIntercomDeviceRepository(loader: () async {
      calls++;
      return const MSXIntercomDeviceInfo(model: 'test-model');
    });
    await devices.read();
    await devices.read();
    expect(calls, 2);
  });

  test(
      'collection timeout allows customer service with existing environment information',
      () async {
    final response = Completer<MSXIntercomDeviceInfo>();
    final devices = MSXIntercomDeviceRepository(loader: () => response.future);
    final profile = await MSXIntercomProfile.loadCurrent(null,
        devices: devices, timeout: Duration.zero);
    expect(profile.attributes, contains('app_platform'));
    expect(profile.attributes, isNot(contains('device_model')));
    response.complete(const MSXIntercomDeviceInfo());
  });

  test('timed out collection retries instead of reusing a stuck plugin call',
      () async {
    var calls = 0;
    final stuck = Completer<MSXIntercomDeviceInfo>();
    final devices = MSXIntercomDeviceRepository(loader: () {
      if (++calls == 1) return stuck.future;
      return Future.value(const MSXIntercomDeviceInfo(
          model: 'test-model', osVersion: 'test-os', buildNumber: '10'));
    });
    await devices.read(timeout: Duration.zero);
    expect((await devices.read()).model, 'test-model');
    expect(calls, 2);
    stuck.complete(const MSXIntercomDeviceInfo());
  });

  test(
      'anonymous device whitelist excludes unique identifiers and personal device name',
      () {
    final profile = MSXIntercomProfile(attributes: {
      'device_model': 'test-model',
      'os_version': 'test-os',
      'app_build_number': '10',
      'device_id': 'mock-id',
      'device_name': 'personal-name',
      'imei': 'mock-imei',
    }).anonymous();
    expect(profile.attributes, {
      'device_model': 'test-model',
      'os_version': 'test-os',
      'app_build_number': '10'
    });
  });
}
