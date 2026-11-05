import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_page/msx_cexpay_remittance_bank_cards.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_order/msx_pay_order_record_page.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_common/msx_cexpay_commons_params.dart';
import 'package:msx/msx_pay/msx_pay/msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart';

class MSXJpRemittancePaymentType extends StatefulWidget {
  const MSXJpRemittancePaymentType({super.key});

  @override
  State<MSXJpRemittancePaymentType> createState() =>
      MSXJpRemittancePaymentTypeState();
}

class MSXJpRemittancePaymentTypeState extends State<MSXJpRemittancePaymentType> {

  late MSXJpRemittanceController _mController;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXJpRemittanceController>()) {
      _mController = Get.find<MSXJpRemittanceController>(); // 若未懒加载
    } else {
      _mController = Get.put(MSXJpRemittanceController());
    }
    _mController.getPaymentTypeList();
  }
  @override
  void dispose() {
    super.dispose();
    _mController.selectIndex.value=0;
    _mController.isLoadPaymentType.value=true;
    _mController.paymentTypes.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Container(
          height: MSXUIConstants.px_256 * 2,
          padding: const EdgeInsetsDirectional.symmetric(horizontal: MSXUIConstants.px_16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(
                child: MSXCommonDialogHeaderWidget(),
              ),
              const SizedBox(
                height: MSXUIConstants.px_14,
              ),
              Text(
                context.l10n().msx_pay_select_payment_method,
                style: context.cvColors().textFirst.s18W600,
              ),
              const SizedBox(height: MSXUIConstants.px_16,),
              _mController.isLoadPaymentType.value
                  ? Expanded(child: _shimmerWidget())
                  : Expanded(
                      child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_mController.paymentTypes.isEmptyOrNull == true)
                            Center(
                              child: MSXEmptyDataWidget(icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult)),
                            ),
                          if (_mController.paymentTypes.isEmptyOrNull != true)
                            ..._mController.paymentTypes
                                .mapIndexed((index, type) {
                              return _buildPaymentMethods(index);
                            }),
                          // TODO 神奇的逻辑
                          if (_mController.paymentTypes.isEmptyOrNull != true)
                            _buildMethodDes(),
                        ],
                      ),
                    )),
              if (_mController.paymentTypes.isNotEmpty)
                MSXCommonButton(
                  context.l10n().next_step,
                  enable: true,
                  enableTextColor: context.cvColors().white,
                  enableBackgroundColor: context.cvColors().main,
                  onTap: () {
                    // 替代 showModalBottomSheet 的侧滑实现（从右侧滑入）
                    showGeneralDialog(
                      context: context,
                      barrierDismissible: true,
                      barrierLabel: '',
                      transitionDuration: const Duration(milliseconds: 300),
                      pageBuilder: (buildContext, animation, secondaryAnimation) {
                        // pageBuilder 必须返回一个 widget；这里使用 Align 把弹窗放到右侧
                        return Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            // 快速向右滑动可关闭（模拟侧滑关闭）
                            onHorizontalDragEnd: (details) {
                              // primaryVelocity > 0 表示向右滑动；阈值可以调整
                              if (details.primaryVelocity != null && details.primaryVelocity! > 300) {
                                Navigator.of(buildContext).pop(); // 不带数据关闭
                              }
                            },
                            behavior: HitTestBehavior.translucent,
                            child: Material(
                              // 使用 Material 以保证内部 widget 能够正常使用 theme、ink 等
                              color: Colors.transparent,
                              child: Column(
                                children: [
                                  const Expanded(child: SizedBox()),
                                  Container(
                                    // 宽度可以按需调整，这里用屏幕宽度的 85%
                                    width: MediaQuery.of(buildContext)
                                        .size
                                        .width,
                                    decoration: BoxDecoration(
                                      color: context.cvColors().bgFirst,
                                      // 从右侧滑入时为左侧圆角
                                      borderRadius:
                                      const BorderRadius.horizontal(
                                          left: Radius.circular(8)),
                                    ),
                                    child: MSXJpRemittanceBankCard(
                                      _mController
                                          .paymentTypes[_mController
                                          .selectIndex.value]
                                          .type,
                                    ),
                                  )
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      transitionBuilder: (buildContext, animation, secondaryAnimation, child) {
                        // SlideTransition 控制左右滑入动画（从右到中）
                        final offsetAnimation =
                        Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero)
                            .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));

                        return SlideTransition(
                          position: offsetAnimation,
                          child: child,
                        );
                      },
                    ).then((value) {
                      // 保留你原来的 then 逻辑：如果返回不为 null 就调用 popHybrid
                      if (value != null) {
                        context.popHybrid(value);
                      }
                    });
                  },
                ),
              const SizedBox(
                height: MSXUIConstants.px_12,
              )
            ],
          )),
    );
  }

  Widget _buildMethodDes() {
    return Padding(
      padding: const EdgeInsets.only(bottom: MSXUIConstants.px_24),
      child: Container(
        padding: const EdgeInsetsGeometry.all(MSXUIConstants.px_12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_12),
            color: context.cvColors().layerCard),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                BANK)
              Text('${context.l10n().msx_pay_remittance_bank_instructions}',
                  style: context.cvColors().textFirst.s12W500),
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                BANK)
              const SizedBox(
                height: MSXUIConstants.px_12,
              ),
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                BANK)
              Text(context.l10n().msx_pay_remittance_bank_instructions_des,
                  style: context.cvColors().textThird.s12W400),
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                ALIPAY)
              Text('${context.l10n().msx_pay_remittance_alipay_instructions}',
                  style: context.cvColors().textFirst.s12W500),
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                ALIPAY)
              const SizedBox(
                height: MSXUIConstants.px_12,
              ),
            if (_mController
                    .paymentTypes[_mController.selectIndex.value].type ==
                ALIPAY)
              Text.rich(
                TextSpan(children: [
                  if (_mController
                          .paymentTypes[_mController.selectIndex.value].type ==
                      ALIPAY)
                    TextSpan(
                        text: '1.',
                        style: context.cvColors().textThird.s12W400),
                  if (_mController
                          .paymentTypes[_mController.selectIndex.value].type ==
                      ALIPAY)
                    TextSpan(
                        text:
                            '${context.l10n().msx_pay_remittance_alipay_instructions_des_one}\n',
                        style: context.cvColors().textWarning.s12W400),
                  if (_mController
                          .paymentTypes[_mController.selectIndex.value].type ==
                      ALIPAY)
                    TextSpan(
                        text: context
                            .l10n()
                            .msx_pay_remittance_alipay_instructions_des_two,
                        style: context.cvColors().textThird.s12W400)
                ]),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethods(int index){
    var paymentMethod = _mController.paymentTypes[index];
    return InkWell(
      onTap: (){
          _mController.selectIndex.value=index;
          _mController.selectIndex.refresh();
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: MSXUIConstants.commonPageMarginPro),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
          height: MSXUIConstants.px_60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
            border: Border.all(width: 1,color: (_mController.selectIndex.value==index)?context.cvColors().borderInput:context.cvColors().borderSubtle)
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                getLogo(paymentMethod.type??''),
                width: 14,
                height: 14,
              ),
             const SizedBox(width:MSXUIConstants.px_8 ,),
             Text(getNick(paymentMethod.type??''),style: context.cvColors().textFirst.s14W500,)
            ],
          ),
        ),
      ),
    );

  }

  String getNick(String type){
    if(type==ALIPAY){
      return  context.l10n().msx_pay_remittance_alipay;
    }else {
      return context.l10n().msx_pay_remittance_bank;
    }
  }

  String getLogo(String type){
    if(type==ALIPAY){
      return MsximageAsset.assetPngMsxJupayRemittanceAlipay;
    }else {
      return MsximageAsset.assetPngMsxJupayIcRemittanceBank;
    }
  }

  Widget _shimmerWidget() {
    List<Widget> list = [];
    for (var i = 0; i < 5; i++) {
      list.add(const MSXPayTransactionShimmerWidget());
    }
    return Padding(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: list.intoColumn()),
    );
  }
}
