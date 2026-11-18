import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_guide_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_record_page.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_detail_sheet.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_bar.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_list_widget.dart';
import 'package:msx/msx_coupon_center/msx_widget/msx_coupon_filter_sheet.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_request_gate.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

// ──────────────────────────────────────────────
// 卡券中心主页（对应 RN 的 CardCenter）
// ──────────────────────────────────────────────

/// 卡券中心主页：
/// - AppBar（右侧含记录入口和说明入口）
/// - 类型 + 状态双筛选栏
/// - 卡券列表（分页、骨架屏、空态）
/// - 详情 BottomSheet
/// - 筛选 BottomSheet（类型 / 状态）
class MSXCouponCenterPage extends StatefulWidget {
  const MSXCouponCenterPage({super.key, this.repository});

  final MSXCouponCenterRepository? repository;

  @override
  State<MSXCouponCenterPage> createState() => _MSXCouponCenterPageState();
}

class _MSXCouponCenterPageState extends State<MSXCouponCenterPage> {
  late final _repository = widget.repository ?? MSXCouponCenterRepository();

  // ── 筛选状态 ──────────────────────────────────
  String _selectedTypeKey = 'all';
  String _selectedStatusKey = 'all';

  /// 当前打开的 Sheet 类型：'type' / 'status' / null
  String? _activeSheet;

  // ── 列表状态 ──────────────────────────────────
  bool _initialLoading = true;
  List<MSXCouponModel> _coupons = [];
  int _pageIndex = 0;
  bool _hasMore = true;

  final MSXCouponCenterRequestGate _requestGate = MSXCouponCenterRequestGate();

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  // ── 激活防抖 ──────────────────────────────────
  /// 正在激活中的 rewardId，防止重复点击激活同一张卡券
  String? _activatingRewardId;

