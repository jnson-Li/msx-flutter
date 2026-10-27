import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_user_center/msx_ui/msx_choose_avatar_dialog.dart';
import 'package:msx/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_repository/msx_copy_spot_repository.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';
import 'package:msx/msx_user_center/msx_repository/msx_user_center_repository.dart';
import '../msx_model/msx_avatar_model.dart';

///账号信息页面
class MSXEditAccountInfoPage extends StatefulWidget {
  const MSXEditAccountInfoPage({super.key, this.showLoginOutBtn = true});

  final bool showLoginOutBtn;

  @override
  State<StatefulWidget> createState() {
    return MSXEditAccountInfoPageState();
  }
}

class MSXEditAccountInfoPageState extends State<MSXEditAccountInfoPage> {
  final _userCenterRepository = MSXUserCenterRepository();

  ///用户信息
  MSXUserInfoModel? _userInfoModel = MSXUserInfoManager().getUserInfo();

  //头像和昵称是否在审核中
  MSXReviewAvatarNickname? _reviewAvatarNickname;

  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();

  final _copySpotRepository = MSXCopySpotRepository();

  // final MSXCopyFuturesRepository _futuresRepository = MSXCopyFuturesRepository();

  /// 默认头像列表
  MSXCopyTradeSysAvatarTagsConfig? avatarConfig;

  TextEditingController _controller = TextEditingController();

  final FocusNode _focusNode = FocusNode();

  String currentNickName = '';

  bool enable = false;

