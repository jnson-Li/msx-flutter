import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';

/// 详情页的加载状态。
enum MSXCorporateActionDetailLoadKind {
  /// 加载中且还没有可展示的数据
  loading,

  /// 已有数据可展示（列表传入的数据，或接口返回的数据）
  ready,

  /// 记录不存在或不属于当前用户（`CA_001`），且没有可展示的数据
  notFound,

  /// 加载失败且没有可展示的数据，可重试
  failed,
}

/// 公司行动详情页状态。页面级对象，随页面创建、页面销毁时释放。
///
/// 进入页面时若列表已传入记录，先用它展示，同时请求 C-2 详情刷新；
/// 刷新失败时保留已有数据，不把页面变成错误态。没有传入记录时（外部入口）
/// 只靠接口，加载中显示加载态，失败可重试。
/// 每次请求带序号，旧请求晚于新请求返回时丢弃，页面销毁后不再更新。
class MSXCorporateActionDetailController extends ChangeNotifier {
  MSXCorporateActionDetailController({
    required this.recordId,
    MSXCorporateActionItem? initial,
    MSXCorporateActionRepository? repository,
  })  : _item = initial,
        _repository = repository ?? MSXCorporateActionRepository(),
        // 页面在首帧后才调用 load()，列表记录没有详情时首帧就按请求中处理，避免闪一帧「-」
        _requesting = initial != null && initial.detail == null,
        _kind = initial == null
            ? MSXCorporateActionDetailLoadKind.loading
            : MSXCorporateActionDetailLoadKind.ready;

  /// 记录 id
  final String recordId;
  final MSXCorporateActionRepository _repository;

  MSXCorporateActionItem? _item;
  MSXCorporateActionDetailLoadKind _kind;
  int _requestId = 0;
  bool _disposed = false;
  bool _requesting;

  /// 详情请求是否在途。
  bool get requesting => _requesting;

  /// 页面是否应展示详情字段骨架：详情请求在途，且当前记录还没有详情字段。
  /// 列表传入的记录没有详情字段，进入页面后到接口返回前不应显示一排「-」。
  bool get showDetailSkeleton =>
      _requesting && (_item == null || _item!.detail == null);

  /// 当前展示的记录；没有数据时为 null
  MSXCorporateActionItem? get item => _item;
  MSXCorporateActionDetailLoadKind get kind => _kind;

  /// 请求详情。已有数据时静默刷新，没有数据时展示加载态。
  Future<void> load() async {
    final id = ++_requestId;
    _requesting = true;
    if (_item == null) {
      _set(kind: MSXCorporateActionDetailLoadKind.loading);
    } else {
      // 已有列表记录：保持展示，只通知页面把详情字段切成骨架
      notifyListeners();
    }
    try {
      final result = await _repository.getRecordDetail(recordId);
      if (_disposed || id != _requestId) return;
      _requesting = false;
      // 响应无法识别：没有旧数据时进入失败态，有旧数据时保留
      if (result == null) {
        if (_item == null) {
          _set(kind: MSXCorporateActionDetailLoadKind.failed);
        } else {
          // 保留旧数据，同时结束骨架
          notifyListeners();
        }
        return;
      }
      _set(item: result, kind: MSXCorporateActionDetailLoadKind.ready);
    } catch (error) {
      if (_disposed || id != _requestId) return;
      _requesting = false;
      final notFound = error is MSXJCBizError && error.message == 'CA_001';
      logger.w('公司行动详情加载失败 异常类型: ${error.runtimeType}');
      // 记录不存在：即使有列表数据也以服务端为准，不再展示已不存在的记录
      if (notFound) {
        _item = null;
        _set(kind: MSXCorporateActionDetailLoadKind.notFound);
        return;
      }
      if (_item == null) {
        _set(kind: MSXCorporateActionDetailLoadKind.failed);
      } else {
        // 刷新失败保留列表数据，同时结束骨架
        notifyListeners();
      }
    }
  }

  void _set({
    MSXCorporateActionItem? item,
    required MSXCorporateActionDetailLoadKind kind,
  }) {
    if (item != null) _item = item;
    _kind = kind;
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
