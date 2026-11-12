import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_transfer_trade_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_payer_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_payee_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_purpose_step_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_tabs_widget.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 全球速汇 (Global Transfer) 移动端主页面
///
/// 严格对齐设计稿 `速汇 · 01 报价正常与空记录 · APP.png` 与 Web 端逻辑：
/// 1. 顶部提供 3 步流程状态指示器 (1: 币种与汇率 -> 2: 汇款信息 -> 3: 生成转账记录)
///    进行中使用 circle-filled-progress.svg，未激活圆圈使用 circle-inactive.svg
/// 2. 步骤一：当付款人列表为空时展示两行式 KYC 提醒，提供金额双向计算与费用卡片，底部展示 Tab 列表
/// 3. 下一步操作按钮固定在屏幕底部，确保任何滚动状态下用户均可一键触发校验与流转
class MSXGlobalTransferPage extends StatefulWidget {
  const MSXGlobalTransferPage({
    Key? key,
    this.controller,
    this.controllerBuilder,
  }) : super(key: key);

  /// 可选注入控制器，便于测试或共享控制器场景复用
  final MSXGlobalTransferController? controller;

  /// 可选自定义控制器构建器，用于在独立路由挂载生命周期测试中注入带模拟仓储的控制器
  final MSXGlobalTransferController Function()? controllerBuilder;

  @override
  State<MSXGlobalTransferPage> createState() => _MSXGlobalTransferPageState();
}