  @override
  void initState() {
    super.initState();
    _loadData(refresh: true);
  }

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
  }

  // ── 筛选选项定义 ─────────────────────────────

  List<MSXCouponFilterOption> _typeOptions(BuildContext context) => [
        MSXCouponFilterOption(
            key: 'all', label: context.l10n().coupon_center_type_all),
        MSXCouponFilterOption(
            key: 'spot_fee', label: context.l10n().coupon_center_type_spot_fee),
        MSXCouponFilterOption(
            key: 'contract_fee',
            label: context.l10n().coupon_center_type_contract_fee),
        MSXCouponFilterOption(
            key: 'contract_trial',
            label: context.l10n().coupon_center_type_contract_trial),
      ];

  List<MSXCouponFilterOption> _statusOptions(BuildContext context) => [
        MSXCouponFilterOption(
            key: 'all', label: context.l10n().coupon_center_status_all),
        MSXCouponFilterOption(
            key: 'to_activate',
            label: context.l10n().coupon_center_filter_status_to_activate),
        MSXCouponFilterOption(
            key: 'activated',
            label: context.l10n().coupon_center_status_activated),
        MSXCouponFilterOption(
            key: 'expired', label: context.l10n().coupon_center_status_expired),
      ];

  // ── 筛选 key → API value 映射 ─────────────────

  static const _typeKeyToValue = {
    'all': 0,
    'spot_fee': 1,
    'contract_fee': 2,
    'contract_trial': 3,
  };

  static const _statusKeyToValue = {
    'all': 0,
    'to_activate': 2,
    'activated': 3,
    'expired': 4,
  };

  // ── 数据加载 ──────────────────────────────────

  Future<void> _loadData({required bool refresh}) async {
    final pageIndex = refresh ? 0 : _pageIndex + 1;
    final requestSerial = _requestGate.beginRequest(isRefresh: refresh);
    if (requestSerial == null) return;
    final couponType = _typeKeyToValue[_selectedTypeKey] ?? 0;
    final status = _statusKeyToValue[_selectedStatusKey] ?? 0;

    try {
      final result = await _repository.getCouponList(
        couponType: couponType,
        status: status,
        pageIndex: pageIndex,
        pageSize: 10,
      );

      if (!mounted || !_requestGate.isCurrent(requestSerial)) return;

      final newItems = result?.list ?? [];
      final hasMore = result?.hasMore ?? false;

      setState(() {
        if (refresh) {
          _coupons = newItems;
        } else {
          _coupons = [..._coupons, ...newItems];
        }
        _pageIndex = pageIndex;
        _hasMore = hasMore;
        _initialLoading = false;
      });

      if (refresh) {
        _refreshController.refreshCompleted(resetFooterState: hasMore);
      } else {
        if (hasMore) {
          _refreshController.loadComplete();
        } else {
          _refreshController.loadNoData();
        }
      }
    } catch (error) {
      debugPrint('[CouponCenter] list request failed: ${error.runtimeType}');
      if (!mounted || !_requestGate.isCurrent(requestSerial)) return;
      setState(() => _initialLoading = false);
      if (refresh) {
        _refreshController.refreshFailed();
      } else {
        _refreshController.loadFailed();
      }
    } finally {
      _requestGate.completeRequest(requestSerial);
    }
  }

  void _onRefresh() => _loadData(refresh: true);
  void _onLoading() => _loadData(refresh: false);

  // ── 操作：激活 / 去使用 ───────────────────────

  Future<void> _handlePressAction(MSXCouponModel item) async {
    // 已在使用状态：跳转合约页
    if (item.status == MSXCouponStatus.usable) {
      _navigateToContract();
      return;
    }

    // 待激活状态：调用激活接口
    if (item.status != MSXCouponStatus.toActivate) return;

    final rewardId = item.rewardId;
    if (rewardId == null || _activatingRewardId == rewardId) return;

    _activatingRewardId = rewardId;
    try {
      final success =
          await _repository.activateCoupon(rewardId);
      if (!mounted) return;

      if (success) {
        XCMToast.success(context.l10n().coupon_activation_success);
        // 激活成功：刷新列表
        await _loadData(refresh: true);
      } else {
        XCMToast.error(context.l10n().coupon_activation_failed);
      }
    } catch (error) {
      debugPrint('[CouponCenter] activation failed: ${error.runtimeType}');
      if (mounted) {
        XCMToast.error(context.l10n().coupon_activation_failed);
      }
    } finally {
      _activatingRewardId = null;
    }
  }

  /// 去使用：RN 对应 navigate to ContractPage mode=rwaContract。
  /// 当前版本尚无 RWA 合约页与 /contract/rwa 路由，按产品约定以 toast 提示代替跳转。
  void _navigateToContract() {
    XCMToast.warning(context.l10n().coupon_center_use_coming_soon);
  }

  // ── 筛选 Sheet ────────────────────────────────

  void _openTypeSheet() {
    setState(() => _activeSheet = 'type');
    showMSXCouponFilterSheet(
      context: context,
      title: context.l10n().coupon_center_filter_type_title,
      options: _typeOptions(context),
      selectedKey: _selectedTypeKey,
      onSelect: (key) {
        setState(() {
          _selectedTypeKey = key;
          _activeSheet = null;
          _initialLoading = true;
        });
        _loadData(refresh: true);
      },
    ).then((_) {
      if (mounted && _activeSheet == 'type') {
        setState(() => _activeSheet = null);
      }
    });
  }

  void _openStatusSheet() {
    setState(() => _activeSheet = 'status');
    showMSXCouponFilterSheet(
      context: context,
      title: context.l10n().coupon_center_filter_status_title,
      options: _statusOptions(context),
      selectedKey: _selectedStatusKey,
      onSelect: (key) {
        setState(() {
          _selectedStatusKey = key;
          _activeSheet = null;
          _initialLoading = true;
        });
        _loadData(refresh: true);
      },
    ).then((_) {
      if (mounted && _activeSheet == 'status') {
        setState(() => _activeSheet = null);
      }
    });
  }

  // ── 详情 Sheet ────────────────────────────────

  void _handlePressInfo(MSXCouponModel item) {
    showMSXCouponDetailSheet(context: context, coupon: item);
  }

  // ── 辅助：解析当前筛选标签 ────────────────────

  String _resolveTypeLabel() {
    final options = _typeOptions(context);
    return options.where((o) => o.key == _selectedTypeKey).firstOrNull?.label ??
        options.first.label;
  }

  String _resolveStatusLabel() {
    final options = _statusOptions(context);
    return options
            .where((o) => o.key == _selectedStatusKey)
            .firstOrNull
            ?.label ??
        options.first.label;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().coupon_center_title,
        actions: [
          // 记录页入口
          InkWell(
            onTap: () => Navigator.of(context).push(
              MSXPerformancePageRoute(
                  builder: (_) => const MSXCouponCenterRecordPage()),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxCouponCenterRecord,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
          // 说明页入口
          InkWell(
            onTap: () => Navigator.of(context).push(
              MSXPerformancePageRoute(
                  builder: (_) => const MSXCouponCenterGuidePage()),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxCouponCenterHelp,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // 筛选栏：类型 + 状态双按钮
          MSXCouponFilterBar(
            variant: 'center',
            typeLabel: _resolveTypeLabel(),
            statusLabel: _resolveStatusLabel(),
            activeSheet: _activeSheet,
            onPressType: _openTypeSheet,
            onPressStatus: _openStatusSheet,
          ),
          // 卡券列表区域
          Expanded(
            child: MSXCouponListWidget(
              data: _coupons,
              loading: _initialLoading,
              refreshController: _refreshController,
              onRefresh: _onRefresh,
              onLoading: _hasMore ? _onLoading : null,
              onPressAction: _handlePressAction,
              onPressInfo: _handlePressInfo,
            ),
          ),
        ],
      ),
    );
  }
}
