import 'dart:async';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_balance/msx_pay_home_balance_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_banner/msx_pay_home_banner_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_quickAction/msx_pay_quick_action_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_subview/msx_transaction/msx_pay_transaction_snapshot_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_service/msx_pay_service.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_pay/msx_event/msx_pay_qrcode_update_event.dart';
import 'package:msx/msx_pay/msx_pay/msx_main/msx_widget/msx_pay_bottom_bar.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_feature_item.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_navigation/msx_pay_home_navigation_bar.dart';

class MSXPayHomePage extends ConsumerStatefulWidget {
  static const String MSX_PAY_HOME_VD_KEY = 'JuPayHomeVDKey';
  final String? qrcode;
  final Function(MSXPayFeatureId)? callBack;

  const MSXPayHomePage({Key? key, this.qrcode, this.callBack}) : super(key: key);

  @override
  ConsumerState<MSXPayHomePage> createState() => MSX_JuPayHomePageState();
}

class MSX_JuPayHomePageState extends ConsumerState<MSXPayHomePage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  late final MSXPayHomeController controller;
  final ScrollController _scrollController = ScrollController();
  bool _initFromHomeQR = false;
  StreamSubscription? _eventSubscription;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    if (Get.isRegistered<MSXPayHomeController>()) {
      controller = Get.find<MSXPayHomeController>();
    } else {
      controller = Get.put(MSXPayHomeController(), permanent: true);
      MSXPayService.start();
    }
    controller.gettingStatus();
    if (widget.qrcode != null) {
      _initFromHomeQR = true;
    }
    _addScrollListen();
    super.initState();
    MSXPayService.hasPushHomePage = true;
    _setupSubscription();
  }

  void _setupSubscription() {
    // 监听二维码更新事件
    _eventSubscription = eventBus.on<MSXPayQrcodeUpdateEvent>().listen((event) {
      controller.handleScanQrCode(context, event.qrcode);
    });
    // 添加生命周期监听
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    MSXPayService.hasPushHomePage = false;
    _eventSubscription?.cancel();
    _eventSubscription = null;
    // 移除生命周期监听
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  void _addScrollListen() {
    const changeOffset = 200;
    _scrollController.addListener(() {
      final double value = (_scrollController.position.pixels / changeOffset) * 255;
      final int result = value.clamp(0, 255).toInt();
      controller.navigationBarColorAlpha.value = result;
      MSXPayHomeNavigationBar.myController?.navigationBarColorAlpha.value = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_initFromHomeQR) {
      _initFromHomeQR = false;
      Future.microtask(() {
        if (context.mounted) {
          controller.handleScanQrCode(context, widget.qrcode!);
        }
      });
    }
    final next = ref.watch(coinCovertDataProvider);
    if (next != controller.balanceModel.value.coinCovert.value) {
      if (controller.balanceModel.value.coinCovert.value.isNotEmpty) {
        controller.balanceModel.value.coinCovert.value = next;
        controller.getCoinConvertRateList();
      } else {
        controller.balanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != controller.balanceModel.value.fiatConvert.value) {
      if (controller.balanceModel.value.fiatConvert.value.isNotEmpty) {
        controller.balanceModel.value.fiatConvert.value = fiatNext;
        controller.getCoinConvertRateList();
      } else {
        controller.balanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return Scaffold(
      extendBody: true,
      appBar: MSXPayHomeNavigationBar(
        currentModeType: MSXHomeModeSelectionType.pay,
        onUser: () async {
          // 跳转到 JuPay 个人中心
          final result = await context.push(MSXPayRouterManifest.msxPayUserCenterPage);
          // 如果返回了功能 ID，则调用回调
          if (result is MSXPayFeatureId) {
            widget.callBack?.call(result);
          }
        },
        onChangedModel: () {
          showHomeModeSelectionBottomSheet(context, MSXHomeModeSelectionType.pay, (type) {
            controller.handleNavigationChangedMode(context, type);
          });
        },
      ),
      body: VisibilityDetector(
          key: const Key(MSXPayHomePage.MSX_PAY_HOME_VD_KEY),
          onVisibilityChanged: (info) {
            if (info.visibleFraction > 0.5) {
              ///刷新数据
              controller.pullDownRequestData();
            } else {
              ///页面不可见
            }
          },
          child: Obx(() => controller.isInitHomePageNetworkLoaded.value
              ? Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.6,
                        color: context.cvColors().grayBg,
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.35,
                        color: context.cvColors().bgFirst,
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: double.infinity,
                      child: _getBody(context),
                    )
                  ],
                )
              : const MSX_JuPayHomeShimmerWidget())),
    );
  }

  Widget _getBody(BuildContext context) {
    return SmartRefresher(
        scrollController: _scrollController,
        controller: controller.refreshController,
        enablePullUp: false,
        enablePullDown: true,
        onRefresh: () async {
          await controller.pullDownRequestData();
          controller.refreshController.refreshCompleted();
        },
        child: ListView(
          children: [
            MSXPayHomeBalanceView(
                balanceModel: controller.balanceModel.value,
                rechargeOnTap: () {
                  // showHomeAddFoundsBottomSheet(context);
                  String path = MSXRouterManifest.transferMain(
                      MSXTransferAccountTag.Spot.value, MSXTransferAccountTag.JuPay.value, "usdt", "");
                  context.push(path);
                },
                totalAssetsOnTap: () async {
                  final result = await context.push(MSXPayRouterManifest.MSXPayAssetsDetail);
                  // 如果返回了功能 ID，则调用回调
                  if (result is MSXPayFeatureId) {
                    widget.callBack?.call(result);
                  }
                },
                changeAssetStatus: () {
                  controller.changeAssetStatus(!controller.balanceModel.value.isShowAsset.value);
                }),
            MSXPayQuickActionView(
              onActionTap: (item) => controller.handleFeatureTap(context, item.id, (tap) {
                widget.callBack?.call(tap);
              }),
            ),
            const MSXPayHomeBannerView(),
            MSXPayTransactionSnapshotView(
              onInitComplete: (subController) {
                controller.addChildController(subController);
              },
            ),
            Container(
              height: MSXPayBottomBar.totalHeight + 16,
              color: context.cvColors().bgFirst,
            )
          ],
        ));
  }
}

class MSX_JuPayHomeShimmerWidget extends StatelessWidget {
  const MSX_JuPayHomeShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final featureItemWidth = (screenWidth - 40 - 24 * 3) / 4;

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              // _shimmerLine(width: 100, height: 14), // “可用余额”文字
              const SizedBox(height: 15),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _shimmerLine(width: 180, height: 28, context: context),
                  const SizedBox(width: 6),
                  _shimmerLine(width: 30, height: 30, context: context),
                ],
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 24,
                runSpacing: 24,
                children: List.generate(8, (index) {
                  return SizedBox(
                    width: featureItemWidth,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.cvColors().bgSecond,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _shimmerLine(width: 40, height: 12, context: context),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Divider(height: 1),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _shimmerLine(width: 120, height: 16, context: context), // 交易记录文字
        ),
        const SizedBox(height: 12),
        ...List.generate(6, (index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(8),
              ),
            ).intoShimmer(context),
          );
        }),
      ],
    );
  }

  Widget _shimmerLine(
      {required double width, required double height, required BuildContext context}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(4),
      ),
    ).intoShimmer(context);
  }
}
