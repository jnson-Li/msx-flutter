import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_quota_event.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_api/msx_on_chain_quota_api.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_star_repository.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXFavEditListController extends GetxController {
  MSXFavEditListController({
    required this.bizType,
    this.rwaMarket,
    MSXQuotaRepo? quotaRepository,
    MSXRwaSpotStarRepository? rwaSpotStarRepository,
    MSXRwaSpotQuotaRepository? rwaSpotQuotaRepository,
  })  : _injectedQuotaRepository = quotaRepository,
        _injectedRwaSpotStars = rwaSpotStarRepository,
        _injectedRwaSpotQuota = rwaSpotQuotaRepository;

  /// 测试注入的仓库；为空时使用线上默认实现。
  final MSXQuotaRepo? _injectedQuotaRepository;
  final MSXRwaSpotStarRepository? _injectedRwaSpotStars;
  final MSXRwaSpotQuotaRepository? _injectedRwaSpotQuota;

  /// 一级tab类型（all、spot、future、on_chain）。RWA 编辑时只用来决定名称样式。
  final MSXBizType bizType;

  /// 有值时读写对应 RWA 市场的自选。登录走收藏接口，未登录写本地。
  final MSXRwaOptionalMarket? rwaMarket;

  static String tagOf({
    required MSXBizType bizType,
    MSXRwaOptionalMarket? rwaMarket,
  }) {
    if (rwaMarket == MSXRwaOptionalMarket.spot) {
      return 'rwa_spot';
    }
    if (rwaMarket == MSXRwaOptionalMarket.futures) {
      return 'rwa_futures';
    }
    return bizType.value;
  }

  late MSXQuotaRepo _quotaRepository;

  late MSXFuturesQuotaRepo _futuresQuotaRepository;

  RxList<MSXSpotSymbolStar?> symbolList = <MSXSpotSymbolStar?>[].obs;

  /// 首次数据是否仍在加载。加载完成前页面展示骨架屏，避免先闪出“暂无记录”。
  final RxBool isLoading = true.obs;

  /// 是否全部选中
  RxBool isAllSelect = false.obs;

  /// 至少有一个选中
  RxBool atLeastOneSelect = false.obs;

  /// 判断是否全部选中
  bool get _isAllSelect {
    return symbolList.all((element) => element?.isSelect == true);
  }

  /// 判断至少有一个选中了
  bool get _atLeastOneSelect {
    return symbolList.any((element) => element?.isSelect == true);
  }

  @override
  void onInit() {
    super.onInit();

    _quotaRepository = _injectedQuotaRepository ?? MSXQuotaRepo();
    _futuresQuotaRepository = MSXFuturesQuotaRepo();
    _obtainSymbolList();
  }

  /// 获取bizType类型下收藏列表数据
  void _obtainSymbolList() {
    if (rwaMarket != null) {
      _trackLoading(_obtainRwaSymbolList, 'RWA自选编辑加载失败');
      return;
    }
    if (bizType == MSXBizType.spot) {
      _trackLoading(() async {
        final value = await _quotaRepository.obtainOptionalList();
        // 请求返回时页面可能已销毁，销毁后不再写入列表
        if (isClosed) {
          return;
        }
        value?.let((self) => symbolList.addAll(self));
      }, '现货自选编辑加载失败');
    } else if (bizType == MSXBizType.futures) {
      _trackLoading(() async {
        final value = await _futuresQuotaRepository.getOptionalList();
        if (isClosed) {
          return;
        }
        value?.let((self) => symbolList.addAll(self));
      }, '合约自选编辑加载失败');
    } else {
      _trackLoading(() async {
        final value =
            await MSXOnChainQuotaApi.getOptionalQuotaLists({'chain': 'all'});
        if (isClosed) {
          return;
        }
        symbolList.value = value
                ?.map((e) => MSXSpotSymbolStar(
                    symbol: e.symbol,
                    symbolDisplayName: e.symbol,
                    onChainQuotaModel: e))
                .toList() ??
            [];
      }, '链上自选编辑加载失败');
    }
  }

  /// 跟踪首次加载：请求在 try 内创建并执行，同步抛错和异步失败都会被捕获。
  /// 失败时记录日志并落到“暂无记录”，无论成败最后都结束 loading。
  void _trackLoading(Future<void> Function() request, String errorMessage) {
    () async {
      try {
        await request();
      } catch (e, s) {
        logger.e(errorMessage, error: e, stackTrace: s);
      } finally {
        _finishLoading();
      }
    }();
  }

  /// 结束首次加载；控制器已销毁时不再写入状态。
  void _finishLoading() {
    if (isClosed) {
      return;
    }
    isLoading.value = false;
  }

  /// 改变单个选中状态
  void changeSingle({required MSXSpotSymbolStar? bean, required bool value}) {
    bean?.isSelect = value;
    isAllSelect.value = _isAllSelect;
    atLeastOneSelect.value = _atLeastOneSelect;
    symbolList.refresh();
  }

  /// 改变全部
  void changeAll(bool value) {
    for (var element in symbolList) {
      element?.isSelect = value;
    }
    isAllSelect.value = value;
    atLeastOneSelect.value = value;
    symbolList.refresh();
  }

  /// 置顶
  void singleTop({required MSXSpotSymbolStar? bean}) {
    symbolList.remove(bean);
    symbolList.insert(0, bean);
    symbolList.refresh();
    updateFavorite();
  }

  /// 拖拽重排
  void reOrder({required int oldIndex, required int newIndex}) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    symbolList.insert(
      newIndex,
      symbolList.removeAt(oldIndex),
    );
    updateFavorite();
  }

  /// 删除操作
  void deleteData() {
    var list = symbolList.filter((element) {
      return element?.isSelect != true;
    }).toList();
    symbolList.value = list;
    isAllSelect.value = _isAllSelect;
    atLeastOneSelect.value = _atLeastOneSelect;
    symbolList.refresh();
    updateFavorite();
  }

  /// 按本地收藏顺序生成编辑行。现货名称用 AAPL_USDT，合约名称用 NVDA_USDT。
  Future<void> _obtainRwaSymbolList() async {
    final market = rwaMarket!;
    final favoriteSymbols = market == MSXRwaOptionalMarket.spot
        ? await (_injectedRwaSpotStars ?? MSXRwaSpotStarRepository()).symbols()
        : await MSXRwaFuturesStarRepository().symbols();
    final displayNames = <String, String>{};
    if (market == MSXRwaOptionalMarket.spot) {
      final catalog =
          await (_injectedRwaSpotQuota ?? MSXRwaSpotQuotaRepository())
              .getSymbols(plateId: MSXRwaSpotPlateId.all);
      for (final item in catalog) {
        final symbol = item.symbol;
        if (symbol == null || symbol.isEmpty) {
          continue;
        }
        displayNames[symbol] =
            '${item.baseCurrencyDisplayName ?? ''}_${item.quoteCurrency?.toUpperCase() ?? ''}';
      }
    } else {
      final catalog = await MSXRwaFuturesQuotaRepository()
          .getSymbols(plateId: msxRwaFuturesAllPlateId);
      for (final item in catalog) {
        final symbol = item.symbol;
        if (symbol == null || symbol.isEmpty) {
          continue;
        }
        displayNames[symbol] = symbol.toUpperCase();
      }
    }
    if (isClosed) {
      return;
    }
    symbolList.value = [
      for (final symbol in favoriteSymbols)
        if (displayNames.containsKey(symbol))
          MSXSpotSymbolStar(
            symbol: symbol,
            symbolDisplayName: displayNames[symbol],
            contractType:
                market == MSXRwaOptionalMarket.futures ? 'PERPETUAL' : null,
          ),
    ];
  }

  /// 更新行情数据
  void updateFavorite() {
    if (rwaMarket != null) {
      final symbols = symbolList
          .map((item) => item?.symbol ?? '')
          .where((symbol) => symbol.isNotEmpty)
          .toList();
      if (rwaMarket == MSXRwaOptionalMarket.spot) {
        MSXRwaSpotStarRepository().replace(symbols).then((_) {
          eventBus.fire(
            MSXCollectEvent(page: MSXRwaSpotStarRepository.eventPage),
          );
        }).catchError((Object e, StackTrace s) {
          logger.e('RWA现货自选编辑保存失败', error: e, stackTrace: s);
        });
        return;
      }
      MSXRwaFuturesStarRepository().replace(symbols).then((_) {
        eventBus.fire(
          MSXCollectEvent(page: MSXRwaFuturesStarRepository.eventPage),
        );
      }).catchError((Object e, StackTrace s) {
        logger.e('RWA合约自选编辑保存失败', error: e, stackTrace: s);
      });
      return;
    }
    final spotList = bizType == MSXBizType.spot ? symbolList : null;
    final futureList = bizType == MSXBizType.futures ? symbolList : null;
    final onChainList = bizType == MSXBizType.onChain ? symbolList : null;
    _quotaRepository
        .updateOptionalLists(spotList, futureList, onChainList)
        .then((value) {
      eventBus.fire(MSXQuotaEvent());
    });
  }
}
