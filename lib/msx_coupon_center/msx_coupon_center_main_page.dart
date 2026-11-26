import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_coupon_center/msx_coupon_center_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_guide_page.dart';
import 'package:msx/msx_coupon_center/msx_coupon_center_my_coupon_page.dart';
import 'package:msx/msx_coupon_center/msx_enum/msx_coupon_center_enum.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// /coupon-center 路由承载的原生「我的卡券」页面。
class MSXCouponCenterMainPage extends StatefulWidget {
  const MSXCouponCenterMainPage({super.key, this.repository});

  final MSXCouponCenterRepository? repository;

  @override
  State<MSXCouponCenterMainPage> createState() =>
      _MSXCouponCenterMainPageState();
}

class _MSXCouponCenterMainPageState extends State<MSXCouponCenterMainPage> {
  static const _tabStatuses = [
    MSXCouponCenterCouponStatus.active,
    MSXCouponCenterCouponStatus.using,
    MSXCouponCenterCouponStatus.used,
    MSXCouponCenterCouponStatus.expire,
  ];

  late final _repository = widget.repository ?? MSXCouponCenterRepository();

  /// 按适用合约缓存数量，各状态页签读取自身筛选条件对应的结果。
  final _counts =
      <MSXCouponContractScope?, Map<MSXCouponCenterCouponStatus, int>>{};
  final _tabScopes = <MSXCouponCenterCouponStatus, MSXCouponContractScope?>{};
  final _countRequests = <MSXCouponContractScope?, int>{};
  int? _countSession;

  @override
  void initState() {
    super.initState();
    setMethodCallHandler(context);
    _loadCounts();
  }

  /// 页签标题：有券时追加数量，如「待使用(2)」；数量为 0 或未知时只显示名称。
  String _tabTitle(MSXCouponCenterCouponStatus status) {
    final count = _counts[_tabScopes[status]]?[status] ?? 0;
    final name = status.name(context);
    return count > 0 ? '$name($count)' : name;
  }

  /// 刷新各页签的券数量。列表刷新、兑换成功后都会触发，旧请求和换账号后的响应会被丢弃。
  Future<void> _loadCounts([MSXCouponContractScope? scope]) async {
    final session = MSXUserInfoCase().sessionGeneration;
    final isLoggedIn = MSXUserInfoManager().isLogin();
    if (_countSession != session || !isLoggedIn) {
      _countSession = session;
      if (_counts.isNotEmpty) setState(_counts.clear);
    }
    final request = (_countRequests[scope] ?? 0) + 1;
    _countRequests[scope] = request;
    if (!isLoggedIn) {
      return;
    }
    try {
      final result =
          await _repository.welfareUserCouponCount(contractScope: scope);
      if (!mounted ||
          request != _countRequests[scope] ||
          session != MSXUserInfoCase().sessionGeneration ||
          result == null) {
        return;
      }
      setState(() {
        _counts[scope] = {
          for (final item in result)
            if (item.userCouponStatusEnum != null)
              item.userCouponStatusEnum!: item.couponCount ?? 0,
        };
      });
    } catch (error) {
      // 数量只是页签的辅助信息，失败时保留原有数量，不影响列表。
      debugPrint('[MyWelfare] count request failed: ${error.runtimeType}');
    }
  }

  void _refreshTabCounts(
      MSXCouponCenterCouponStatus status, MSXCouponContractScope? scope) {
    if (_tabScopes[status] != scope) {
      setState(() => _tabScopes[status] = scope);
      _loadCounts(scope);
      return;
    }
    // 兑换会同时变更两个状态，刷新所有页签正在使用的统计范围。
    for (final scope
        in _tabStatuses.map((status) => _tabScopes[status]).toSet()) {
      _loadCounts(scope);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: MSXJCAppBar(
        title: context.l10n().coupon_center_title,
        actions: [
          InkWell(
            onTap: () => showCouponCenterGuideSheet(context),
            child: SvgPicture.asset(
              context.asset(ImagesIconAsset.assetSvgQuestion, noDark: true),
              width: 18,
              height: 18,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst, BlendMode.srcIn),
            ),
          ),
        ],
      ),
      body: DefaultTabController(
        length: _tabStatuses.length,
        initialIndex: _tabStatuses.indexOf(MSXCouponCenterCouponStatus.active),
        // 给可滚动页签整行宽度，让首项与下方筛选按钮左对齐。
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TabBar(
                tabAlignment: TabAlignment.start,
                isScrollable: true,
                labelPadding: const EdgeInsetsDirectional.only(end: 16),
                labelColor: colors.textFirst,
                unselectedLabelColor: colors.textThird,
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                dividerColor: colors.borderSubtle,
                dividerHeight: 0.5,
                indicator: FixedUnderlineTabIndicator(
                  height: 2.5,
                  color: colors.textFirst,
                ),
                indicatorSize: TabBarIndicatorSize.label,
                tabs: [
                  for (final status in _tabStatuses)
                    Tab(height: 44, text: _tabTitle(status)),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final status in _tabStatuses)
                    MSXCouponCenterMyCouponPage(
                      key: ValueKey(status),
                      status: status,
                      repository: widget.repository,
                      onRefresh: (scope) => _refreshTabCounts(status, scope),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
