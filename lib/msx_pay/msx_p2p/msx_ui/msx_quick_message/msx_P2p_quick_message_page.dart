import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_P2p_quick_message_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXP2pQuickMessagePage extends StatefulWidget {
  const MSXP2pQuickMessagePage({super.key});

  @override
  State<MSXP2pQuickMessagePage> createState() => MSX_P2pQuickMessagePageState();
}

class MSX_P2pQuickMessagePageState extends State<MSXP2pQuickMessagePage> {
  final controller = Get.put(MSXP2pQuickMessageController());

  @override
  void dispose() {
    Get.delete<MSXP2pQuickMessageController>();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    controller.refreshQuickMessages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: MSXJCAppBar(title: context.l10n().c2c_set_quick_message),
        body: SafeArea(
            child: Obx(() => controller.isInitLoading.value
                ? MSX_P2pQuickMessageShimmer()
                : _getBody())));
  }

  Widget _getBody() {
    return Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
        child: SingleChildScrollView(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            children: [
              Text(context.l10n().c2c_sell_order,
                  style: context.font16().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      height: 1.375,
                      color: context.cvColors().textFirst)),
              const Spacer(),
              Obx(() =>
                  controller.sellQuickMessage.value.content.isNotNullOrEmpty
                      ? Row(children: [
                          InkWell(
                            onTap: () {
                              context.push(MSXP2pRouters.quickMessageEditPage,
                                  extra: controller.sellQuickMessage.value);
                            },
                            child: Container(
                              height: 22,
                              width: 22,
                              padding: const EdgeInsets.all(3),
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxP2pQuickMessageEdit,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 20 - 6,
                          ),
                          InkWell(
                            onTap: () async {
                              MSXLoading.show();
                              await controller.removeQuickMessages(
                                  controller.sellQuickMessage.value.id ?? -1);
                              MSXLoading.dismiss();
                            },
                            child: Container(
                              height: 22,
                              width: 22,
                              padding: const EdgeInsets.all(3),
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxP2pQuickMessageDel,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          )
                        ])
                      : InkWell(
                          onTap: () {
                            context.push(MSXP2pRouters.quickMessageEditPage,
                                extra: controller.sellQuickMessage.value);
                          },
                          child: Text(context.l10n().c2c_add_quick_message,
                              style: context.font14().copyWith(
                                  fontWeight: MSXFontWeightXT.regular,
                                  height: 1.375,
                                  color: context.cvColors().textSecond)),
                        ))
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Obx(() => controller.sellQuickMessage.value.content.isNotNullOrEmpty
              ? Text(controller.sellQuickMessage.value.content ?? '',
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      height: 1.375,
                      color: context.cvColors().textSecond))
              : Container()),
          const SizedBox(
            height: 24,
          ),
          Row(
            children: [
              Text(context.l10n().c2c_buy_order,
                  style: context.font16().copyWith(
                      fontWeight: MSXFontWeightXT.regular,
                      height: 1.375,
                      color: context.cvColors().textFirst)),
              const Spacer(),
              Obx(() =>
                  controller.buyQuickMessage.value.content.isNotNullOrEmpty
                      ? Row(children: [
                          InkWell(
                            onTap: () {
                              context.push(MSXP2pRouters.quickMessageEditPage,
                                  extra: controller.buyQuickMessage.value);
                            },
                            child: Container(
                              height: 22,
                              width: 22,
                              padding: const EdgeInsets.all(3),
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxP2pQuickMessageEdit,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(
                            width: 20 - 6,
                          ),
                          InkWell(
                            onTap: () async {
                              MSXLoading.show();
                              await controller.removeQuickMessages(
                                  controller.buyQuickMessage.value.id ?? -1);
                              MSXLoading.dismiss();
                            },
                            child: Container(
                              height: 22,
                              width: 22,
                              padding: const EdgeInsets.all(3),
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxP2pQuickMessageDel,
                                colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          )
                        ])
                      : InkWell(
                          onTap: () {
                            context.push(MSXP2pRouters.quickMessageEditPage,
                                extra: controller.buyQuickMessage.value);
                          },
                          child: Text(context.l10n().c2c_add_quick_message,
                              style: context.font14().copyWith(
                                  fontWeight: MSXFontWeightXT.regular,
                                  height: 1.375,
                                  color: context.cvColors().textSecond)),
                        ))
            ],
          ),
          const SizedBox(
            height: 8,
          ),
          Obx(() => controller.buyQuickMessage.value.content.isNotNullOrEmpty
              ? Text(controller.buyQuickMessage.value.content ?? '',
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.regular,
                      height: 1.375,
                      color: context.cvColors().textSecond))
              : Container()),
          const SizedBox(
            height: 24,
          ),

          Container(
            width: double.infinity, // 宽度撑满,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: context.cvColors().bgThird,
              borderRadius: BorderRadius.circular(8),
            ),
            child: IntrinsicHeight(
              // 关键：让 Row 子元素高度一致
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center, // 图标和文字居中对齐
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    // 保证图标垂直居中
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxJupayInfo),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.l10n().c2c_quick_message_tip,
                      softWrap: true,
                      style: context.font12().copyWith(
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 货币选择
        ])));

    // 创建提醒按钮
  }
}

class MSX_P2pQuickMessageShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 出售单行
          Row(
            children: [
              const SizedBox(width: 60, height: 18).intoShimmer(context),
              const Spacer(),
              Row(children: [
                const SizedBox(width: 22, height: 22).intoShimmer(context),
                const SizedBox(width: 14), // 20 - 6
                const SizedBox(width: 22, height: 22).intoShimmer(context),
              ]),
            ],
          ),
          const SizedBox(height: 8),
          const SizedBox(width: double.infinity, height: 18)
              .intoShimmer(context),
          const SizedBox(height: 24),
          // 购买单行
          Row(
            children: [
              const SizedBox(width: 60, height: 18).intoShimmer(context),
              const Spacer(),
              Row(children: [
                const SizedBox(width: 22, height: 22).intoShimmer(context),
                const SizedBox(width: 14), // 20 - 6
                const SizedBox(width: 22, height: 22).intoShimmer(context),
              ]),
            ],
          ),
          const SizedBox(height: 8),
          const SizedBox(width: double.infinity, height: 18)
              .intoShimmer(context),
          const SizedBox(height: 24),
          // 底部提示文字
          const SizedBox(width: 240, height: 14).intoShimmer(context),
        ],
      ),
    );
  }
}
