import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_app_version_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version.dart';
import 'package:get/get.dart';

import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';

/// 首页版本检测服务
class MSXHomeVersionService extends GetxService {
  /// iOS 固定按审核中展示，初始化期间也不暴露审核完成状态。
  final RxBool isAuditing = Platform.isIOS.obs;
  
  /// 当前版本信息
  final RxString currentVersion = ''.obs;
  
  /// 是否需要更新
  final RxBool needsUpdate = false.obs;

  @override
  void onInit() {
    super.onInit();
    _checkVersion();
  }

  /// 检查版本信息
  Future<void> _checkVersion() async {
    try {
      // 检查审核状态
      final auditing = await MSXAppVersionManager().isAuditing;
      isAuditing.value = auditing;
      
      // 检查版本更新
      MSXAppVersionManager().checkAudit();
      
      logger.d('MSXHomeVersionService: 版本检查完成，审核状态: $auditing');
    } catch (e) {
      logger.e('MSXHomeVersionService: 版本检查失败: $e');
    }
  }

  /// 检查应用版本更新
  Future<void> checkAppVersion(BuildContext context) async {
    try {
      // 使用MSXCheckVersionUtils检查版本
      await MSXCheckVersionUtils().checkVersion(context, MSXCheckVersionType.home);
    } catch (e) {
      logger.e('MSXHomeVersionService: 检查应用更新失败：${e.runtimeType}');
    }
  }

  /// 固定的平台规则不受缓存、远端响应或 Rx 状态写入影响。
  bool get isAuditVersion => Platform.isIOS;

  /// iOS 所有版本执行原审核中过滤规则，Android 保持原数据。
  List<T> filterDataForAudit<T>(List<T> data, {
    required bool Function(T item) shouldFilter,
    List<T> Function(List<T> items)? customFilter,
  }) {
    if (!isAuditVersion) return data;
    if (customFilter != null) return customFilter(data);
    return data.where((item) => !shouldFilter(item)).toList();
  }

  /// iOS 固定执行过滤，不再由动态审核状态切换。
  List<T> filterDataForIOSAudit<T>(List<T> data, {
    required bool Function(T item) shouldFilter,
  }) {
    if (!isAuditVersion) return data;
    return data.where((item) => !shouldFilter(item)).toList();
  }

}
