import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_model.dart';
import 'package:msx/msx_fee_deduction/msx_fee_deduction_repository.dart';
import 'package:uuid/uuid.dart';

class _PreferenceOperation {
  _PreferenceOperation(this.target, this.overview, this.body, this.key);
  final MSXFeeDeductionTarget target;
  final MSXFeeDeductionOverview overview;
  final Map<String, dynamic> body;
  final String key;
  bool running = false;
}

/// 页面持有的低频设置状态；面板与确认弹窗共享，不承载行情或其他交易状态。
class MSXFeeDeductionController extends ChangeNotifier {
  MSXFeeDeductionController({
    required MSXFeeDeductionSource source,
    required String? Function() accountIdentity,
    String Function()? newKey,
  })  : _source = source,
        _accountIdentity = accountIdentity,
        _newKey = newKey ?? const Uuid().v4;

  final MSXFeeDeductionSource _source;
  final String? Function() _accountIdentity;
  final String Function() _newKey;
  final Map<String, _PreferenceOperation> _pending = {};
  MSXFeeDeductionTarget? _target;
  String? _identity;
  MSXFeeDeductionOverview? overview;
  MSXFeeDeductionIssue? loadIssue;
  bool loading = false;
  bool _lineStatusInvalidated = false;
  bool _overviewResolved = false;
  MSXFeeDeductionOverview? _preview;
  int _generation = 0;
  bool _disposed = false;

  String? get contextKey => _identity == null || _target == null
      ? null
      : '$_identity:${_target!.key}';

  /// 标题优先沿用当前市场配置，缺省时按现货和合约各自的页面规则格式化。
  String get displaySymbol {
    final target = _target;
    if (target == null) return '--';
    final name = target.displayName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final symbol = target.symbol.trim();
    if (symbol.isEmpty) return '--';
    return symbol.replaceAll('_', target.isFutures ? '' : '/').toUpperCase();
  }

  bool get currentAccount =>
      _identity != null && _identity == _accountIdentity();
  bool get waitingForInitialOverview =>
      currentAccount && loading && !_overviewResolved;

  bool get visible => currentAccount && overview?.lineEnabled == true;
  bool get saving => _pending[contextKey]?.running == true;
  bool get retryPending => _pending.containsKey(contextKey);
  bool get canInteract => visible && !loading && !saving && _preview == null;

  // 预览期间延后同币对的后台刷新，避免关闭弹窗触发 active 后使刚确认的快照失效。
  bool beginPreview(MSXFeeDeductionOverview expected) {
    if (!canInteract || overview != expected) return false;
    _preview = expected;
    _changed();
    return true;
  }

  void endPreview(MSXFeeDeductionOverview expected) {
    if (_preview != expected) return;
    _preview = null;
    _changed();
    unawaited(_refreshInvalidatedLineStatus());
  }

  /// 公共推送只有产品线的配置变化。丢弃旧快照，重新读取当前账户的概览。
  Future<void> invalidateLineStatus(String? productLine) async {
    final target = _target;
    if (_disposed || _lineStatusInvalidated || !currentAccount ||
        target == null || !target.isFutures ||
        (productLine != null && productLine != target.productLine)) {
      return;
    }
    _lineStatusInvalidated = true;
    overview = null;
    _changed();
    await _refreshInvalidatedLineStatus();
  }

