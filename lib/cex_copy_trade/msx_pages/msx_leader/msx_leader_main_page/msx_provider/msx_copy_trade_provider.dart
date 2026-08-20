import 'dart:async';

import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 带单员id
final copyTradeAccountProvider = StateProvider<String?>((ref) {
  return MSXUserInfoManager().userId;
});

/// 带单员头像昵称
final copyTradeAccountNickImgProvider =
    AsyncNotifierProvider<MSXCopyTradeAccountNickImg, MSXNickImgModel?>(
  MSXCopyTradeAccountNickImg.new,
);

class MSXCopyTradeAccountNickImg extends AsyncNotifier<MSXNickImgModel?> {
  @override
  Future<MSXNickImgModel?> build() async {
    final accountId = ref.read(copyTradeAccountProvider);
    if (accountId != null) {
      try {
        final data = await MSXUserCenterRepository().getNickImg(accountId: accountId);
        //     final model = MSXNickImgModel();
        // model.accountId = tryParseToInt(accountId);
        // model.userId = tryParseToInt(accountId);
        // model.nickName = data?.nickName ?? '';
        // if (model.nickName.contains(''))
        // model.headImg = data
        return data;
      } catch (e) {
        return null;
      }
    } else {
      return null;
    }
  }

  void refresh() {
    ref.invalidateSelf();
  }

  void updateData(MSXNickImgModel model) {
    state = AsyncData(model);
  }
}

/// 带单表现
final leaderPerformanceProvider = StateProvider<MSXLeaderPerformance>((ref) {
  return MSXLeaderPerformance();
});

class MSXLeaderPerformance {
  /// 指定时间段
  MSXRecentDays? spotStatsDays;

  /// 交易数据
  MSXLeaderStatsModel? spotStatsModel;

  /// 指定时间段
  MSXRecentDays? futuresStatsDays;

  /// 交易数据
  MSXLeaderStatsModel? futuresStatsModel;
}

/// 邀请码
final inviteCodeProvider = StateProvider<String?>((ref) {
  return null;
});
