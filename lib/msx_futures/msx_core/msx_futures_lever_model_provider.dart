import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';

final leverModelProvider = NotifierProvider<MSXFuturesLeverModelNotifier, MSXJCLeverageMode>(MSXFuturesLeverModelNotifier.new);

class MSXFuturesLeverModelNotifier extends Notifier<MSXJCLeverageMode> {
  MSXJCLeverageMode? _cacheModel;
  MSXJCLeverageMode? _cacheSimModel;
  @override
  MSXJCLeverageMode build() {
    return MSXJCLeverageMode.fromJson({});
  }

  void clearData() {
    _cacheModel = null;
    _cacheSimModel = null;
    state = MSXJCLeverageMode.fromJson({});
  }

  void getLeverageMode() {
    final coinType = ref.read(visibleMarketTypeProvider);
    final model = coinType.isDemoFutures() ? _cacheSimModel : _cacheModel;
    Future(() {
      state = model ?? MSXJCLeverageMode.fromJson({});
    });
    MSXFuturesRepository(type: coinType).getLeverageMode().then((value) {
      if (ref.read(visibleMarketTypeProvider) != coinType) {
        return;
      }
      if (value != null) {
        state = value;
        if (coinType.isDemoFutures()) {
          _cacheSimModel = value;
        } else {
          _cacheModel = value;
        }
      }
    }).onError((error, stackTrace) {
      if (ref.read(visibleMarketTypeProvider) != coinType) {
        return;
      }
      if (error is MSXJCBizError && error.code == "contract_not_open") {
        state = MSXJCLeverageMode.fromJson({});
      }
    });
  }

  // Future<MSXJCLeverageMode> _fetchData(MSXKlineMarketType coinType) async {
    
  // }

  void updateWsData(MSXJCLeverageMode data) {
    state = data;
  }
}
