import 'package:flutter/src/widgets/framework.dart';
import 'package:msx/msx_common/msx_app_version_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version.dart';
import 'package:get/get.dart';
import 'dart:io';

import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';

/// 首页版本检测服务
class MSXHomeVersionService extends GetxService {
  /// 是否正在审核中
  final RxBool isAuditing = false.obs;
  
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
    } catch (e, stackTrace) {
    }
  }

  /// 检查是否为审核版本
  bool get isAuditVersion => isAuditing.value;

  /// 根据审核状态过滤数据
  List<T> filterDataForAudit<T>(List<T> data, {
    required bool Function(T item) shouldFilter,
    List<T> Function(List<T> items)? customFilter,
  }) {
    if (!isAuditing.value) {
      return data;
    }
    
    if (customFilter != null) {
      return customFilter(data);
    }
    
    return data.where((item) => !shouldFilter(item)).toList();
  }

  /// 检查iOS审核状态并过滤数据
  List<T> filterDataForIOSAudit<T>(List<T> data, {
    required bool Function(T item) shouldFilter,
  }) {
    if (Platform.isIOS && isAuditing.value) {
      return data.where((item) => !shouldFilter(item)).toList();
    }
    return data;
  }

}
