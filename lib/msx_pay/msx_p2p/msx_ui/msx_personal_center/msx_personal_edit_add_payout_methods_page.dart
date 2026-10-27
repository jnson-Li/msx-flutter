import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'dart:io';
import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_image_picker_util.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_c2c_crypto_list_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_currency_select_alert.dart';

typedef ItemClickListener = Function();

class MSXPersonalEditAddPayoutMethodsPage extends StatefulWidget {
  final MSXEditAddPayoutMethodsModel? methodsModel;

  const MSXPersonalEditAddPayoutMethodsPage({
    super.key,
    required this.methodsModel,
  });

  @override
  State<MSXPersonalEditAddPayoutMethodsPage> createState() =>
      MSXPersonalEditAddPayoutMethodsPageState();
}

class MSXPersonalEditAddPayoutMethodsPageState
    extends State<MSXPersonalEditAddPayoutMethodsPage> {
  /// 真实姓名
  String realName = "";

  /// 创建一个控制器列表来存储所有 TextEditingController
  final List<TextEditingController> _controllers = [];

  /// 图片上传相关
  final MSXImagePickerUtil _imagePickerUtil = MSXImagePickerUtil();
  final List<String> _imageRouth = [];

  /// 编辑、添加数据类
  MSXEditAddPayoutMethodsModel? methods;
  bool isOldVersion = false;
  final _p2pRepository = MSXP2pRepository();
  List<MSXCurrencyListModel>? _allCurrencyList; //法币总列表
  MSXCurrencyListModel? _currentFait;

  //收款方式
  List<MSXAllPaymentMethodModel> _allMethodList = [];
  List<MSXAllPaymentMethodModel> _methodList = [];
  MSXAllPaymentMethodModel _currentMethod = MSXAllPaymentMethodModel();
  var canGoNext = false;

  @override
  void initState() {
    super.initState();
    methods = widget.methodsModel;
    //兼容旧版本 如果无methods收款方式通过法币获取
    if (methods != null &&
        methods?.columns != null &&
        methods?.columns!.isNotEmpty == true) {
      _settingColumns();
      isOldVersion = true;
    } else {
      isOldVersion = false;
      requestFaitAndMethods();
    }
    getUserRealName();
  }

  void getUserRealName() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        realName = value?.realName ?? "";
      });
    });
  }

  void requestFaitAndMethods() async {
    EasyLoading.show();
    await _p2pRepository.getPaymentCurrencyList().then((value) {
      setState(() {
        _allCurrencyList = value;
        _currentFait = _allCurrencyList
            ?.firstWhereOrNull((element) => element.enName == 'CNY');
        if (_currentFait == null) {
          _currentFait = _allCurrencyList?.first;
        }
      });
    }).onError((error, stackTrace) {});
    await MSXP2pRepository().getAllPayConfigList().then((value) {
      setState(() {
        if (value != null) {
          _allMethodList = value;
        }
      });
    }).onError((error, stackTrace) {});
    setState(() {
      var list = _allMethodList.filter((_element) {
        if (_element.supportCurrency == null) {
          return false;
        }
        return _element.supportCurrency!
            .toUpperCase()
            .contains(_currentFait?.enName?.toUpperCase() ?? '');
      }).toList();
      _methodList = list;
    });
    EasyLoading.dismiss();
  }

  void _settingColumns() {
    // 初始化所有 TextEditingController 并将其添加到列表中
    _controllers.clear();
    for (int i = 0; i < methods!.columns!.length; i++) {
      _controllers.add(TextEditingController());
      _imageRouth.add("");
    }

    /// 编辑收款方式，回显数据
    if (methods!.editId.isNotNullOrBlank) {
      for (int i = 0; i < methods!.columns!.length; i++) {
        if (methods!.columns![i].columnValue.isNotNullOrBlank) {
          setState(() {
            if (methods!.columns?[i].type == 1) {
              _controllers[i].text = methods!.columns![i].columnValue ?? "";
            } else {
              _imageRouth[i] = methods!.columns![i].columnValue ?? "";
            }
          });
        }
      }
    }
  }

  @override
  void dispose() {
    // 释放所有 TextEditingController
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // 获取所有 TextEditingController 的值
  void _getTextFieldsValues() {
    for (int i = 0; i < _controllers.length; i++) {
      if (methods!.columns?[i].type == 1) {

        methods!.columns?[i].columnValue = _controllers[i].text;
      }
    }
  }

  /// 上传图片
  void setListFile({String? filePath, File? file, required int index}) {
    if (MSXP2pTemporaryVariables().getFileLength(file: file) > 12) {
      XCMToast.warning(context.l10n().file_max_size_limit.format(['12000KB']));
      return;
    }

    uploadFile(filePath: filePath, index: index);
  }

  void uploadFile({String? filePath, required int index}) {
    MSXLoading.show();
    if (filePath != null) {
      MSXIdentityVerificationRepository()
          .upLoadFile(filePath: filePath)
          .then((value) {
        MSXLoading.dismiss();
        setState(() {
          _imageRouth[index] = value ?? "";
          methods!.columns?[index].columnValue = value;
          _checkMethods();
        });
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  void _checkMethods() {
    _getTextFieldsValues();

    /// 判断必须要上传的字段是否为空
    for (var element in methods!.columns ?? []) {
      if (element.isMust == 1 && element.columnValue?.isEmpty == true) {
        if (element.type == 1) {
          // XCMToast.error("${context.l10n().otc_input_remind}${element.columnName}");
          setState(() {
            canGoNext = false;
          });
        } else {
          // XCMToast.error(
          //     "${context.l10n().otc_upload_remind_toast}${element.columnName}");
          setState(() {
            canGoNext = false;
          });
        }
        return; // 这里可以正常退出整个 _checkMethods 方法
      }
    }
    setState(() {
      canGoNext = true;
    });
  }

  void _reuqestAddPayMethod() {
    /// 设置请求参数
    MSXEditAddPayoutMethodsRequest request = MSXEditAddPayoutMethodsRequest();
    request.id = methods?.editId;
    request.payId = methods?.payId;
    request.payName = methods?.payName;
    request.status = methods?.status;
    request.columns = methods!.columns;

    ///调用2fa
    getFaCheckItem(
            faBizType: MSXFaBizType.otcSavePayMethod.value,
            faCheckId: null,
            userName: null)
        .then((value) {
      MSXSecurityAuthenticationRouters()
          .flutterPushToAuth(context,
              faBizType: MSXFaBizType.otcSavePayMethod,
              model: value,
              puzzleValidateString: "")
          .then((faResultId) {
        if (faResultId != null && faResultId.isNotNullOrBlank) {
          /// 请求接口
          request.faResultId = faResultId;
          MSXP2pRepository()
              .editSaveP2pMethod(requestModel: request)
              .then((value) {
            XCMToast.success(context.l10n().success);
            context.popHybrid(true);
          });
        }
      });
    });
  }

  Widget photoUpload(int index) {
    return InkWell(
      onTap: () {
        showActionChooseBottomSheet(context, actions: [
          context.l10n().photograph,
          context.l10n().copytrade_photo_album
        ], itemClicked: (value) {
          switch (value) {
            case 0:
              _imagePickerUtil.getImageFromCamera(context, callback: () {
                (value == 0 ? MSXJCPermission.camera : MSXJCPermission.photos)
                    .permissionSettingPrompt(context);
              }).then((value) {
                setListFile(filePath: value.path, file: value, index: index);
              });
              break;
            case 1:
              _imagePickerUtil.getImageFromGallery().then((value) {
                MSXP2pTemporaryVariables().checkFileType(value.path).then((type) {
                  type?.let((self) {
                    setListFile(
                        filePath: value.path, file: value, index: index);
                  });
                });
              });
              break;
          }
        });
      },
      child: _imageRouth[index].isNullOrBlank
          ? Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: context.cvColors().bgSecond,
                border: Border(
                  bottom: BorderSide(
                    color: context.cvColors().bgStrokePrimaryLine,
                    width: 1,
                  ),
                ),
              ),
              child: Center(
                  child: SvgPicture.asset(
                      context.asset(
                        MsximageAsset.assetSvgMsxP2pUploadOtcPay,
                      ),
                      width: 32,
                      height: 32)),
            )
          : Container(
              width: 120,
              height: 120,
               clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              child: MSXJCNetWorkImage(
                _imageRouth[index],
                fit:BoxFit.fill,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> itemChildren = [];

    if (methods != null &&
        methods?.columns != null &&
        methods?.columns!.isNotEmpty == true) {
      for (int index = 0; index < methods!.columns!.length; index++) {
        var element = methods!.columns?[index];

        ///设置支付方式的信息项
        if ((index == 0 && isOldVersion) || (index != 0))
          itemChildren.add(const SizedBox(height: 16));
        itemChildren.add(Text(element?.columnName ?? "",
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst)));

        ///type == 1显示的是文案，否则是图片
        if (element?.type == 1) {
          itemChildren.add(const SizedBox(
            height: 12,
          ));
          itemChildren.add(Container(
            height: 48,
            padding: const EdgeInsets.only(left: 16, right: 16),
            // alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TextField(
              controller: _controllers[index],
              maxLines: 1,
              textInputAction: TextInputAction.next,
              textAlign: TextAlign.start,
              onChanged: (value) {
                _checkMethods();
              },
              style: context
                  .font14()
                  .copyWith(color: context.cvColors().textFirst),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintStyle: context.font14().copyWith(
                    color: context.cvColors().textDisable,
                    fontWeight: FontWeight.w400),
                hintText: element?.columnName,
              ),
            ),
          ));
        } else {
          itemChildren.add(const SizedBox(height: 8));
          itemChildren.add(photoUpload(index));
          itemChildren.add(const SizedBox(height: 8));
          itemChildren.add(Text(context.l10n().otc_upload_remind,
              style: context.font12().copyWith(
                    color: context.cvColors().textDisable,
                  )));
          itemChildren.add(const SizedBox(height: 10));
        }
      }
    }
    return Scaffold(
      appBar: MSXJCAppBar(
          title: methods?.editId == null
              ? context.l10n().otc_add_pay_method
              : context.l10n().otc_edit_pay_method),
      // resizeToAvoidBottomInset: false,
      body: Padding(
        padding: const EdgeInsets.only(left: 20, top: 12, right: 20),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                  child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isOldVersion) getOldLayout() else getNewLayout(),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: itemChildren,
                    ),
                  ],
                ),
              )),
              Column(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (methods?.status == 0) {
                          methods?.status = 1;
                        } else {
                          methods?.status = 0;
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Row(
                        children: [
                          SvgPicture.asset(
                              methods?.status == 1
                                  ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                                  : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                              width: 16,
                              height: 16,
                              colorFilter: ColorFilter.mode(
                                  context.cvColors().textFirst,
                                  BlendMode.srcATop)),
                          const SizedBox(width: 6),
                          Text(context.l10n().otc_add_card_used_in,
                              style: context.font14().copyWith(
                                  color: context
                                      .cvColors()
                                      .textSecond)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  MSXCommonButton(
                    enable: canGoNext,
                    context.l10n().confirm,
                    onTap: () {
                      if (canGoNext) {
                        _reuqestAddPayMethod();
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget getOldLayout() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: MSXUIConstants.px_20,
        ),
        Text(context.l10n().otc_true_name,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst)),
        const SizedBox(height: 12),
        Container(
          height: 48,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: context.cvColors().buttonDisabledColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(realName,
              style: context
                  .font16()
                  .copyWith(color: context.cvColors().textDisable)),
        ),
        const SizedBox(height: 20),
        Text(context.l10n().third_pay_method, style: context.font16()),
        const SizedBox(height: 12),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: context.cvColors().buttonDisabledColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: MSXJCNetWorkImage(
                  methods?.icon ?? "",
                  fit: BoxFit.fill,
                ),
              ),
              const SizedBox(width: 15),
              Text(methods?.payName ?? "",
                  style: context.font16().copyWith(
                      color: context.cvColors().textDisable)),
            ],
          ),
        ),
      ],
    );
  }

  bool RePayMethodShowHinde = true;

  Widget getNewLayout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        getItemView(
            context.l10n().c2c_choose_fiat, _currentFait?.enName, false, true,
            () {
          p2pCurrencySelect(context,
              selectedFait: _currentFait?.enName,
              isShowUserFait: false,
              title: context.l10n().c2c_choose_fiat,
              allCurrencyList: _allCurrencyList, tapBack: (value) {
            setState(() {
              _currentFait = value;
              var list = _allMethodList.filter((_element) {
                if (_element.supportCurrency == null) {
                  return false;
                }
                return _element.supportCurrency!
                    .toUpperCase()
                    .contains(_currentFait?.enName?.toUpperCase() ?? '');
              }).toList();
              _methodList = list;
            });
          });
        }),
        getItemView(context.l10n().otc_true_name, realName, false, false, null),
        getItemView(
            context.l10n().payment_method,
            _currentMethod.payName ?? context.l10n().otc_select_pay_method,
            false,
            true,
            showHinde: RePayMethodShowHinde,
            icon: methods?.icon ?? null, () {
          showPayMethods(context, _currentMethod, _methodList, (model) {
            setState(() {
              canGoNext = false;
              RePayMethodShowHinde = false;
              methods = MSXEditAddPayoutMethodsModel();
              _currentMethod = model;
              methods?.columns = _currentMethod.columns;
              methods?.editId = null;
              methods?.icon = _currentMethod.icon;
              methods?.payId = _currentMethod.id.toString();
              methods?.payName = _currentMethod.payName;
              methods?.status = 0;
              methods?.columns?.forEach((element) {
                element.columnValue = "";
                element.columnId = element.id;
              });
              _settingColumns();
            });
          });
        }),
      ],
    );
  }

  Widget getItemView(String title, String? inputValue, bool canUpdateInput,
      bool canSelect, ItemClickListener? listener,
      {bool showHinde = false, String? icon = null}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.font14(),
        ),
        const SizedBox(
          height: 8.0,
        ),
        Container(
          padding: const EdgeInsets.only(left: 16, right: 16),
          height: 48,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: context.cvColors().bgThird,
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              if (canSelect) {
                listener!();
              }
            },
            child: Row(
              children: [
                Visibility(
                  visible: icon != null,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: MSXJCNetWorkImage(
                        icon ?? '',
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(inputValue ?? '',
                      style: context.font14().copyWith(
                          color: canSelect && !showHinde
                              ? context.cvColors().textFirst
                              : context.cvColors().textThird)),
                ),
                Visibility(
                    visible: canSelect,
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxC2cTriangleDown,noDark: true),
                        colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn)
                    ))
              ],
            ),
          ),
        ),
        const SizedBox(
          height: 16,
        )
      ],
    );
  }
}
