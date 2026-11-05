import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_cexcard_main_contreoller.dart';
import 'package:msx/msx_pay/msx_card/msx_dialog/msx_cexcard_menu_more.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_card_home_navigation_bar.dart';

/**
 * JuCard
 */
class MSXCardMain extends StatefulWidget {
  const MSXCardMain({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSX_JuCardMainState();
  }
}

class MSX_JuCardMainState extends State<MSXCardMain> {
  final _scrollController = ScrollController(keepScrollOffset: false);

  MSXCardMainController _mController = Get.put(MSXCardMainController());

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MSXJCScreenUtil.get().screenHeight;
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      body: Center(
        child: LifecycleWrapper(
          onLifecycleEvent: _onLifecycleEvent,
          child: MSXKeepAliveWrapper(
            child: Obx(
              () => Stack(
                children: [
                  Container(
                    width: double.infinity,
                    height: screenHeight - 100,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond
                    ),
                  ),
                  Column(
                    children: [
                      MSXCardHomeNavigationBar(title: context.l10n().msx_card_card,),
                      Expanded(
                        child: SmartRefresher(
                            controller: _mController.refreshController.value,
                            enablePullUp: false,
                            enablePullDown: true,
                            onRefresh: () {
                              _mController.onRefresh();
                            },
                            child: CustomScrollView(
                              controller: _scrollController,
                              slivers: <Widget>[
                                SliverToBoxAdapter(child: _msxCardWidget()),
                                SliverToBoxAdapter(
                                  child: _msxCardFunction(),
                                ),
                                SliverToBoxAdapter(
                                  child: _msxCardRecord(),
                                ),
                                SliverList(
                                    delegate: SliverChildBuilderDelegate(_recordItem,
                                        childCount: _mController.getItemCount())),
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: Container(
                                    color: context.cvColors().bgFirst,
                                    height: 88,
                                  ),
                                )
                              ],
                            )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  ///jucard 模块
  Widget _msxCardWidget() {
    var jcScreenUtil = MSXJCScreenUtil.get();
    const paddingHorizontal = 16.0;
    // 1062 * 603
    final bgCardHeight = (jcScreenUtil.screenWidth - paddingHorizontal * 2) * 603 / 1062;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: paddingHorizontal, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n().assets_total,
                    style: context.cvColors().textFirst.s14W400,
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  InkWell(
                    onTap: (){
                      _mController.changeAssetStatus(
                          !_mController.isShowAsset.value);
                    },
                    child: Row(
                      // crossAxisAlignment: CrossAxisAlignment.baseline,
                      // textBaseline: TextBaseline.alphabetic,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                            _mController.isShowAsset.value == true
                                ? _mController.mMSXCardDetail.value?.balance
                                        .toString() ??
                                    '0.00'
                                : getHideAssetText(),
                            style: context.cvColors().textFirst.s40W600,
                        ),
                        const SizedBox(width: 4),
                        Column(
                          children: [
                            Text('USD',
                                style: context.cvColors().textFirst.s14W500,
                            ),
                            const SizedBox(height:  MSXUIConstants.px_8,)
                          ],
                        ),
                      ],
                    ),
                  )
                ],
              ),
              const Spacer(),
              InkWell(
                onTap: () {
                  _mController.msxCardRecharge(context);
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Text(
                    context.l10n().msx_pay_deposit,
                    style: MSXJCBaseColor.gray1.s14W500,
                  ),
                ),
              )
            ],
          ),
          const SizedBox(height: 24,),
          // Container(
          //     width: double.infinity,
          //     height: bgCardHeight ,
          //     decoration: BoxDecoration(
          //         borderRadius: BorderRadius.circular(12),
          //         image: DecorationImage(image: AssetImage(context.asset(MsximageAsset.assetPngMsxJucardJcJucardBg, noDark: true),),),
          //         boxShadow: [
          //           BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.15),offset: Offset(0, 8),spreadRadius: 0,blurRadius: 12,blurStyle: BlurStyle.normal)
          //         ]
          //     )
          // )
        ],
      ),
    );
  }

  ///jucard 功能
  Widget _msxCardFunction() {
    return Row(
      children: [
        const SizedBox(width: 8,),
        //充值
        Expanded(
            child: InkWell(
                onTap: () {
                  _mController.msxCardRecharge(context);
                },
                child: _getFuncationButton(context.l10n().msx_pay_deposit,
                    MsximageAsset.assetSvgMsxJucardJcRecharge))),
        const SizedBox(width: 8,),
        //3ds
        Expanded(
            child: InkWell(
          onTap: () {
            _mController.changeThreeds(context);
          },
          child: _getFuncationButton(
              _mController.isEnable3DS.value
                  ? context.l10n().msx_card_close_3ds
                  : context.l10n().msx_card_start_3ds,
              MsximageAsset.assetSvgMsxJucardJcJucard3ds),
        )),
        const SizedBox(width: 8,),
        //卡片信息
        Expanded(
            child: InkWell(
          onTap: () {
            _mController.queryMSXCardDes(context);
          },
          child: _getFuncationButton(context.l10n().msx_card_card_info,
              MsximageAsset.assetSvgMsxJucardJcJucardInfo),
        )),
        const SizedBox(width: 8,),
        //更多
        Expanded(
            child: InkWell(
          onTap: () {
            showMSXCardDescribeDialog(context);
            // _mController.queryJuCardDes(context);
          },
          child: _getFuncationButton(
              context.l10n().more, MsximageAsset.assetSvgMsxJucardJcJucardMenuMore),
        )),
        const SizedBox(width: 8,),
      ],
    ).intoPadding(padding: const EdgeInsets.only(top: 4));
  }

