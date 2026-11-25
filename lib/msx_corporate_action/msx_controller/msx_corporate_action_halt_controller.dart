import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_halt_status.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 单个标的的公司行动停牌状态，供 RWA 现货详情等页面使用。
///
/// 请求 C-4 公开接口，不依赖登录态。只在 [load] 里请求，不在 build 中请求；
/// 每次请求带序号，旧请求晚于新请求返回时丢弃，页面销毁后不再写入状态。
/// 请求失败时按「未停牌」处理且保留上一次的结果：状态接口只补充提醒，
/// 不能因为它失败而误禁用交易，真实停牌仍以行情状态为准。
class MSXCorporateActionHaltController extends ChangeNotifier {
  MSXCorporateActionHaltController({MSXCorporateActionRepository? repository})
      : _repository = repository ?? MSXCorporateActionRepository();

  final MSXCorporateActionRepository _repository;

  Map<String, MSXCorporateActionHaltStatus> _statuses = const {};
  int _requestId = 0;
  bool _disposed = false;

  /// 当前最近一次成功加载的状态，key 为小写交易对名
  Map<String, MSXCorporateActionHaltStatus> get statuses => _statuses;

  /// 某个交易对的状态；没有数据时按「没有公司行动」处理
  MSXCorporateActionHaltStatus statusOf(String? symbol) {
    final key = symbol?.trim().toLowerCase() ?? '';
    return _statuses[key] ?? MSXCorporateActionHaltStatus.none;
  }

  /// 任意一个交易对停牌即视为停牌
  bool isHalted(Iterable<String?> symbols) =>
      symbols.any((symbol) => statusOf(symbol).halted);

  /// 第一个需要展示横幅的交易对文案，没有时返回 null
  String? bannerTextOf(Iterable<String?> symbols) {
    for (final symbol in symbols) {
      final status = statusOf(symbol);
      if (status.showsBanner) return status.bannerText;
    }
    return null;
  }

  /// 请求并更新状态。C-4 只接受一个交易对，[symbol] 为空时清空状态，不发请求。
  Future<void> load(String? symbol) async {
    final id = ++_requestId;
    final target = symbol?.trim() ?? '';
    if (target.isEmpty) {
      _update(const {});
      return;
    }
    try {
      final result = await _repository.getHaltStatus(target);
      if (_disposed || id != _requestId) return;
      _update(result);
    } catch (error) {
      if (_disposed || id != _requestId) return;
      // 保留上一次状态：提醒接口失败不应清掉已展示的横幅，也不应误禁用交易
      logger.w('公司行动状态加载失败 异常类型: ${error.runtimeType}');
    }
  }

  void _update(Map<String, MSXCorporateActionHaltStatus> value) {
    _statuses = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // 让在途请求返回后被丢弃
    _requestId++;
    super.dispose();
  }
}
