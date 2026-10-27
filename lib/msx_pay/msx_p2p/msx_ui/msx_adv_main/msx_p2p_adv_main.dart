import 'dart:io';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_p2p/msx_commons/msx_p2p_keys.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_chat/msx_c2c_msgs.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_order/msx_p2p_order_list.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_p2p_personal_center_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_page.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_adv_main/msx_p2p_adv_type_page.dart';
import 'package:msx/generated/jc_assets.dart';

typedef IndexChange = Function(int index);

class MSXP2pAdvMain extends StatefulWidget {
  const MSXP2pAdvMain({
    super.key,
    required this.index,
    required this.thirdPartyTap,
    required this.closeScreenController,
    required this.indexChange,
  });

  final int index;

  final VoidCallback thirdPartyTap;

  final MSXCloseScreenController closeScreenController;
  final IndexChange indexChange;

  @override
  MSXP2pAdvMainState createState() => MSXP2pAdvMainState();
}

class MSXP2pAdvMainState extends State<MSXP2pAdvMain>
    with SingleTickerProviderStateMixin,WidgetsBindingObserver{
  late TabController _tabController;

  //0 c2c 1 order 2 msg 3 mine
  int c2cType = 0;
  bool isShowkeyboard=false;

  @override
  void initState() {
    super.initState();
    /// 初始化
    WidgetsBinding.instance.addObserver(this);
  }
  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      //显示键盘
      double keyboardHeight=MediaQuery.of(context).viewInsets.bottom;
      //避免多次刷新布局
      if(keyboardHeight>0){
       if(isShowkeyboard==true){
         return;
       }else{
         isShowkeyboard=true;
       }
      }else{
        if(isShowkeyboard==false){
          return;
        }else{
          isShowkeyboard=false;
        }
      }
      setState(() {
        if(MediaQuery.of(context).viewInsets.bottom==0){
          /// 键盘收回
          isShowkeyboard=false;
        }else{
          /// 键盘弹出
          isShowkeyboard=true;
        }
      });
    });
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LifecycleWrapper(
      onLifecycleEvent: onLifecycleEvent,
      child: Padding(
        padding: EdgeInsets.only(
            top: MSXUIConstants.px_8, bottom: Platform.isAndroid ? 20 : 32),
        child: Column(
          children: [
            Expanded(child: getP2pPage()),
            const MSXCommonDividerLine(),
            //添加visibility解决软键盘弹出上面有一块空白
            Visibility(
                visible: !isShowkeyboard,
                child: getBottom())
          ],
        ),
      ),
    );
  }

  Widget getP2pPage() {
    if (c2cType == C2C) {
      return MSXP2pAdvPage(
          index: widget.index,
          thirdPartyTap: widget.thirdPartyTap,
          closeScreenController: widget.closeScreenController);
    } else if (c2cType == ORDER) {
      return const MSXP2pOrderList(
        index: 0,
        showTitle: false,
      );
    } else if (c2cType == MSG) {
      return const MSXC2cMsgs();
    } else if (c2cType == MINE) {
      return const MSXP2pPersonalCenterPage(
        showTitle: false,
      );
    } else {
      return MSXP2pAdvPage(
          index: widget.index,
          thirdPartyTap: widget.thirdPartyTap,
          closeScreenController: widget.closeScreenController);
    }
  }

  Widget getBottom() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
            onTap: () {
              setState(() {
                c2cType = C2C;
                widget.indexChange(C2C);
              });
            },
            child: getBottomItem(C2C, context.l10n().c2c,
                MsximageAsset.assetSvgMsxC2cIcC2cCcTradeGrey, MsximageAsset.assetSvgMsxC2cIcC2cCcTradePrimary)),
        InkWell(
            onTap: () {
              setState(() {
                c2cType = ORDER;
                widget.indexChange(ORDER);
              });
            },
            child: getBottomItem(
                ORDER,
                context.l10n().flutter_home_popup_order_title,
                MsximageAsset.assetSvgMsxC2cIcC2cBillGrey,MsximageAsset.assetSvgMsxC2cIcC2cBillPrimary)),
        InkWell(
            onTap: () {
              setState(() {
                c2cType = MSG;
                widget.indexChange(MSG);
              });
            },
            child: getBottomItem(MSG, context.l10n().c2c_message,
                MsximageAsset.assetSvgMsxC2cIcC2cMsgGrey,MsximageAsset.assetSvgMsxC2cIcC2cMsgPrimary)),
        InkWell(
            onTap: () {
              if (!MSXUserInfoManager().isLogin()) {
                pushToLogin();
                return;
              }
              // to个人中心page，先判断是否实名认证
              int authLevel = MSXUserInfoManager().getUserInfo()?.authLevel ?? 0;
              if (authLevel == 0) {
                showBasicDialog(
                  context: context,
                  title: context.l10n().jc_reminder,
                  content: context.l10n().otc_auth_tag_tips,
                  negativeText: context.l10n().cancel,
                  positiveText: context.l10n().jc_sure,
                  positiveOnPressed: () {
                    Navigator.of(context).pop();
                    pushToVerification(context);
                  },
                );
              } else {
                setState(() {
                  c2cType = MINE;
                  widget.indexChange(MINE);
                });
              }
            },
            child: getBottomItem(
                MINE, context.l10n().my, MsximageAsset.assetSvgMsxC2cIcC2cMineGrey,MsximageAsset.assetSvgMsxC2cIcC2cMinePrimary))
      ],
    );
  }

  Widget getBottomItem(int index, String text, String icon,String selectIcon) {
    return SizedBox(
      width: 74,
      child: Column(
        children: [
          const SizedBox(
            height: 8,
          ),
          (c2cType == index)? SvgPicture.asset(context.asset(selectIcon)):SvgPicture.asset(context.asset(icon,noDark: true)),
          const SizedBox(
            height: 5,
          ),
          Text(
            text,
            style: context.font10().copyWith(
                 color: c2cType == index?context.cvColors().textFirst:context.cvColors().textThird,
                  fontWeight: MSXFontWeightXT.w500,
                ),
          )
        ],
      ),
    );
  }


}