class _MSXGlobalTransferPageState extends State<MSXGlobalTransferPage> {
  late final MSXGlobalTransferController controller;
  bool _ownsController = false;
  final TextEditingController sendController = TextEditingController();
  final TextEditingController receiveController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // 控制器所有权管理：全球速汇页面通过 go_router 打开而非 Get.to，退出路由时 GetX 不会自动回收控制器；
    // 当由当前页面自建并注册控制器时标记 _ownsController = true，在 dispose 时同步执行 Get.delete，
    // 确保每次重新进入全球速汇页面均会触发新控制器初始化与 GET /ex/spot/balance/fundAccount/balances 拉取。
    if (widget.controller != null) {
      controller = widget.controller!;
      if (!Get.isRegistered<MSXGlobalTransferController>()) {
        Get.put<MSXGlobalTransferController>(controller);
        _ownsController = true;
      }
    } else if (Get.isRegistered<MSXGlobalTransferController>()) {
      controller = Get.find<MSXGlobalTransferController>();
    } else {
      controller = Get.put(
        widget.controllerBuilder?.call() ?? MSXGlobalTransferController(),
      );
      _ownsController = true;
    }
  }

  @override
  void dispose() {
    sendController.dispose();
    receiveController.dispose();
    if (_ownsController &&
        Get.isRegistered<MSXGlobalTransferController>() &&
        identical(Get.find<MSXGlobalTransferController>(), controller)) {
      Get.delete<MSXGlobalTransferController>();
    }
    super.dispose();
  }

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return Theme.of(context).brightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  MSXColors _resolveColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return _isDarkTheme(context) ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _resolveColors(context);
    return Scaffold(
      // 禁用键盘弹出时 Scaffold 重算底部 Inset，保持底部下一步按钮绝对静止，杜绝键盘收起时的底部弹出/位移动画
      resizeToAvoidBottomInset: false,
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        title: Text(
          MSXGlobalTransferStrings.tr(context, 'global_transfer'),
          style: context.font18().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: colors.textFirst,
              ),
        ),
        centerTitle: true,
        backgroundColor: colors.bgFirst,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 18, color: colors.textFirst),
          onPressed: () {
            if (controller.currentStep.value > 1) {
              controller.prevStep();
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: MSXLogoLoadingIndicator());
          }

          final currentStep = controller.currentStep.value;

          return Column(
            children: [
              // 步骤一顶部全宽 KYC 状态横幅：未认证或审核中时在步骤条上方展示
              if (currentStep == 1) _buildKycAlertBanner(context, controller),
              // 顶部三步流程状态指示器：币种与汇率 - 汇款信息 - 生成转账记录
              _buildTopStepsHeader(context, controller),
              const SizedBox(height: 4),

              // 主内容区域：步骤一对齐 XCard 主页采用 DefaultTabController + NestedScrollView + TabBarView 结构
              // 实现与 XCard 完全一致的原生左右手势滑动联动 Tab 指示器切换交互
              Expanded(
                child: currentStep == 1
                    ? _buildStep1Content(context, controller)
                    : _buildOtherStepsContent(context, currentStep),
              ),
            ],
          );
        }),
      ),
      // 固定在底部的操作按钮导航栏：无论页面如何滚动，按钮均固定在屏幕最底部
      // 步骤一展示单“下一步”按钮；步骤二至四展示左右并排的“上一步”与“下一步”（确认转账）按钮
      bottomNavigationBar: Obx(() {
        if (controller.isLoading.value) {
          return const SizedBox.shrink();
        }

        final currentStep = controller.currentStep.value;
        final isDark = _isDarkTheme(context);

        return Container(
          color: colors.bgFirst,
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.of(context).padding.bottom > 0
                ? MediaQuery.of(context).padding.bottom
                : 16,
          ),
          child: currentStep == 1
              ? SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      final errKey = controller.validateStepOne();
                      if (errKey != null) {
                        XCMToast.message(
                          controller.resolveValidationErrorMessage(
                            context,
                            errKey,
                          ),
                        );
                        return;
                      }
                      controller.nextStep();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.cvColors().textFirst,
                      foregroundColor: context.cvColors().bgFirst,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24)),
                      elevation: 0,
                    ),
                    child: Text(
                      MSXGlobalTransferStrings.tr(context, 'next_step'),
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.bold,
                            color: context.cvColors().bgFirst,
                          ),
                    ),
                  ),
                )
              : Row(
                  children: [
                    // “上一步”按钮：高 48、全圆角胶囊、浅灰背景与黑色文字
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            controller.prevStep();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF2B2E33)
                                : const Color(0xFFF2F4F6),
                            foregroundColor: context.cvColors().textFirst,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            elevation: 0,
                          ),
                          child: Text(
                            MSXGlobalTransferStrings.tr(
                                context, 'previous_step'),
                            style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: context.cvColors().textFirst,
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // “下一步”/“确认转账”按钮：高 48、全圆角胶囊、黑底白字
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            if (currentStep == 2) {
                              final errKey = controller.validateStepTwo();
                              if (errKey != null) {
                                XCMToast.message(
                                  controller.resolveValidationErrorMessage(
                                    context,
                                    errKey,
                                  ),
                                );
                                return;
                              }
                              controller.nextStep();
                            } else if (currentStep == 3) {
                              final errKey = controller.validateStepThree();
                              if (errKey != null) {
                                XCMToast.message(
                                  controller.resolveValidationErrorMessage(
                                    context,
                                    errKey,
                                  ),
                                );
                                return;
                              }
                              controller.nextStep();
                            } else if (currentStep == 4) {
                              MSXPurposeStepWidget.handleConfirmTransfer(
                                  context, controller);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: context.cvColors().textFirst,
                            foregroundColor: context.cvColors().bgFirst,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24)),
                            elevation: 0,
                          ),
                          child: Text(
                            MSXGlobalTransferStrings.tr(context, 'next_step'),
                            style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.bold,
                                  color: context.cvColors().bgFirst,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        );
      }),
    );
  }

  /// 顶部3步流程状态指示器
  /// 严格对齐设计图 `速汇汇款信息初始.png`：
  /// 1. 币种汇率 2. 汇款信息 3. 生成转账记录
  /// - 节点状态：
  ///   - 已完成：黑色实心圆圈，内置白色勾选图标 ✓
  ///   - 进行中：黑色实心圆圈，内置白色步骤序号（如 "2"）
  ///   - 未激活：浅灰色实心圆圈，内置白色步骤序号（如 "3"）
  /// - 水平贯通连接线：
  ///   - 高度为 2px，居中连接相邻圆圈
  ///   - 已走过的连线为深黑色，未激活的连线为浅灰色
  Widget _buildTopStepsHeader(
      BuildContext context, MSXGlobalTransferController controller) {
    final stepItems = [
      {'title': MSXGlobalTransferStrings.tr(context, 'step_currency_and_rate')},
      {'title': MSXGlobalTransferStrings.tr(context, 'step_remittance_info')},
      {'title': MSXGlobalTransferStrings.tr(context, 'step_generate_records')},
    ];

    // 当前处于的顶部大步骤索引 (0: 币种汇率, 1: 汇款信息, 2: 生成转账记录)
    int activeIndex = 0;
    final stepVal = controller.currentStep.value;
    if (stepVal >= 2 && stepVal <= 4) {
      activeIndex = 1;
    } else if (stepVal >= 5) {
      activeIndex = 2;
    }

    final isDark = _isDarkTheme(context);
    final colors = _resolveColors(context);
    final activeColor = colors.textFirst;
    final inactiveCircleBg =
        isDark ? const Color(0xFF33373D) : const Color(0xFFD7DADF);
    final inactiveLineColor = inactiveCircleBg;
    final circleContentColor =
        isDark ? const Color(0xFF0D0E0F) : const Color(0xFFF2F4F6);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(stepItems.length, (index) {
          final isCurrent = index == activeIndex;
          final isCompleted = index < activeIndex;

          // 步骤徽章圆圈区域：已完成显示对勾，进行中/未激活显示数字序号
          Widget circleBadge;
          if (isCompleted) {
            circleBadge = Container(
              key: Key('global_transfer_top_step_circle_$index'),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.check,
                size: 14,
                color: circleContentColor,
              ),
            );
          } else if (isCurrent) {
            circleBadge = Container(
              key: Key('global_transfer_top_step_circle_$index'),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: activeColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: circleContentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  height: 1.0,
                ),
              ),
            );
          } else {
            circleBadge = Container(
              key: Key('global_transfer_top_step_circle_$index'),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: inactiveCircleBg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '${index + 1}',
                style: TextStyle(
                  color: circleContentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
            );
          }

          // 每个步骤占据三分之一等宽区域，左右半边连接线实现完美对齐无缝贯通
          return Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  children: [
                    // 左半边连接线：首个节点左侧隐藏，其余节点根据是否已走过渲染黑/灰线
                    Expanded(
                      child: Container(
                        key: Key('global_transfer_top_step_left_line_$index'),
                        height: 2,
                        color: index == 0
                            ? Colors.transparent
                            : (index <= activeIndex
                                ? activeColor
                                : inactiveLineColor),
                      ),
                    ),
                    circleBadge,
                    // 右半边连接线：末尾节点右侧隐藏，其余节点根据下一节点激活状态渲染黑/灰线
                    Expanded(
                      child: Container(
                        key: Key('global_transfer_top_step_right_line_$index'),
                        height: 2,
                        color: index == stepItems.length - 1
                            ? Colors.transparent
                            : (index < activeIndex
                                ? activeColor
                                : inactiveLineColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // 步骤描述文本：进行中加粗高亮，未激活置灰
                Text(
                  stepItems[index]['title']!,
                  textAlign: TextAlign.center,
                  style: context.font13().copyWith(
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : (isCompleted
                                ? FontWeight.w500
                                : FontWeight.normal),
                        color: (isCurrent || isCompleted)
                            ? colors.textFirst
                            : colors.textThird,
                      ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// 顶部付款人 KYC 状态横幅区域：
  /// 对齐设计稿 `速汇02付款人未认证APP.png` 与 `速汇03认证审核APP.png`：
  /// 1. 未认证（payerList 为空）：浅橙底全宽横幅，橙色图标 + 提示文案 + 下方「去认证 >」跳转入口；
  /// 2. 审核中（无已通过付款人且存在 wait_audit / pending 付款人）：浅灰底全宽横幅，深色图标 + 审核中提示文案。
  Widget _buildKycAlertBanner(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    final colors = context.cvColors();
    final isDark = Get.isDarkMode;
    final payers = controller.payerList;

    // 判断当前币种下付款人 KYC 状态：无记录为未认证；无通过记录但存在待审核记录为审核中
    final bool isUnauthenticated = payers.isEmpty;
    final bool hasApproved = payers.any(
      (p) => p is Map && p['status']?.toString() == 'pass_audit',
    );
    final bool hasUnderReview = !hasApproved &&
        payers.any((p) {
          if (p is! Map) return false;
          final st = p['status']?.toString().toLowerCase();
          return st == 'wait_audit' || st == 'pending';
        });

    if (!isUnauthenticated && !hasUnderReview) {
      return const SizedBox.shrink();
    }

    // 审核中横幅：浅灰背景 + 深色信息图标 + 审核提示文案（无跳转按钮）
    if (hasUnderReview) {
      return Container(
        key: const Key('global_transfer_kyc_review_banner'),
        width: double.infinity,
        color: isDark ? const Color(0xFF222429) : colors.bgSecond,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              ImagesIconAsset.assetSvgCircleFilledInfo,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(colors.textFirst, BlendMode.srcIn),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                MSXGlobalTransferStrings.tr(context, 'kyc_under_review'),
                style: context.font12().copyWith(
                      color: colors.textFirst,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
              ),
            ),
          ],
        ),
      );
    }

    // 未认证横幅：浅橙背景 + 橙色信息图标 + 提示文案 + 第二行「去认证 >」按钮
    return Container(
      key: const Key('global_transfer_kyc_unauth_banner'),
      width: double.infinity,
      color: colors.bgOrange,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1.0),
            child: SvgPicture.asset(
              ImagesIconAsset.assetSvgCircleFilledInfo,
              width: 16,
              height: 16,
              colorFilter:
                  ColorFilter.mode(colors.textWarning, BlendMode.srcIn),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  MSXGlobalTransferStrings.tr(context, 'please_complete_kyc'),
                  style: context.font12().copyWith(
                        color: colors.textFirst,
                        fontWeight: MSXFontWeightXT.regular,
                      ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  key: const Key('global_transfer_kyc_go_auth_btn'),
                  onTap: () {
                    context.push('/global-transfer/payer-kyc');
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        MSXGlobalTransferStrings.tr(
                            context, 'go_to_authenticate'),
                        style: context.font12().copyWith(
                              color: colors.textFirst,
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right,
                        size: 16,
                        color: colors.textFirst,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建步骤一内容视图：严格对齐 XCard 首页架构（DefaultTabController + NestedScrollView + TabBarView）
  /// 顶部为汇款交易卡片，TabBar 滚动置顶后作为吸顶导航，底部原生 TabBarView 支持高流畅度左右横向手势滑动切换
  Widget _buildStep1Content(
    BuildContext context,
    MSXGlobalTransferController controller,
  ) {
    return DefaultTabController(
      length: 3,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MSXTransferTradeWidget(
                      sendController: sendController,
                      receiveController: receiveController,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                child: Container(
                  color: context.cvColors().bgFirst,
                  child: const MSXGlobalTabsWidget(),
                ),
              ),
            ),
          ];
        },
        body: const MSXGlobalTabsViewWidget(),
      ),
    );
  }

  /// 构建步骤二至四内容视图（付款人选择、收款人选择、汇款目的）
  Widget _buildOtherStepsContent(BuildContext context, int currentStep) {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (currentStep == 2) ...[
            const MSXPayerStepWidget(),
          ] else if (currentStep == 3) ...[
            const MSXPayeeStepWidget(),
          ] else if (currentStep == 4) ...[
            const MSXPurposeStepWidget(),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// SliverPersistentHeaderDelegate 委托类：实现吸顶 TabBar 高度与视图渲染（对齐 XCard 规范）
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({required this.child});
  final Widget child;

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return child != oldDelegate.child;
  }
}
