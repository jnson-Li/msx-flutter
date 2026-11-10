import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_business_web_host.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

class MSXEnvironmentRestartRequired implements Exception {}

/// 环境切换采用持久化事务：先记录目标，再停止当前进程，启动时重复清理后才读取账号。
/// 失败时保留标记以便下次重试；不清除钱包数据库、Keychain 或全部 MMKV。
class MSXEnvironmentSwitch {
  static const _channel = MethodChannel('msx/environment');
  static final _transaction = MSXEnvironmentSwitchTransaction(
    read: MSXMMKVUtil.getString,
    write: MSXMMKVUtil.setString,
    remove: MSXMMKVUtil.remove,
    sync: () => MSXMMKVUtil.defaultInstance.sync(true),
    clearData: clearEnvironmentData,
    channel: _channel,
  );

  // 只列出经确认的环境业务键。新增缓存必须明确分类，不使用包含 token/wallet 的模糊删除。
  static const cacheKeys = <String>[
    'jc-userinfo',
    'spotMarketConfig',
    'currencyConfig',
    'leverMarketConfig',
    'uFuturesMarketConfig',
    'bFuturesMarketConfig',
    'etfMarketConfig',
    'p2pMarketConfig',
    'currencyConvert',
    'stocksMarketConfig',
    'kLocalAuthOpenKey',
    'kLocalAuthIsOpen',
    'hasFinger',
    'kGesturePasswordValueKey',
    'kRechargeNoMoreList',
  ];

  static Future<Map<String, dynamic>> nativeState() => _transaction.nativeState();

  static Future<void> stage(MSXEnv target) => _transaction.stage(target);

  static Future<void> completeStartup(MSXEnv target) =>
      _transaction.completeStartup(target);

  /// 仅在界面等待且清理已成功后调用，原生再次检查内部包权限。
  static Future<void> terminate() async {
    if (await _channel.invokeMethod<bool>('terminate') != true) {
      throw StateError('Failed to terminate application');
    }
  }

  static Future<void> clearEnvironmentData() async {
    MSXRequest().userInfo = null;
    MSXUserInfoCase().setUserInfoCase = null;
    MSXUserInfoCase().setRiskToken = null;
    for (final key in cacheKeys) {
      if (!MSXMMKVUtil.remove(key)) {
        throw StateError('Environment cache cleanup failed');
      }
    }
    // 原生只删除账号和风控状态，不触及钱包凭据。SDK logout 不使用业务 HTTP。
    if (await _channel.invokeMethod<bool>('clearAccount') != true) {
      throw StateError('Native account cleanup failed');
    }
    await MSXIntercomService.instance
        .clearSession()
        .timeout(const Duration(seconds: 10));
    await CookieManager.instance().deleteAllCookies();
    final storage = WebStorageManager.instance();
    if (Platform.isIOS) {
      final records =
          await storage.fetchDataRecords(dataTypes: WebsiteDataType.values);
      // 仅清理业务站点；独立 DApp 的本地存储可能承载钱包连接信息，不进行全量清空。
      final business = records
          .where((record) => isBusinessWebStorageHost(record.displayName ?? ''))
          .toList();
      if (business.isNotEmpty) {
        await storage.removeDataFor(
            dataTypes: WebsiteDataType.values, dataRecords: business);
      }
    } else if (Platform.isAndroid) {
      final origins = await storage.getOrigins();
      for (final origin in origins) {
        final url = origin.origin;
        final host = url == null ? null : Uri.tryParse(url)?.host;
        if (url != null &&
            host != null &&
            isBusinessWebStorageHost(host)) {
          await storage.deleteOrigin(origin: url);
        }
      }
    }
    MSXMMKVUtil.defaultInstance.sync(true);
  }
}

/// 持久化和原生通道可替换，启动与切换使用同一套事务顺序。
class MSXEnvironmentSwitchTransaction {
  MSXEnvironmentSwitchTransaction({
    required this.read,
    required this.write,
    required this.remove,
    required this.sync,
    required this.clearData,
    required MethodChannel channel,
  }) : _channel = channel;

  final String? Function(String) read;
  final bool Function(String, String) write;
  final bool Function(String) remove;
  final void Function() sync;
  final Future<void> Function() clearData;
  final MethodChannel _channel;
  static const _pendingKey = 'msx_pending_environment_switch';
  static const _activeKey = 'msx_active_environment';
  Map<String, dynamic>? _nativeState;

  Future<Map<String, dynamic>> nativeState() async {
    if (_nativeState != null) return _nativeState!;
    final state = await _channel.invokeMapMethod<String, dynamic>('getState');
    if (state == null ||
        state['processId'] is! String ||
        !MSXEnv.values.any((env) => env.name == state['environment'])) {
      throw StateError('Invalid native environment state');
    }
    return _nativeState = Map<String, dynamic>.from(state);
  }

  Future<void> stage(MSXEnv target) async {
    final state = await nativeState();
    if (state['canSwitch'] != true) {
      throw StateError('Environment switching disabled');
    }
    final pending = jsonEncode({
      'from': jcEnv.name,
      'to': target.name,
      'processId': state['processId'],
      'package': state['package'],
    });
    if (!write(_pendingKey, pending)) {
      throw StateError('Failed to persist environment switch');
    }
    sync();
    // 此后任何失败都不能重新打开业务界面；目标环境在下一进程启动时才生效。
    MSXEnvironmentSwitchGate.suspend();
    final saved = await _channel.invokeMethod<bool>('stage', target.name);
    if (saved != true) throw StateError('Failed to persist native environment');
    await clearData();
  }

  Future<void> completeStartup(MSXEnv target) async {
    final pending = read(_pendingKey);
    final previous =
        read(_activeKey) ?? read('jc_env');
    if (pending != null) {
      final transaction = jsonDecode(pending) as Map<String, dynamic>;
      final state = await nativeState();
      if (transaction['processId'] != state['processId'] &&
          state['canSwitch'] == true &&
          transaction['package'] == state['package'] &&
          transaction['to'] != state['environment']) {
        final targetName = transaction['to'];
        MSXEnvironmentSwitchGate.suspend();
        if (await _channel.invokeMethod<bool>('stage', targetName) != true) {
          throw StateError('Failed to recover native environment');
        }
        throw MSXEnvironmentRestartRequired();
      }
      if (transaction['processId'] == state['processId']) {
        MSXEnvironmentSwitchGate.suspend();
        throw MSXEnvironmentRestartRequired();
      }
    }
    // 清理发生在业务网络、Controller 和用户缓存恢复之前，防止上个进程迟到写回。
    if (pending != null || (previous != null && previous != target.name)) {
      await clearData();
    }
    if (!write('jc_env', target.name) ||
        !write(_activeKey, target.name)) {
      throw StateError('Failed to commit environment');
    }
    if (!remove(_pendingKey)) {
      throw StateError('Failed to finish switch');
    }
    sync();
  }
}
