import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';

import 'package:msx/main.dart';

// 开通合约 provider
final openFutureProvider = NotifierProvider<MSXOpenFutureNotifier, MSX_OpenFutureState>(MSXOpenFutureNotifier.new);

extension MSXKlineMarketTypeOpenFuture on MSXKlineMarketType {
  // 是否已开通合约
  bool? get isOpenFuture {
    final s = kGlobalRef.read(openFutureProvider);
    return isDemoFutures() ? s.simIsOpen : s.isOpen;
  }
  // 暂不开通合约
  bool get isRefuseOpenFuture {
    final s = kGlobalRef.read(openFutureProvider);
    return isDemoFutures() ? s.simIsRefuseOpen : s.isRefuseOpen;
  }
  // 更新是否开通合约
  void setIsOpenFuture(bool value) {
    kGlobalRef.read(openFutureProvider.notifier)._updateIsOpen(coinType: this, isOpen: value);
  }
  // 更新暂不开通合约
  void setIsRefuseOpenFuture(bool value) {
    kGlobalRef.read(openFutureProvider.notifier)._updateIsRefuseOpen(coinType: this, isRefuse: value);
  }
}

/* 暂不开通合约
  1. 下拉刷新时, 重置暂未开通合约状态为false
  2. 用户退出登录时, 重置暂未开通合约状态为false
 */
class MSX_OpenFutureState {
  // 合约实盘是否开通
  final bool? isOpen;
  // 合约模拟盘是否开通
  final bool? simIsOpen;

  // 合约实盘暂不开通
  final bool isRefuseOpen;
  // 合约模拟盘暂不开通
  final bool simIsRefuseOpen;
  
  MSX_OpenFutureState({
    this.isOpen,
    required this.isRefuseOpen,
    this.simIsOpen,
    required this.simIsRefuseOpen,
  });


  MSX_OpenFutureState copyWith({
    bool? isOpen,
    bool? isRefuseOpen,
    bool? simIsOpen,
    bool? simIsRefuseOpen,
  }) {
    return MSX_OpenFutureState(
      isOpen: isOpen ?? this.isOpen,
      isRefuseOpen: isRefuseOpen ?? this.isRefuseOpen,
      simIsOpen: simIsOpen ?? this.simIsOpen,
      simIsRefuseOpen: simIsRefuseOpen ?? this.simIsRefuseOpen,
    );
  }
}

class MSXOpenFutureNotifier extends Notifier<MSX_OpenFutureState> {
  @override
  MSX_OpenFutureState build() {
    return MSX_OpenFutureState(
      isOpen: null,
      isRefuseOpen: false,
      simIsOpen: null,
      simIsRefuseOpen: false,
    );
  }

  // 更新是否开通合约
  void _updateIsOpen({
    required MSXKlineMarketType coinType,
    required bool? isOpen,
  }) {
    if (coinType.isDemoFutures()) {
      state = state.copyWith(simIsOpen: isOpen);
    } else {
      state = state.copyWith(isOpen: isOpen);
    }
  }

  // 更新是否暂不开通合约
  void _updateIsRefuseOpen({
    required MSXKlineMarketType coinType,
    required bool isRefuse,
  }) {
    if (coinType.isDemoFutures()) {
      state = state.copyWith(simIsRefuseOpen: isRefuse);
    } else {
      state = state.copyWith(isRefuseOpen: isRefuse);
    }
  }
}
