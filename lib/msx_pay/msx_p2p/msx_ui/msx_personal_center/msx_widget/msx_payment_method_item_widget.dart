import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXPaymentMethodItemWidget extends StatelessWidget {
  final MSXP2pPayMethodModel modelBean;

  final VoidCallbackType<MSXP2pPayMethodModel> onEdit;
  final VoidCallbackType<MSXP2pPayMethodModel> onDelete;
  final VoidCallbackType<MSXP2pPayMethodModel> onChangeStatus;

  const MSXPaymentMethodItemWidget(
      {super.key,
      required this.modelBean,
      required this.onEdit,
      required this.onDelete,
      required this.onChangeStatus});

  void showBigImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) {
        return Center(
            child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 315.0 / 456.0,
                child: MSXJCNetWorkImage(
                  url,
                  fit: BoxFit.fill,
                ),
              ),
              const SizedBox(height: 20),
              InkWell(
                onTap: () {
                  context.popHybrid();
                },
                child: Image(
                  image: AssetImage(context.asset(MsximageAsset.assetPngMsxHomeClose,
                      noDark: true),),
                  width: 32,
                  height: 32,
                ),
              ),
            ],
          ),
        ));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> itemChildren = [];

    ///设置支付方式的信息项
    if (modelBean.columns != null && modelBean.columns!.isNotEmpty) {
      modelBean.columns?.forEach((element) {
        if (element.columnValue.isNotNullOrBlank) {
          ///type == 1显示的是文案，否则是图片
          if (element.type == 1) {
            itemChildren.add(const SizedBox(height: 4));
            itemChildren.add(Text(element.columnValue ?? "",
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond)));
          } else {
            itemChildren.add(const SizedBox(height: 16));
            itemChildren.add(InkWell(
              onTap: () {
                showBigImage(context, element.columnValue ?? "");
              },
              child: SvgPicture.asset(
                width: 14,
                height: 14,
                context.asset(MsximageAsset.assetSvgMsxP2pPersonalCode, noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().iconFillColor, BlendMode.srcIn),
              ),
            ));
          }
        }
      });
    }

    return Container(
      margin: const EdgeInsets.only(bottom: MSXUIConstants.px_16),
      padding: const EdgeInsets.all(MSXUIConstants.px_16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(MSXUIConstants.px_8), // 圆角半径
        border: Border.all(color: context.cvColors().divideFirstLine,width: 0.5),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: MSXJCNetWorkImage(
                        modelBean.icon ?? "",
                        fit: BoxFit.fill,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(modelBean.payName ?? "",
                            style: context.font14().copyWith(
                                fontWeight: FontWeight.w500,
                                color:
                                    context.cvColors().textFirst)),
                        const SizedBox(height: 12),
                        Text(modelBean.realName ?? "",
                            style: context.font14().copyWith(
                                color: context
                                    .cvColors()
                                    .textSecond)),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: itemChildren,
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () {
                            onChangeStatus(modelBean);
                          },
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                  modelBean.status == 0
                                      ? context.asset(
                                          MsximageAsset.assetSvgMsxC2cUncheckIcon,
                                          noDark: true)
                                      : context.asset(
                                          MsximageAsset.assetSvgMsxC2cCheckIcon,
                                          noDark: true),),
                              const SizedBox(width: 6),
                              Text(
                                  modelBean.status == 0
                                      ? context.l10n().otc_pay_method_unused
                                      : context.l10n().otc_pay_method_used,
                                  style: context.font12().copyWith(
                                      color:modelBean.status == 0? context
                                          .cvColors()
                                          .textThird:context.cvColors().main)),
                            ],
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      onEdit(modelBean);
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(
                          left: 12, right: 8, top: 2, bottom: 10),
                      child: SvgPicture.asset(
                        width: 14,
                        height: 14,
                        context.asset(MsximageAsset.assetSvgMsxP2pPersonalCenterEdit,noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      onDelete(modelBean);
                    },
                    child: Padding(
                      padding:
                          const EdgeInsets.only(left: 4, top: 2, bottom: 10),
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsIconDelete,noDark: true),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
                        width: 14,
                        height: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
