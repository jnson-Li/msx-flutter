import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

/// AB 开关管理类
class MSXABSwitchManager {
  static final MSXABSwitchManager _instance = MSXABSwitchManager._internal();

  factory MSXABSwitchManager() => _instance;

  MSXABSwitchManager._internal();

  final String _tag = 'MSXABSwitchManager';

  MSXABSwitchModel? _abSwitchModel;

  MSXABSwitchModel? get abSwitch {
      return _abSwitchModel;
  }

  /// 从服务器获取 AB 开关配置
  Future<void> fetchABSwitch() async {
    try {
      final response = await MSXRequest().get(
        path: '/ex/user/user/feedback/switch',
      );
      
      if (response != null && response is Map<String, dynamic>) {
        final model = MSXABSwitchModel.fromJson(response);
        _abSwitchModel = model;

      }
    } catch (e) {
    }
  }

  Future<MSXABSwitchModel?> getABSwitch() async {
    if (_abSwitchModel != null) {
      return _abSwitchModel!;
    }

    await fetchABSwitch();
    return _abSwitchModel;
  }

  void clear() {
    _abSwitchModel = null;
  }
}


class MSXABSwitchModel {
  /// 是否开启 Google Play  评分弹窗
  final bool rateGoogleAppStore;

  /// 是否开启 Apple App Store 评分弹窗
  final bool rateAppleAppStore;

  MSXABSwitchModel({
    this.rateGoogleAppStore = false,
    this.rateAppleAppStore = false,
  });

  factory MSXABSwitchModel.fromJson(Map<String, dynamic> json) {
    return MSXABSwitchModel(
      rateGoogleAppStore: json['rateGoogleAppStore'] as bool? ?? false,
      rateAppleAppStore: json['rateAppleAppStore'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rateGoogleAppStore': rateGoogleAppStore,
      'rateAppleAppStore': rateAppleAppStore,
    };
  }
}