  ///jucard 充值记录
  Widget _msxCardRecord() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InkWell(
        onTap: () {
          MSXCardRouters.startMSXCardCapitalRecords(
              context, _mController.mMSXCardDetail.value?.cardId);
        },
        child: Container(
          height: 48 + 12,
          padding: const EdgeInsets.only(left: 16,right: 16,top: 0),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(20),topRight: Radius.circular(20))
          ),
          child: Column(
            children: [
              const SizedBox(height: 12,),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n().msx_card_funding_records,
                      style: context.cvColors().textFirst.s18W600,
                    ),
                    const Spacer(),
                    Text.rich(
                      TextSpan(
                        style: context.cvColors().textFirst.s14W400,
                        children: [
                          TextSpan(text: context.l10n().msx_card_see_all,style: context.cvColors().textFirst.s14W400,),
                          const WidgetSpan(
                            child: SizedBox(width: 6),
                          ),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: SvgPicture.asset(
                              context.asset(MsximageAsset.assetSvgMsxJupayRightArrow16x16WithPadding,
                                  noDark: true),
                              width: 16,
                              height: 16,
                              colorFilter: ColorFilter.mode(
                                context.cvColors().textSecond,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ///jucard 记录子项
  Widget _recordItem(BuildContext context, int index) {
    if (_mController.mMSXCardRecrods.value == null ||
        _mController.mMSXCardRecrods.value!.items.isEmptyOrNull) {
      return  MSXEmptyDataWidget(bgColor: context.cvColors().bgFirst,top: 45,bottom: 120,);
    }
    MSXTransactionRecord? record =
        _mController.mMSXCardRecrods.value?.items![index];
    return Container(
      color: context.cvColors().bgFirst,
      // color: Colors.yellow,
      child: Column(
        children: [
          SizedBox(
            height: 71.5,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                SvgPicture.asset(
                    width: 24,
                    height: 24,
                    _mController.getFoundTypeIcon(context, record?.type ?? ''),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn)),

                const SizedBox(width: 16,),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 66,
                      child: Text(
                        _mController.getFoundType(context, record?.type ?? ''),
                        style: context.cvColors().textFirst.s14W500.copyWith(
                          overflow: TextOverflow.ellipsis,
                        ),
                        maxLines: 1,
                      ),
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      record?.transactionTime ?? '',
                      style: context.cvColors().textThird.s12W400,
                    ),
                  ],
                ),
                // Expanded(child: Container()),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${(MSX_CARD_CAPITAL_PAYMENT == record?.type || MSX_CARD_CAPITAL_FEE == record?.type) ? '-' : '+'} ${getAmount(record)} ${record?.currency?.toUpperCase()}',
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    const SizedBox(
                      height: 2,
                    ),
                    Text(
                      getFoundState(record?.status ?? ''),
                      style: record?.status == FAILURE ?context.cvColors().red.s12W400: context.cvColors().textThird.s12W400,
                    ),
                  ],
                )
              ],
            ).intoPadding(padding: const EdgeInsets.only(left: 16, right: 16)),
          ),
          Visibility(
              visible: index == 9,
              child: InkWell(
                onTap: () {
                  MSXCardRouters.startMSXCardCapitalRecords(
                      context, _mController.mMSXCardDetail.value?.cardId);
                },
                child: SizedBox(
                  height: 40,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        context.l10n().see_more,
                        style: context.cvColors().textSecond.s14W400,
                      ),
                      SvgPicture.asset(
                          width: 12,
                          context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textThird,
                              BlendMode.srcIn)),
                    ],
                  ),
                ),
              ))
        ],
      ),
    );
  }

  String? getAmount(MSXTransactionRecord? record) {
    return record?.amount
        ?.toDecimalString(scale: 4, mode: MSXRoundingMode.truncate);
  }

  String getFoundState(String status) {
    if (status == MSX_CARD_CAPITAL_PENDING) {
      return context.l10n().msx_pay_in_progress;
    } else if (status == MSX_CARD_CAPITAL_COMPLETED) {
      return context.l10n().success;
    } else if (status == FAILURE) {
      return context.l10n().msx_pay_fail;
    }
    return '';
  }

  ///功能按钮
  Widget _getFuncationButton(String text, String icon) {
    return SizedBox(
      height: 82,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            child: Center(
              child: SvgPicture.asset(
                context.asset(
                  icon,
                ),
                height: 28,
                width: 28,
              ),
            ),
          ),
          Text(
            text,
            style: context.cvColors().textFirst.s12W500,
          )
        ],
      ),
    );
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        _mController.requestMSXCardDetail();
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }
}