  Future<void> _refreshInvalidatedLineStatus() async {
    if (_lineStatusInvalidated && currentAccount) await load(_target);
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  // 切币解析期间停止展示和保存旧标的，但不丢失同账户未确认的幂等操作。
  void detach() {
    _preview = null;
    _lineStatusInvalidated = false;
    _generation++;
    _target = null;
    overview = null;
    _overviewResolved = false;
    loading = false;
    _changed();
  }

  void clear() {
    _preview = null;
    _lineStatusInvalidated = false;
    _generation++;
    _pending.clear();
    _target = null;
    _identity = null;
    overview = null;
    loadIssue = null;
    _overviewResolved = false;
    loading = false;
    _changed();
  }

  /// 切币立即隐藏旧数据；同账户尚未确认的保存保留原请求，回来后仍能同键重试。
  Future<void> load(MSXFeeDeductionTarget? target) async {
    if (_disposed) return;
    final identity = _accountIdentity();
    if (identity == null || target == null || !target.isValid) {
      clear();
      return;
    }
    if (_identity != identity) _pending.clear();
    final same = _identity == identity && _target?.key == target.key;
    if (same && (loading || saving || _preview != null)) return;
    _lineStatusInvalidated = false;
    final generation = ++_generation;
    _identity = identity;
    _target = target;
    if (!same) {
      _overviewResolved = false;
      overview = null;
      _preview = null;
    }
    loadIssue = null;
    final operation = _pending[contextKey];
    if (operation != null && (operation.running || !target.isFutures)) {
      if (target.isFutures) {
        _lineStatusInvalidated = true;
      } else {
        overview = operation.overview;
        _overviewResolved = true;
      }
      loading = false;
      _changed();
      return;
    }
    loading = true;
    _changed();
    try {
      final result = await _source.overview(target);
      if (!_accepts(generation, identity) || _lineStatusInvalidated) return;
      if (!target.accepts(result)) {
        throw const FormatException('Fee overview target mismatch');
      }
      overview = result;
    } catch (error) {
      if (!_accepts(generation, identity) || _lineStatusInvalidated) return;
      overview = null;
      loadIssue = MSXFeeDeductionIssue.unavailable;
      debugPrint('Fee deduction overview failed: ${error.runtimeType}');
    } finally {
      if (_accepts(generation, identity)) {
        loading = false;
        if (_lineStatusInvalidated) {
          // 已丢弃的响应不能结束首次加载；直接补读，避免表单短暂解除占位。
          unawaited(_refreshInvalidatedLineStatus());
        } else {
          _overviewResolved = true;
          _changed();
        }
      }
    }
  }

  bool _accepts(int generation, String identity) =>
      !_disposed &&
      generation == _generation &&
      identity == _identity &&
      identity == _accountIdentity();

  /// 保存成功才改变开关；超时保留完整操作，重复点击不会生成不同请求覆盖未知结果。
  Future<MSXFeeDeductionIssue?> save({
    required MSXFeeDeductionOverview expected,
    required bool enabled,
  }) async {
    if (!canInteract || _target == null || overview != expected) {
      return MSXFeeDeductionIssue.unavailable;
    }
    final key = contextKey!;
    final identity = _identity!;
    var operation = _pending[key];
    if (operation == null) {
      operation = _PreferenceOperation(
          _target!,
          expected,
          Map<String, dynamic>.unmodifiable({
            'productLine': expected.productLine,
            'enabled': enabled,
            'expectedVersion': expected.version,
          }),
          _newKey());
      _pending[key] = operation;
    }
    operation.running = true;
    _changed();
    try {
      final result =
          await _source.save(operation.target, operation.body, operation.key);
      if (result.productLine != operation.target.productLine ||
          result.enabled != operation.body['enabled']) {
        throw const FormatException('Fee acceptance target mismatch');
      }
      // 退出后即使同一账号重新登录，旧操作也不能删除新会话的待确认请求。
      if (_disposed ||
          _pending[key] != operation ||
          _accountIdentity() != identity) {
        return MSXFeeDeductionIssue.unavailable;
      }
      _pending.remove(key);
      if (contextKey != key) {
        return MSXFeeDeductionIssue.unavailable;
      }
      if (!_lineStatusInvalidated) {
        overview = overview?.saved(result);
      }
      return null;
    } on MSXJCBizError catch (error) {
      if (_disposed ||
          _pending[key] != operation ||
          _accountIdentity() != identity) {
        return MSXFeeDeductionIssue.unavailable;
      }
      _pending.remove(key);
      final issue = _businessIssue(error);
      if (!_disposed &&
          _accountIdentity() == identity &&
          contextKey == key &&
          issue == MSXFeeDeductionIssue.conflict) {
        await load(_target);
      }
      return issue;
    } catch (error) {
      // 非业务拒绝无法证明写入未发生，保留相同幂等键和请求体，直到重试确认。
      debugPrint('Fee deduction save uncertain: ${error.runtimeType}');
      return MSXFeeDeductionIssue.unknown;
    } finally {
      operation.running = false;
      _changed();
      unawaited(_refreshInvalidatedLineStatus());
    }
  }

  MSXFeeDeductionIssue _businessIssue(MSXJCBizError error) {
    final code = error.mc.toLowerCase();
    if (code.contains('version_conflict')) return MSXFeeDeductionIssue.conflict;
    if (code.contains('balance_unavailable')) {
      return MSXFeeDeductionIssue.balanceUnavailable;
    }
    if (code.contains('insufficient')) return MSXFeeDeductionIssue.insufficient;
    if (code.contains('not_fee_only')) return MSXFeeDeductionIssue.invalidAsset;
    return MSXFeeDeductionIssue.unavailable;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _pending.clear();
    super.dispose();
  }
}
