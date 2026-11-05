import 'dart:async';
import 'dart:io';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_controller/msx_apply_card_controller.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';
import 'package:msx/msx_pay/msx_card/msx_utils/msx_cexcard_prefs.dart';
import 'package:msx/msx_pay/msx_card/msx_widget/msx_cexcard_phone_widget.dart';

/**
 * 申请jucard
 */
class MSXApplyJuCard extends StatefulWidget {
  final String? status;
  final String? errorHint;

  //申请单ID
  final String? applicationId;

  const MSXApplyJuCard(
      {super.key, this.status, this.errorHint, this.applicationId});

  @override
  State<StatefulWidget> createState() {
    return MSX_ApplyJuCardState();
  }
}

typedef OnClickCallBack = Function();

class MSX_ApplyJuCardState extends State<MSXApplyJuCard> {
  MSXApplyJuCardController _mController = Get.put(MSXApplyJuCardController());

  @override
  void initState() {
    ///从申请记录进来的
    if (widget.status.isNotNullOrEmpty) {
      _mController.requestMSXCardDetail(
          widget.status ?? '', widget.applicationId ?? '');
    } else {
      _mController.getKeyInfo();
    }
  }

  @override
  void dispose() {
    _mController.cancelTimer();
    Get.delete<MSXApplyJuCardController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().msx_card_apply,
      ),
      body: SafeArea(
        child: Obx(
          () => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: SingleChildScrollView(
                child: Column(
                  children: [
                    _cardTypeHint(),
                    _cardInfoWidget(),
                  ],
                ),
              )),
              _bottomButtion(),
            ],
          ).intoPadding(
              padding: EdgeInsets.only(bottom: Platform.isAndroid ? 12 : 32)),
        ),
      ),
    );
  }

  ///申请状态提示
  Widget _cardTypeHint() {
    return Visibility(
      visible: widget.status.isNotNullOrEmpty,
      child: Container(
        decoration: BoxDecoration(
            color: isProcess(widget.status)
                ? context.cvColors().orangeA10
                : context.cvColors().redA10),
        child: Row(
          children: [
            SvgPicture.asset(isProcess(widget.status)
                ? context.asset(MsximageAsset.assetSvgMsxJucardIcJucardAppling)
                : context.asset(MsximageAsset.assetSvgMsxJucardJcJucardApplyFailed)),
            const SizedBox(
              width: 4,
            ),
            Text(
              isProcess(widget.status)
                  ? context.l10n().msx_card_appling_hint
                  : widget.errorHint ?? '',
              style: context.cvColors().textFirst.s12W400,
            )
          ],
        ).intoPadding(
            padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8)),
      ),
    );
  }

  bool isProcess(String? status) {
    return (widget.status == MSX_CARD_STATUS_INIT ||
        widget.status == MSX_CARD_STATUS_APPROVED);
  }

  ///卡片信息
  Widget _cardInfoWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Text(
            context.l10n().msx_card_location_info,
            style: context.cvColors().textFirst.s16W600,
          ),
        ),

        ///居住国家，城市
        _getTwoTextWidget(
            context.l10n().msx_card_live_country, context.l10n().msx_card_city),
        _cardApplyWidget(false,
            leftStr: _mController.liveCountry.value,
            leftHint: context.l10n().msx_card_live_country,
            rightHint: context.l10n().msx_card_city_hint,
            controllerRight: _mController.applyMSXCardExt.value?.cityCler,
            onLeftClick: () {
          _mController.onChangeCountry(context, 1);
        }, onRightChangeListener: (text) {
          _mController.applyMSXCardRequest.value.city = text;
          _mController.checkCanApply();
        }),

        ///街道地址
        _getTwoTextWidget(
          context.l10n().msx_card_street_address,
          null,
        ),
        _cardApplyWidget(true,
            leftHint: context.l10n().msx_card_input_street_address,
            isShowRightWidget: false,
            controllerLeft: _mController.applyMSXCardExt.value
                ?.streetAddressCler, onLeftChangeListener: (text) {
          _mController.applyMSXCardRequest.value.line1 = text;
          _mController.checkCanApply();
        }),

        ///详细地址
        _getTwoTextWidget(
          context.l10n().msx_card_address_des,
          null,
        ),
        _cardApplyWidget(true,
            leftHint: context.l10n().msx_card_input_address_des,
            isShowRightWidget: false,
            controllerLeft: _mController.applyMSXCardExt.value?.addressCler,
            onLeftChangeListener: (text) {
          _mController.applyMSXCardRequest.value.line2 = text;
          _mController.checkCanApply();
        }),

        Padding(
          padding: const EdgeInsets.only(bottom: 16.0, top: 16),
          child: Text(
            context.l10n().msx_card_identity_info,
            style: context
                .font16()
                .copyWith(fontWeight: MSXFontWeightXT.w600, height: 24 / 16),
          ),
        ),

        ///所属国籍
        _getTwoTextWidget(context.l10n().msx_card_citizenship, null),
        _cardApplyWidget(
          false,
          isRightInput: false,
          leftStr: _mController.nation.value.isNotNullOrEmpty
              ? _mController.nation.value
              : context.l10n().msx_card_citizenship,
          isShowRightWidget: false,
          onLeftClick: () {
            _mController.onChangeCountry(context, 2);
          },
        ),

        ///中文名称
        Visibility(
            visible: _mController.applyMSXCardRequest.value.countryAlpha3
                    ?.toUpperCase() ==
                'CHN',
            child: Column(
              children: [
                _getTwoTextWidget(context.l10n().msx_card_last_name_cn,
                    context.l10n().msx_card_first_name_cn),
                _cardApplyWidget(true,
                    isRightInput: true,
                    leftHint: context.l10n().msx_card_last_name_cn,
                    rightHint: context.l10n().msx_card_first_name_cn,
                    leftTextInputType: TextInputType.text,
                    rightTextInputType: TextInputType.text,
                    controllerLeft:
                        _mController.applyMSXCardExt.value?.firstNickCler,
                    controllerRight: _mController.applyMSXCardExt.value
                        ?.lastNickCler, onLeftChangeListener: (text) {
                  _mController.applyMSXCardRequest.value.firstNameCn = text;
                }, onRightChangeListener: (text) {
                  _mController.applyMSXCardRequest.value.lastNameCn = text;
                }),
              ],
            )),

        ///英文名称
        _getTwoTextWidget(context.l10n().msx_card_nick_en_last,
            context.l10n().msx_card_nick_en_first),
        _cardApplyWidget(true,
            leftHint: context.l10n().msx_card_nick_en_last,
            rightHint: context.l10n().msx_card_nick_en_first,

            ///只输入英文
            leftInputFormatter:
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
            rightInputFormatter:
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
            controllerLeft: _mController.applyMSXCardExt.value?.enNameClerFirst,
            controllerRight: _mController.applyMSXCardExt.value?.enNameClerLast,
            onLeftChangeListener: (text) {
          _mController.applyMSXCardRequest.value.firstName = text;
          _mController.checkCanApply();
        }, onRightChangeListener: (text) {
          _mController.applyMSXCardRequest.value.lastName = text;
          _mController.checkCanApply();
        }),

        ///证件类型
        _getTwoTextWidget(context.l10n().primary_card_name, null),
        _cardApplyWidget(false,
            leftStr: _mController.certificateType == MSX_CARD_TYPE_NATIONALID
                ? context.l10n().kyc_id_card
                : context.l10n().kyc_passport_name,
            isShowRightWidget: false, onLeftClick: () {
          _mController.onChangeCardType(context);
        }),

        ///证件号
        _getTwoTextWidget(context.l10n().primary_card_number, null),
        _cardApplyWidget(true,
            leftHint: context.l10n().msx_card_input_card_number,
            isShowRightWidget: false,
            controllerLeft: _mController.applyMSXCardExt.value?.IdNumberCler,
            onLeftChangeListener: (text) {
          _mController.applyMSXCardRequest.value.idNumber = text;
          _mController.checkCanApply();
        }),

        ///出生日期
        _getTwoTextWidget(context.l10n().msx_card_apply_birthday, null),
        _cardApplyWidget(
          false,
          isRightInput: false,
          isShowRightWidget: false,
          leftStr: _mController.birthDate.value.isNullOrEmpty
              ? context.l10n().msx_card_apply_birthday
              : _mController.birthDate.value,
          onLeftClick: () {
            _mController.onChangeDatePicker(context);
          },
        ),

        ///证件图片
        _getTwoTextWidget(context.l10n().msx_card_primary_img, null),
        photoUpload(),
        const SizedBox(
          height: 8,
        ),
        Text(
          context.l10n().msx_card_upload_card_limit,
          style:
              context.font12().copyWith(color: context.cvColors().textThird),
        ),

        Padding(
          padding: const EdgeInsets.only(bottom: 16.0, top: 32),
          child: Text(
            context.l10n().c2c_contact_way,
            style: context
                .font16()
                .copyWith(fontWeight: MSXFontWeightXT.w600, height: 24 / 16),
          ),
        ),

        ///手机号
        _getTwoTextWidget(context.l10n().msx_card_phone_number, null),
        msxCardPhoneWidget(
            context,
            _mController.sendPhoneCodeButton.value,
            _mController.phoneCountryCode.value,
            _mController.applyMSXCardExt.value?.phoneCler,
            _mController.applyMSXCardExt.value?.phoneCodeCler, (country) {
          setState(() {
            ///区域号
            _mController.phoneCountryCode.value = country.code;
            _mController.applyMSXCardRequest.value.areaCode =
                _mController.phoneCountryCode.value;
            _mController.checkCanApply();
          });
        }, (phoneNumber) {
          ///手机号
          _mController.applyMSXCardRequest.value.phone = phoneNumber;
          _mController.checkCanApply();
        }, (verificationCode) {
          ///验证码
          _mController.applyMSXCardRequest.value.validateCode = verificationCode;
          _mController.checkCanApply();
        }, () {
          ///倒计时结束才可以点击
          if (_mController.countdown == 60) {
            _mController.sendPhoneCode(context);
          }
        }, _mController.widgetEnable.value),
        const SizedBox(
          height: 8,
        ),
      ],
    ).intoPadding(padding: const EdgeInsets.only(left: 16, right: 16, top: 12));
  }

  ///底部框
  Widget _bottomButtion() {
    return (widget.status.isEmptyOrNull)
        ? Container(
            width: double.infinity,
            child: Column(
              children: [
                const SizedBox(
                  height: 12,
                ),
                Row(
                  children: [
                    Text(context.l10n().msx_card_card_fee,
                        style: context.font14()),
                    Text('0 USDT',
                        style: context
                            .font14()
                            .copyWith(fontWeight: MSXFontWeightXT.w700)),
                    const SizedBox(
                      width: 8,
                    ),
                    Stack(
                      children: [
                        Text('5 USDT',
                            style: context.font14().copyWith(
                                decoration: TextDecoration.lineThrough,
                                color: context.cvColors().textDisable)),
                        Positioned(
                          top: 10,
                          child: Container(
                            width: 40,
                            height: 1,
                          ),
                        ),
                      ],
                    )
                  ],
                ),
                const SizedBox(
                  height: 12,
                ),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (_mController.widgetEnable.value) {
                            XCMToast.success(context.l10n().share_save_success);
                            MSXCardPrefs.setApplyInfo(
                                _mController.applyMSXCardRequest.toJson());
                            context.popHybrid();
                          }
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius: BorderRadius.circular(100)),
                          child: Center(
                            child: Text(
                              context.l10n().msx_card_save_and_exit,
                              style: context
                                  .font16()
                                  .copyWith(fontWeight: MSXFontWeightXT.w500),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      width: 16,
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          if (_mController.canApply.value &&
                              _mController.widgetEnable.value) {
                            _mController.applyMSXCard(context);
                          }
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                              color: _mController.canApply.value
                                  ? context.cvColors().main
                                  : context.cvColors().bgDisable,
                              borderRadius: BorderRadius.circular(100)),
                          child: Center(
                            child: Text(
                              context.l10n().submit_applications,
                              style: context.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.w500,
                                  color: _mController.canApply.value
                                      ? context.cvColors().white
                                      : context.cvColors().textDisable),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ).intoPadding(
            padding: const EdgeInsets.only(
            left: 20,
            right: 20,
          ))
        : Column(
            children: [
              const SizedBox(
                height: 12,
              ),
              Row(
                children: [
                  Text(context.l10n().msx_card_card_fee, style: context.font14()),
                  Text('0 USDT',
                      style: context
                          .font14()
                          .copyWith(fontWeight: MSXFontWeightXT.w700)),
                  const SizedBox(
                    width: 8,
                  ),
                  Stack(
                    children: [
                      Text('5 USDT',
                          style: context.font14().copyWith(
                              color: context.cvColors().textThird)),
                      Positioned(
                        top: 10,
                        child: Container(
                          width: 40,
                          height: 1,
                        ),
                      ),
                    ],
                  )
                ],
              ),
              const SizedBox(
                height: 12,
              ),
              Container(
                width: double.infinity,
                child: InkWell(
                  onTap: () {
                    if (_mController.canApply.value &&
                        _mController.widgetEnable.value) {
                      MSXLoading.show();
                      _mController.applyMSXCard(context);
                    }
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                        color: widget.status == MSX_CARD_STATUS_INIT||widget.status==MSX_CARD_STATUS_APPROVED
                            ? context.cvColors().divideFirstLine
                            : _mController.canApply.value
                                ? context.cvColors().main
                                : context.cvColors().divideFirstLine,
                        borderRadius: BorderRadius.circular(100)),
                    child: Center(
                      child: Text(
                        (widget.status == MSX_CARD_STATUS_INIT||widget.status==MSX_CARD_STATUS_APPROVED)
                            ? context.l10n().partner_jc_apply_auding
                            : context.l10n().msx_card_reapply,
                        style: context.font15().copyWith(
                            color: context.cvColors().white,
                            fontWeight: MSXFontWeightXT.w500),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ).intoPadding(
            padding: const EdgeInsets.only(
            left: 20,
            right: 20,
          ));
  }

  ///证件图片
  Widget photoUpload() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () {
                  //前置图片
                  takePic(1);
                },
                child: _mController.documentFront.value.isNullOrEmpty
                    ? Container(
                        width: double.infinity,
                        height: 100,
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: context.cvColors().bgInput),
                        child: Center(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SvgPicture.asset(
                                  width: 15,
                                  height: 15,
                                  context.asset(MsximageAsset.assetSvgMsxJucardJcAddPic,noDark: true)),
                              const SizedBox(
                                height: 8,
                              ),
                              Text(
                                _mController.certificateType.value ==
                                        MSX_CARD_TYPE_PASSPORT
                                    ? context.l10n().front_of_passport
                                    : context.l10n().front_of_id_card,
                                style: context.cvColors().textThird.s12W400,
                              )
                            ],
                          ),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        height: 100,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: MSXJCNetWorkImage(
                            _mController.documentFront.value ?? '',
                            fit: BoxFit.cover,
                            placeholderWidget: Container(
                              width: double.infinity,
                              height: 120,
                              color: context.cvColors().bgFirst,
                              alignment: Alignment.center,
                              child: Text(
                                context.l10n().pic_is_loading,
                                style: context.h3().copyWith(
                                    color: context.cvColors().textThird),
                              ),
                            )),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(
          width: 12,
        ),
        Expanded(
          child: Visibility(
              visible:
                  _mController.certificateType.value == MSX_CARD_TYPE_NATIONALID,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () {
                      //后置图片
                      takePic(2);
                    },
                    child: _mController.documentBack.value.isNullOrEmpty
                        ? Container(
                            width: double.infinity,
                            height: 100,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: context.cvColors().bgInput),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SvgPicture.asset(
                                      width: 15,
                                      height: 15,
                                      context
                                          .asset(MsximageAsset.assetSvgMsxJucardJcAddPic,noDark: true)),
                                  const SizedBox(
                                    height: 8,
                                  ),
                                  Text(
                                    context.l10n().back_of_id_card,
                                    style:
                                        context.cvColors().textThird.s12W400,
                                  )
                                ],
                              ),
                            ),
                          )
                        : Container(
                            width: double.infinity,
                            height: 100,
                            clipBehavior: Clip.hardEdge,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: MSXJCNetWorkImage(
                                _mController.documentBack.value ?? '',
                                fit: BoxFit.cover,
                                placeholderWidget: Container(
                                  width: double.infinity,
                                  height: 120,
                                  color: context.cvColors().bgFirst,
                                  alignment: Alignment.center,
                                  child: Text(
                                    context.l10n().pic_is_loading,
                                    style: context.h3().copyWith(
                                        color: context.cvColors().textThird),
                                  ),
                                )),
                          ),
                  ),
                ],
              )),
        )
      ],
    );
  }

  ///选择照片
  void takePic(int mType) {
    if (!_mController.widgetEnable.value) return;
    showActionChooseBottomSheet(context, actions: [
      context.l10n().photograph,
      context.l10n().copytrade_photo_album
    ], itemClicked: (value) {
      switch (value) {
        case 0:
          _mController.imagePickerUtil.value.getImageFromCamera(context,
              callback: () {
            (value == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
                .permissionSettingPrompt(context);
          }).then((value) {
            setListFile(filePath: value.path, file: value, type: mType);
          });
          break;
        case 1:
          _mController.imagePickerUtil.value
              .getImageFromGallery()
              .then((value) {
            MSXP2pTemporaryVariables().checkFileType(value.path).then((type) {
              type?.let((self) {
                setListFile(filePath: value.path, file: value, type: mType);
              });
            });
          });
          break;
      }
    });
  }

  /// 上传图片
  void setListFile({String? filePath, File? file, int? type}) {
    if (MSXP2pTemporaryVariables().getFileLength(file: file) > 1) {
      XCMToast.warning(context.l10n().file_max_size_limit.format(['1M']));
      return;
    }

    uploadFile(filePath: filePath, type: type);
  }

  void uploadFile({String? filePath, int? type}) {
    MSXLoading.show();
    if (filePath != null) {
      MSXCardRepository().upLoadFile(filePath: filePath).then((value) {
        MSXLoading.dismiss();
        setState(() {
          if (type == 1) {
            _mController.documentFront.value = value;
            _mController.applyMSXCardRequest.value.documentFront = value;
          } else {
            _mController.documentBack.value = value;
            _mController.applyMSXCardRequest.value.documentBack = value;
          }
        });
        _mController.checkCanApply();
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  ///卡片申请
  Widget _cardApplyWidget(
    bool isLeftInput, {
    bool isRightInput = true,
    String? leftStr = '',
    String rightHint = '',
    String leftHint = '',
    String? rightStr = '',
    bool isShowRightWidget = true,
    VoidCallback? onLeftClick,
    VoidCallback? onRightClick,
    TextEditingController? controllerLeft,
    TextEditingController? controllerRight,
    ValueChanged<String>? onLeftChangeListener,
    ValueChanged<String>? onRightChangeListener,
    FilteringTextInputFormatter? leftInputFormatter,
    FilteringTextInputFormatter? rightInputFormatter,
    TextInputType? leftTextInputType,
    TextInputType? rightTextInputType,
  }) {
    return Row(
      children: [
        Expanded(
            child: Container(
          padding: const EdgeInsets.only(left: 8, right: 8),
          height: 48,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              color: context.cvColors().bgInput),
          child: isLeftInput
              ? TextField(
                  enabled: _mController.widgetEnable.value,
                  keyboardType: leftTextInputType,
                  inputFormatters: [
                    if (leftInputFormatter != null) leftInputFormatter,
                  ],
                  controller: controllerLeft ?? TextEditingController(),
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: _mController.widgetEnable.value
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird),
                  onChanged: (text) {
                    if (onLeftChangeListener != null) {
                      onLeftChangeListener(text);
                    }
                  },
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: leftHint,
                      hintStyle: context.cvColors().textThird.s14W500))
              : InkWell(
                  onTap: () {
                    if (!isLeftInput && _mController.widgetEnable.value)
                      onLeftClick!();
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          leftStr.isNotNullOrEmpty ? leftStr ?? '' : leftHint,
                          style: context.font14().copyWith(
                              fontWeight: MSXFontWeightXT.w500,
                              color: _mController.widgetEnable.value
                                  ? leftStr.isNotNullOrEmpty
                                      ? context.cvColors().textFirst
                                      : context.cvColors().textThird
                                  : context.cvColors().textThird),
                        ),
                      ),
                      context.walletDropDownImage()
                    ],
                  ),
                ),
        )),
        Visibility(
          visible: isShowRightWidget,
          child: const SizedBox(
            width: 12,
          ),
        ),
        Visibility(
          visible: isShowRightWidget,
          child: Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.only(left: 16, right: 16),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: context.cvColors().bgSecond),
              child: isRightInput
                  ? TextField(
                      enabled: _mController.widgetEnable.value,
                      keyboardType: rightTextInputType,
                      inputFormatters: [
                        if (rightInputFormatter != null) rightInputFormatter,
                      ],
                      controller: controllerRight ?? TextEditingController(),
                      style: context.font14().copyWith(
                          fontWeight: MSXFontWeightXT.w500,
                          color: _mController.widgetEnable.value
                              ? context.cvColors().textFirst
                              : context.cvColors().textThird),
                      onChanged: (text) {
                        if (onRightChangeListener != null &&
                            _mController.widgetEnable.value) {
                          onRightChangeListener(text);
                        }
                      },
                      decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: rightHint,
                          hintStyle: context.cvColors().textThird.s14W500))
                  : InkWell(
                      onTap: () {
                        if (!isRightInput && _mController.widgetEnable.value)
                          onRightClick!();
                      },
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              rightStr ?? '',
                              style: context.font14().copyWith(
                                  fontWeight: MSXFontWeightXT.w500,
                                  color: _mController.widgetEnable.value
                                      ? context.cvColors().textFirst
                                      : context.cvColors().textThird),
                            ),
                          ),
                          context.walletDropDownImage()
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ],
    ).intoPadding(padding: const EdgeInsets.only(bottom: 16.0));
  }

  ///二个Title文案
  Widget _getTwoTextWidget(String leftStr, String? rightStr) {
    return Row(
      children: [
        Expanded(
            child: Text(
          leftStr,
          style: context.cvColors().textFirst.s14W400,
        )),
        const SizedBox(
          width: 12,
        ),
        Visibility(
            visible: rightStr != null,
            child: Expanded(
                child: Text(
              rightStr ?? '',
              style: context.cvColors().textFirst.s14W400,
            ))),
      ],
    ).intoPadding(padding: const EdgeInsets.only(bottom: 4));
  }
}
