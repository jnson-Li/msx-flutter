import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_reset_title_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';

/// 重置项
class MSX_ResetItem {
  MSXValidateItemType type;
  String? value;
  bool isSelect = false;

  MSX_ResetItem({
    required this.type,
    this.value,
  });
}

class MSXResetFaItemMainPage extends ConsumerStatefulWidget {
  const MSXResetFaItemMainPage({super.key, this.faCheckId});

  final String? faCheckId;

  @override
  ConsumerState<MSXResetFaItemMainPage> createState() =>
      MSX_ResetFaItemMainPageState();
}

class MSX_ResetFaItemMainPageState extends ConsumerState<MSXResetFaItemMainPage>
    with LifecycleAware, LifecycleMixin {
  final _repository = MSXSecurityCenterRepository();

  /// 重置项
  List<MSX_ResetItem>? _resetItems;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        _getData();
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
    final resetItemCount =
        _resetItems?.filter((e) => e.isSelect == true).length;

    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const MSXResetTitleWidget(isMainPage: true),
                  _resetItemWidget(context),
                ],
              ),
            ),
          ),
          Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: MSXCommonButton(
                  context.l10n().tfa_reset_auth_sure,
                  onTap: _onReset,
                  enable: (resetItemCount??0) > 0,
                ),
              ),
              SizedBox(height: MediaQuery.of(context).padding.bottom),
            ],
          ),
        ],
      ),
    );
  }

  /// 重置项
  Widget _resetItemWidget(BuildContext context) {
    final resetItems = _resetItems;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: resetItems != null
          ? resetItems
              .map((e) => _checkItem(context, item: e, onToggle: () {
                    setState(() {
                      e.isSelect = !e.isSelect;
                    });
                  }))
              .toList()
          : [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(height: 74).intoShimmer(context),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(height: 74).intoShimmer(context),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Container(height: 74).intoShimmer(context),
              ),
            ],
    );
  }

  /// 重置项
  Widget _checkItem(BuildContext context,
      {required MSX_ResetItem item, required VoidCallback onToggle}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: onToggle,
        child: Row(
          children: [
            SvgPicture.asset(
              item.type.asset(context),
              width: 30,
              height: 30,
              colorFilter: ColorFilter.mode(
                            context.cvColors().iconFillColor, BlendMode.srcIn),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.type.title(context),
                    style: context.font16(),
                  ),
                  Offstage(
                    offstage: item.value == null,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        item.value ?? '',
                        style: context.cvColors().textSecond.s16W400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SvgPicture.asset(
                context.asset(
                    item.isSelect
                        ? MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon
                        : MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn)),
          ],
        ),
      ),
    );
  }

  /// 加载可重置项
  void _getData() {
    if (MSXUserInfoManager().isLogin()) {
      _repository.getUserInfo().then((value) {
        if (value != null) {
          List<MSX_ResetItem> list = [];
          if (value.googleAuth == 1) {
            list.add(MSX_ResetItem(type: MSXValidateItemType.ga));
          }
          if (value.emailAuth == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.email,
                value: value.email?.faSecuredAccount));
          }
          if (value.mobileAuth == 1) {
            list.add(MSX_ResetItem(
                type: MSXValidateItemType.mobile,
                value: value.mobile?.faSecuredAccount));
          }
          setState(() {
            _resetItems = list;
          });
        }
      });
    } else {
      MSXLoading.show();
      _repository
          .getSecurityLevel(faCheckId: widget.faCheckId ?? '')
          .then((value) {
        MSXLoading.dismiss();
        if (value != null) {
          List<MSX_ResetItem> list = [];
          if (value.isAuthGoogle == 1) {
            list.add(MSX_ResetItem(type: MSXValidateItemType.ga));
          }
          if (value.isAuthEmail == 1) {
            list.add(
                MSX_ResetItem(type: MSXValidateItemType.email, value: value.email));
          }
          if (value.isAuthMobile == 1) {
            list.add(
                MSX_ResetItem(type: MSXValidateItemType.mobile, value: value.mobile));
          }
          setState(() {
            _resetItems = list;
          });
        }
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
        logger.e(error.toString());
      });
    }
  }

  /// 确认重置
  void _onReset() {
    final resetTypes =
        _resetItems?.mapNotNull((e) => e.isSelect ? e.type : null).toList();
    final faBizType = _getFaBizType(resetTypes);
    if (faBizType != null) {
      MSXSecurityCenterRouters.goResetFaItemConfirmPage(context,
          faBizType: faBizType, faCheckId: widget.faCheckId);
    }
  }

  /// 获取业务类型
  MSXFaBizType? _getFaBizType(List<MSXValidateItemType>? items) {
    if (items == null) return null;
    if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.mobile) &&
        items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaMobileEmail
          : MSXFaBizType.notLoginResetGaMobileEmail;
    } else if (items.contains(MSXValidateItemType.email) &&
        items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetEmailMobile
          : MSXFaBizType.notLoginResetEmailMobile;
    } else if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaMobile
          : MSXFaBizType.notLoginResetGaMobile;
    } else if (items.contains(MSXValidateItemType.ga) &&
        items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGaEmail
          : MSXFaBizType.notLoginResetGaEmail;
    } else if (items.contains(MSXValidateItemType.ga)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetGa
          : MSXFaBizType.notLoginResetGa;
    } else if (items.contains(MSXValidateItemType.email)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetEmail
          : MSXFaBizType.notLoginResetEmail;
    } else if (items.contains(MSXValidateItemType.mobile)) {
      return MSXUserInfoManager().isLogin()
          ? MSXFaBizType.resetMobile
          : MSXFaBizType.notLoginResetMobile;
    } else {
      return null;
    }
  }
}