  @override
  void initState() {
    super.initState();
    _controller.text = _userInfoModel?.nickName ?? '';
    currentNickName = _userInfoModel?.nickName ?? '';
    _controller.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    getUserInfo();
    getUserInfoReview();
    getSysAvatarTagsConfig();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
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
        MSXLoading.dismiss();
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LifecycleWrapper(
      onLifecycleEvent: onLifecycleEvent,
      child: Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().user_center_person_profile),
        body: SafeArea(child: _getBody()),
      ),
    );
  }

  Widget _getBody() {
    enable = _controller.text.isNotEmpty &&
        currentNickName != _controller.text &&
        _reviewAvatarNickname?.nickIsAudit != true;
    return InkWell(
      onTap: () => FocusScope.of(context).unfocus(),
      focusColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        child: Column(
          children: [
            const SizedBox(height: 32),
            headWidget(),
            const SizedBox(height: 32),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                context.l10n().user_center_nickname,
                style: context.cvColors().textFirst.s14W400,
              ),
            ),
            const SizedBox(height: 5),
            nickNameWidget(),
            const SizedBox(height: 5),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  context
                      .l10n()
                      .user_center_nickname_per_month_tip
                      .format(['${_userInfoModel?.maxNickTimes ?? 3}']),
                  style: context.cvColors().textSecond.s12W400,
                ),
                Text(
                  '${_userInfoModel?.nickTimesRemaining ?? 0}/${_userInfoModel?.maxNickTimes ?? 0}',
                  style: context.cvColors().textSecond.s12W400,
                ),
              ],
            ),
            const Spacer(),
            InkWell(
              onTap: () {
                if (enable) {
                  FocusScope.of(context).unfocus();
                  _updateNickName();
                }
              },
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color:
                      enable ? context.cvColors().bgInversePrimary : context.cvColors().bgDisable,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(context.l10n().save,
                    style: enable
                        ? context.cvColors().textInverseMain.s16W500
                        : context.cvColors().textDisable.s16W500),
              ),
            )
          ],
        ),
      ),
    );
  }

  /// 头像
  Widget headWidget() {
    return InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        if (_reviewAvatarNickname?.headImgIsAudit != true) {
          showAvatarBottomSheet(
              context: context,
              avatarList: avatarConfig?.avatarList,
              selectedUrl: _userInfoModel?.headImgUrl,
              onClick: (newimageurl) {
                MSXLoading.show();
                _copySpotRepository.setHeadImg(headImg: newimageurl).then((valueNet) {
                  MSXLoading.dismiss();
                  XCMToast.success(context.l10n().change_avatar_success);
                  getUserInfo();
                  getUserInfoReview();
                }).onError((error, stackTrace) => MSXLoading.dismiss());
              });
          return;
        }
      },
      child: Stack(
        children: [
          MSXUserHeadWidget(
            imageUrl: _userInfoModel?.headImgUrl ?? '',
            size: 80,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Offstage(
              // 正在审核中的头像，需要隐藏
              offstage: _reviewAvatarNickname?.headImgIsAudit ?? false,
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: context.cvColors().borderSubtle, // 边框颜色，按需替换
                    width: 1,                                // 边框宽度，默认就是 1，可省略
                  ),
                ),
                child: SvgPicture.asset(ImagesIconAsset.assetSvgEditSimpleLine,
                    width: 20,
                    height: 20,
                    colorFilter:
                        ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Visibility(
              // 正在审核中的头像
              visible: _reviewAvatarNickname?.headImgIsAudit ?? false,
              child: Container(
                  width: double.infinity,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(113),
                  ),
                  child: Text(
                    context.l10n().user_center_head_auditing,
                    style: context.cvColors().textDisable.s12W400,
                  )),
            ),
          ),
        ],
      ),
    );
  }

  Widget nickNameWidget() {
    final isFocused = _focusNode.hasFocus;
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: context.cvColors().bgInput,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isFocused ? context.cvColors().textFirst : Colors.transparent,
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: _reviewAvatarNickname?.nickIsAudit == true
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_controller.text} ${context.l10n().user_center_nickname_auditing}',
                  style: context.cvColors().textDisable.s14W500,
                ),
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxUserNicknameAuditing,
                  width: 16,
                  height: 16,
                ),
              ],
            )
          : TextField(
              controller: _controller,
              focusNode: _focusNode,
              decoration: InputDecoration(
                  hintText: context.l10n().copytrade_input_nickname,
                  hintStyle: context.cvColors().textIconCommonQuaternary.s14W500,
                  border: InputBorder.none,
                  suffixIconConstraints: const BoxConstraints(maxHeight: 16),
                  suffixIcon: InkWell(
                    onTap: () {
                      _controller.clear();
                      setState(() {});
                    },
                    child: SvgPicture.asset(context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonClearIcon),
                        width: 16,
                        height: 16,
                        colorFilter:
                            ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop)),
                  ),
                  counterText: ""),
              maxLength: 20,
              style: context.cvColors().textFirst.s14W500,
            ),
    );
  }

  //获取用户的头像，昵称，以及修改头像剩余次数
  void getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        _userInfoModel = value;
      });
    });
  }

  void getUserInfoReview() {
    _userCenterRepository.reviewAvatarNickname().then((value) {
      setState(() {
        _reviewAvatarNickname = value;
      });
    });
  }

  //// 获取系统配置头像信息
  void getSysAvatarTagsConfig() {
    MSXLoading.show();
    MSXCopyFuturesRepository.getSysAvatarTagsConfig().then((value) {
      MSXLoading.dismiss();
      if (value != null) {
        avatarConfig = value;
      }
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 更新昵称
  void _updateNickName() {
    MSXLoading.show();
    _copySpotRepository.setNickName(name: _controller.text.toString()).then((value) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().success);
      currentNickName = _controller.text.toString();
      getUserInfo();
      getUserInfoReview();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
    });
  }

  /// 更新头像
  void updateHeadImg(String img) {
    _copySpotRepository.setHeadImg(headImg: img).then((valueNet) {
      MSXLoading.dismiss();
      XCMToast.success(context.l10n().change_avatar_success);
      getUserInfo();
      getUserInfoReview();
    }).onError((error, stackTrace) => MSXLoading.dismiss());
  }
}
