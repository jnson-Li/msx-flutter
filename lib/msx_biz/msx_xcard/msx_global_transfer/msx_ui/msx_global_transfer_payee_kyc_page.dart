import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_dynamic_field_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_image_compression_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 全球速汇 - 收款人 KYC 录入与编辑页面
///
/// 严格对齐 Web 端 `src/view/global-transfer/payee-kyc.jsx` 与 `/Users/may/Downloads/ccc.png` 设计规范：
/// 1. 分为两步流程（步骤 1：按 `availableFieldParams` `fieldUserType === 'receiver'` 动态驱动的银行、基础与联系表单；步骤 2：证件照片上传）
/// 2. 顶部状态横线与步骤指示器、底部全圆角胶囊按钮参考 `ccc.png`
/// 3. 动态同步服务端必填项、`fixedValue` 只读值、自动货币填充、`receiverBankState -> receiverBankCity` 级联城市加载及 `receiverIdType` 的 `valueId` 提交契约
/// 4. 证件照片根据证件类型（护照/身份证）动态渲染对应上传卡片与占位图，通过 `/ex/user/file/upload` (`type=XCARD`) 上传
class MSXGlobalTransferPayeeKycPage extends StatefulWidget {
  final Map<String, dynamic>? arguments;
  final MSXGlobalTransferRepository? repository;
  final ImagePicker? imagePicker;
  final MSXKycImagePrepareHandler? imagePrepareHandler;

  const MSXGlobalTransferPayeeKycPage({
    Key? key,
    this.arguments,
    this.repository,
    this.imagePicker,
    this.imagePrepareHandler,
  }) : super(key: key);

  @override
  State<MSXGlobalTransferPayeeKycPage> createState() =>
      _MSXGlobalTransferPayeeKycPageState();
}

class _MSXGlobalTransferPayeeKycPageState
    extends State<MSXGlobalTransferPayeeKycPage> {
  late final MSXGlobalTransferRepository _repository;
  late final ImagePicker _picker;
  late final String _payoutCurrency;
  late final bool _shouldLoadRemoteFields;
  Map<String, dynamic>? _payeeArg;
  Map<String, dynamic> _extData = <String, dynamic>{};

  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();

  int _currentStep = 1; // 当前步骤：1-表单填写，2-照片上传
  bool isSubmitting = false;
  bool _isLoadingFields = false;
  bool _fieldParamsLoadError = false;
  int _fieldParamsSeq = 0;
  int _bankCitySeq = 0;

  // 服务端动态下发的 receiver 字段定义、银行城市级联选项与字段多语言翻译字典
  List<Map<String, dynamic>> _dynamicFields = <Map<String, dynamic>>[];
  List<dynamic> _bankCityOptions = <dynamic>[];
  Map<String, dynamic> _fieldsTranslation = <String, dynamic>{};

  // 表单文本字段控制器与行内错误提示映射表
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _fieldErrors = {};

  // 照片本地文件、远程已上传 URL 路径与分槽位上传并发序号映射表
  final Map<String, File?> _localPhotos = {};
  final Map<String, String> _photoPaths = {};
  final Map<String, bool> _uploadingPhotos = {};
  final Map<String, int> _uploadSeq = {};

  // 页面创建时绑定的登录会话标识与事件订阅：防止账号被顶下线(401)或切换新账号后沿用/提交上一账号录入的收款人信息
  String _ownerUserId = '';
  String _ownerToken = '';
  bool _pendingExitOnSessionChange = false;
  bool _hasPoppedOnSessionChange = false;
  Animation<double>? _secondaryRouteAnimation;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXUserInfoUpdateEvent>? _userInfoUpdateSubscription;

  // 离线/未注入动态字段配置时的兜底字段定义
  static const List<Map<String, dynamic>> _fallbackFieldConfigs = [
    {
      'fieldName': 'receiverBankAccountType',
      'fieldUserType': 'receiver',
      'fieldType': 'select',
      'required': false,
      'section': 'bank',
    },
    {
      'fieldName': 'receiverBankAccountNumber',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': true,
      'section': 'bank',
    },
    {
      'fieldName': 'receiverBankName',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': true,
      'section': 'bank',
    },
    {
      'fieldName': 'receiverBankCode',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'bank',
    },
    {
      'fieldName': 'receiverBankBranchCode',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'bank',
    },
    {
      'fieldName': 'receiverFirstName',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': true,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverLastName',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': true,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverNativeFirstName',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverNativeLastName',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverIdType',
      'fieldUserType': 'receiver',
      'fieldType': 'select',
      'required': false,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverIdNumber',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'basic',
    },
    {
      'fieldName': 'receiverMobileAreaCode',
      'fieldUserType': 'receiver',
      'fieldType': 'area_code',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverMobileNumber',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverEmail',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverCountry',
      'fieldUserType': 'receiver',
      'fieldType': 'select',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverState',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverCity',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'contact',
    },
    {
      'fieldName': 'receiverAddress',
      'fieldUserType': 'receiver',
      'fieldType': 'text',
      'required': false,
      'section': 'contact',
    },
  ];

  static String _firstNonEmpty(Iterable<dynamic> candidates) {
    for (final raw in candidates) {
      final str = raw?.toString().trim() ?? '';
      if (str.isNotEmpty) return str;
    }
    return '';
  }

  /// 读取当前内存态登录用户的 userId，用于校验页面所属会话是否发生变化
  static String _currentSessionUserId() {
    return MSXUserInfoCase().getUserInfoCase?.userId?.toString().trim() ?? '';
  }

  /// 读取当前内存态登录用户的访问 Token（兼容 `MSXUserInfoCase` 与 `MSXRequest().userInfo`）
  static String _currentSessionToken() {
    final userToken = MSXUserInfoCase().getUserInfoCase?.token?.trim() ?? '';
    if (userToken.isNotEmpty) return userToken;
    return MSXRequest().userInfo?.token?.trim() ?? '';
  }

  /// 判断异常是否为登录态失效 (`401` / `MSXJCErrorType.unauthorized`)
  static bool _isUnauthorizedError(Object error) {
    if (MSXGlobalTransferRepository.isUnauthorizedUploadError(error)) {
      return true;
    }
    return error is MSXJCBizError &&
        error.type == MSXJCErrorType.unauthorized;
  }

  @override
  void initState() {
    super.initState();
    _ownerUserId = _currentSessionUserId();
    _ownerToken = _currentSessionToken();

    // 监听登录态切换与用户信息刷新事件：账号被挤下线或切换为其他账号登录时，立即清空上一账号残留表单并关闭历史 KYC 页
    _loginStatusSubscription = eventBus
        .on<MSXUserLoginStatusEvent>()
        .listen(_handleLoginStatusChanged);
    _userInfoUpdateSubscription = eventBus
        .on<MSXUserInfoUpdateEvent>()
        .listen(_handleUserInfoUpdated);

    final hasController = Get.isRegistered<MSXGlobalTransferController>();
    final ctrl = hasController ? Get.find<MSXGlobalTransferController>() : null;
    _repository =
        widget.repository ?? ctrl?.repository ?? MSXGlobalTransferRepository();
    _picker = widget.imagePicker ?? ImagePicker();
    _shouldLoadRemoteFields = widget.repository != null || hasController;

    // 安全提取传入的 payee 及 extData 参数（兼容 extData 为 Map 或 JSON 字符串）
    _payeeArg = widget.arguments?['payee'] is Map
        ? Map<String, dynamic>.from(widget.arguments!['payee'] as Map)
        : null;
    _extData = MSXKycDynamicFieldHelper.extractExtDataMap(_payeeArg);

    _payoutCurrency = _firstNonEmpty([
      widget.arguments?['payoutCurrency'],
      ctrl?.selectedCurrency.value?['payoutCurrency'],
      _payeeArg?['receiverCurrency'],
      _payeeArg?['payoutCurrency'],
      _extData['receiverCurrency'],
      _extData['payoutCurrency'],
      'AUD',
    ]);

    if (ctrl != null && ctrl.fieldsTranslation.isNotEmpty) {
      _fieldsTranslation = Map<String, dynamic>.from(ctrl.fieldsTranslation);
    }

    for (final conf in _fallbackFieldConfigs) {
      final key = conf['fieldName']!.toString();
      _controllers[key] =
          TextEditingController(text: _extractInitialFieldValue(key));
    }

    // 回显已有证件照片路径（按非空优先级读取 extData 与顶层字段，避免空字符串覆盖 cardPassportUrl）
    _photoPaths['frontPhotoPath'] = _firstNonEmpty([
      _extData['cardFrontUrl'],
      _extData['cardPassportUrl'],
      _payeeArg?['cardFrontUrl'],
      _payeeArg?['cardPassportUrl'],
    ]);
    _photoPaths['backPhotoPath'] = _firstNonEmpty([
      _extData['cardBackUrl'],
      _payeeArg?['cardBackUrl'],
    ]);
    _photoPaths['personPhotoPath'] = _firstNonEmpty([
      _extData['cardPersonUrl'],
      _payeeArg?['cardPersonUrl'],
    ]);

    if (_shouldLoadRemoteFields) {
      _loadDynamicFieldParams();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bindSecondaryRouteAnimation(ModalRoute.of(context));
  }

  /// 绑定当前路由的次级动画监听：当顶层压入的 `/login` 登录页被 `loginPop` 弹出且本页存在跨账号待退出标记时自动关闭本页
  void _bindSecondaryRouteAnimation(ModalRoute<dynamic>? route) {
    final nextAnim = route?.secondaryAnimation;
    if (identical(_secondaryRouteAnimation, nextAnim)) return;
    _secondaryRouteAnimation?.removeStatusListener(_onSecondaryRouteStatus);
    _secondaryRouteAnimation = nextAnim;
    _secondaryRouteAnimation?.addStatusListener(_onSecondaryRouteStatus);
  }

  void _onSecondaryRouteStatus(AnimationStatus status) {
    if (!mounted || !_pendingExitOnSessionChange) return;
    if (status == AnimationStatus.dismissed ||
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pendingExitOnSessionChange) {
          _tryPopAfterSessionChange();
        }
      });
    }
  }

  /// 校验当前全局会话是否仍属于打开该 KYC 页面时的同一账号与同一有效登录会话
  bool _isSessionStillOwned({String? incomingToken}) {
    if (_pendingExitOnSessionChange) return false;
    final currentUserId = _currentSessionUserId();
    final currentToken = (incomingToken != null && incomingToken.trim().isNotEmpty)
        ? incomingToken.trim()
        : _currentSessionToken();

    if (_ownerUserId.isNotEmpty || _ownerToken.isNotEmpty) {
      if (currentUserId.isEmpty && currentToken.isEmpty) {
        return false;
      }
      if (_ownerUserId.isNotEmpty &&
          currentUserId.isNotEmpty &&
          currentUserId != _ownerUserId) {
        return false;
      }
      if (_ownerToken.isNotEmpty &&
          currentToken.isNotEmpty &&
          currentToken != _ownerToken) {
        return false;
      }
      return true;
    }

    // 页面初始未记录到非空身份（例如离线测试桩或已登出态），一旦后续写入了新账号身份则视为会话变更
    if (currentUserId.isNotEmpty || currentToken.isNotEmpty) {
      return false;
    }
    return true;
  }

  void _handleLoginStatusChanged(MSXUserLoginStatusEvent event) {
    _handleAccountSessionChanged(
      shouldReloadRemoteFields: event.isLogin,
    );
  }

  void _handleUserInfoUpdated(MSXUserInfoUpdateEvent event) {
    if (!_isSessionStillOwned(incomingToken: event.accessToken)) {
      _handleAccountSessionChanged(
        incomingToken: event.accessToken,
        shouldReloadRemoteFields: true,
      );
    }
  }

  /// 账号被挤下线 (`401`)、退出登录或切换新账号时：
  /// 1. 立即使所有在途字段拉取、城市级联与图片上传序号失效；
  /// 2. 清空上一账号填写的全部文本控制器、已上传证件 URL、本地照片缓存及编辑态 `_payeeArg`；
  /// 3. 若页面处于路由栈中，在当前路由可见或顶层 `/login` 关闭后自动退回上级页面，杜绝跨账号残留与串号提交。
  void _handleAccountSessionChanged({
    String? incomingToken,
    bool shouldPopPage = true,
    bool shouldReloadRemoteFields = false,
  }) {
    _fieldParamsSeq++;
    _bankCitySeq++;
    for (final key in _uploadSeq.keys.toList()) {
      _uploadSeq[key] = (_uploadSeq[key] ?? 0) + 1;
    }

    final nextUserId = _currentSessionUserId();
    final nextToken = (incomingToken != null && incomingToken.trim().isNotEmpty)
        ? incomingToken.trim()
        : _currentSessionToken();
    _ownerUserId = nextUserId;
    _ownerToken = nextToken;

    if (nextUserId.isEmpty &&
        nextToken.isEmpty &&
        Get.isRegistered<MSXGlobalTransferController>()) {
      Get.find<MSXGlobalTransferController>().resetUserState();
    }

    if (!mounted) return;

    setState(() {
      _payeeArg = null;
      _extData = <String, dynamic>{};
      _currentStep = 1;
      isSubmitting = false;
      _isLoadingFields = false;
      _fieldParamsLoadError = false;
      _fieldErrors.clear();
      _bankCityOptions = <dynamic>[];
      _localPhotos.clear();
      _uploadingPhotos.updateAll((_, __) => false);
      _photoPaths.updateAll((_, __) => '');
      _photoPaths['frontPhotoPath'] = '';
      _photoPaths['backPhotoPath'] = '';
      _photoPaths['personPhotoPath'] = '';

      final dynamicFieldMap = <String, Map<String, dynamic>>{
        for (final f in _dynamicFields)
          if ((f['fieldName']?.toString() ?? '').isNotEmpty)
            f['fieldName']!.toString(): f,
      };
      for (final entry in _controllers.entries) {
        final field = dynamicFieldMap[entry.key];
        if (field != null && MSXKycDynamicFieldHelper.hasFixedValue(field)) {
          entry.value.text = field['fixedValue'].toString();
        } else if (MSXKycDynamicFieldHelper.isAutoCurrencyField(entry.key)) {
          entry.value.text = _payoutCurrency;
        } else {
          entry.value.text = '';
        }
      }
    });

    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    if (shouldPopPage) {
      _tryPopAfterSessionChange();
    }

    // 若当前作为独立根组件挂载（无上级路由可 pop）且新账号已登录，重新拉取新账号的动态字段配置
    if (!_hasPoppedOnSessionChange &&
        !_pendingExitOnSessionChange &&
        shouldReloadRemoteFields &&
        _shouldLoadRemoteFields) {
      _loadDynamicFieldParams();
    }
  }

  /// 安全关闭发生过账号切换的历史 KYC 页面（仅在当前路由位于栈顶时执行 `pop`，避免误关顶层 `/login` 页）
  void _tryPopAfterSessionChange() {
    if (_hasPoppedOnSessionChange || !mounted) return;
    final route = ModalRoute.of(context);
    final isCurrent = route?.isCurrent ?? true;
    if (isCurrent) {
      if (Navigator.of(context).canPop()) {
        _hasPoppedOnSessionChange = true;
        _pendingExitOnSessionChange = false;
        Navigator.of(context).pop();
      } else {
        _pendingExitOnSessionChange = false;
      }
    } else if (Navigator.of(context).canPop()) {
      _pendingExitOnSessionChange = true;
      _bindSecondaryRouteAnimation(route);
    }
  }

  /// 从编辑入参及 `extData` 中按别名兼容规则提取单个字段的初始回显值
  String _extractInitialFieldValue(String key) {
    final direct = _firstNonEmpty([_extData[key], _payeeArg?[key]]);
    if (direct.isNotEmpty) return direct;

    switch (key) {
      case 'receiverFirstName':
        return _firstNonEmpty([_payeeArg?['firstName']]);
      case 'receiverLastName':
        return _firstNonEmpty([_payeeArg?['lastName']]);
      case 'receiverNativeFirstName':
        return _firstNonEmpty(
            [_extData['nativeFirstName'], _payeeArg?['nativeFirstName']]);
      case 'receiverNativeLastName':
        return _firstNonEmpty(
            [_extData['nativeLastName'], _payeeArg?['nativeLastName']]);
      case 'receiverIdType':
        return _firstNonEmpty([_extData['idType'], _payeeArg?['idType']]);
      case 'receiverIdNumber':
        return _firstNonEmpty([_extData['idNumber'], _payeeArg?['idNumber']]);
      case 'receiverBankAccountType':
        return _firstNonEmpty(
            [_extData['bankAccountType'], _payeeArg?['bankAccountType']]);
      case 'receiverBankAccountNumber':
        return _firstNonEmpty([
          _extData['bankAccountNumber'],
          _payeeArg?['bankAccountNumber'],
          _extData['accountNo'],
          _payeeArg?['accountNo'],
        ]);
      case 'receiverBankBranchCode':
        return _firstNonEmpty([
          _extData['receiverBranchCode'],
          _payeeArg?['receiverBranchCode'],
          _extData['bankBranchCode'],
          _payeeArg?['bankBranchCode'],
          _extData['branchCode'],
          _payeeArg?['branchCode'],
        ]);
      case 'receiverCardValidDate':
        return _firstNonEmpty([
          _extData['cardValidDate'],
          _extData['documentExpiryDate'],
          _payeeArg?['cardValidDate'],
          _payeeArg?['documentExpiryDate'],
        ]);
      case 'receiverMobileAreaCode':
        return _firstNonEmpty([
          _extData['mobileAreaCode'],
          _payeeArg?['mobileAreaCode'],
          _payeeArg?['areaCode'],
        ]);
      case 'receiverMobileNumber':
        return _firstNonEmpty([
          _extData['mobileNumber'],
          _payeeArg?['mobileNumber'],
          _payeeArg?['mobile'],
        ]);
      case 'receiverEmail':
        return _firstNonEmpty([_extData['email'], _payeeArg?['email']]);
      case 'receiverCountry':
        return _firstNonEmpty([_extData['country'], _payeeArg?['country']]);
      case 'receiverState':
        return _firstNonEmpty([_extData['state'], _payeeArg?['state']]);
      case 'receiverCity':
        return _firstNonEmpty([_extData['city'], _payeeArg?['city']]);
      case 'receiverZipCode':
        return _firstNonEmpty([_extData['zipCode'], _payeeArg?['zipCode']]);
      case 'receiverAddress':
        return _firstNonEmpty([_extData['address'], _payeeArg?['address']]);
      case 'receiverDateOfBirth':
        return _firstNonEmpty(
            [_extData['dateOfBirth'], _payeeArg?['dateOfBirth']]);
      default:
        // 动态扩展字段通用去前缀兜底：例如 receiverBankName -> bankName、receiverBankState -> bankState
        if (key.startsWith('receiver') && key.length > 8) {
          final stripped = key[8].toLowerCase() + key.substring(9);
          return _firstNonEmpty([_extData[stripped], _payeeArg?[stripped]]);
        }
        return '';
    }
  }

  /// 拉取当前收款币种对应的动态表单定义 (`availableFieldParams`)、字段翻译与级联银行城市
  Future<void> _loadDynamicFieldParams() async {
    final seq = ++_fieldParamsSeq;
    setState(() {
      _isLoadingFields = true;
      _fieldParamsLoadError = false;
    });

    try {
      final res = await _repository.getAvailableFieldParams(<String, dynamic>{
        'payoutCurrency': _payoutCurrency,
        'transferType': '3',
        'payoutMethod': '1',
      });
      if (!mounted || seq != _fieldParamsSeq) return;

      final receiverFields = MSXKycDynamicFieldHelper.extractFieldParamsList(
        res,
        fieldUserType: 'receiver',
      );

      Map<String, dynamic> loadedTrans = _fieldsTranslation;
      try {
        final transRes = await _repository.getFieldsTranslation();
        final parsed =
            MSXKycDynamicFieldHelper.extractFieldsTranslationMap(transRes);
        if (parsed.isNotEmpty) {
          loadedTrans = parsed;
        }
      } catch (e) {
        debugPrint(
          '[MSXGlobalTransferPayeeKycPage] getFieldsTranslation fallback: ${e.runtimeType}',
        );
      }
      if (!mounted || seq != _fieldParamsSeq) return;

      String prefilledBankState = '';
      setState(() {
        _fieldsTranslation = loadedTrans;
        if (receiverFields.isNotEmpty) {
          _dynamicFields = receiverFields;
          for (final field in receiverFields) {
            final name = field['fieldName']!.toString();
            final ctrl = _controllers.putIfAbsent(
              name,
              () =>
                  TextEditingController(text: _extractInitialFieldValue(name)),
            );

            // 对齐 Web 端 payee-kyc.jsx：fixedValue 与货币字段强制采用系统值，历史回显值不覆盖
            if (MSXKycDynamicFieldHelper.hasFixedValue(field)) {
              ctrl.text = field['fixedValue'].toString();
            } else if (MSXKycDynamicFieldHelper.isAutoCurrencyField(name)) {
              ctrl.text = _payoutCurrency;
            } else if (field['selectValues'] is List &&
                ctrl.text.trim().isNotEmpty) {
              ctrl.text = MSXKycDynamicFieldHelper.normalizeStoredSelectValue(
                name,
                ctrl.text,
                field['selectValues'] as List,
              );
            }
          }
          _controllers.putIfAbsent(
            'receiverMobileAreaCode',
            () => TextEditingController(
                text: _extractInitialFieldValue('receiverMobileAreaCode')),
          );
          prefilledBankState =
              _controllers['receiverBankState']?.text.trim() ?? '';
        }
      });

      if (prefilledBankState.isNotEmpty) {
        await _loadBankCities(prefilledBankState);
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferPayeeKycPage] _loadDynamicFieldParams error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (mounted && seq == _fieldParamsSeq) {
        setState(() {
          _fieldParamsLoadError = true;
        });
      }
    } finally {
      if (mounted && seq == _fieldParamsSeq) {
        setState(() {
          _isLoadingFields = false;
        });
      }
    }
  }

  /// 根据已选 `receiverBankState` 级联加载 `receiverBankCity` 下拉选项（对齐 Web 端 `getBankCityList`）
  Future<void> _loadBankCities(String stateValue) async {
    final trimmed = stateValue.trim();
    final seq = ++_bankCitySeq;
    if (trimmed.isEmpty) {
      setState(() {
        _bankCityOptions = <dynamic>[];
      });
      return;
    }

    try {
      final res = await _repository.getAvailableBankCities(<String, dynamic>{
        'payoutCurrency': _payoutCurrency,
        'parentCodeId': trimmed,
      });
      if (!mounted || seq != _bankCitySeq) return;

      List<dynamic> cities = <dynamic>[];
      if (res is List) {
        cities = List<dynamic>.from(res);
      } else if (res is Map && res['data'] is List) {
        cities = List<dynamic>.from(res['data'] as List);
      }
      setState(() {
        _bankCityOptions = cities;
      });
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferPayeeKycPage] _loadBankCities error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
      }
    }
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    _userInfoUpdateSubscription?.cancel();
    _userInfoUpdateSubscription = null;
    _secondaryRouteAnimation?.removeStatusListener(_onSecondaryRouteStatus);
    _secondaryRouteAnimation = null;
    for (final c in _controllers.values) {
      c.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  /// 当前生效的表单字段列表：优先采用服务端 `availableFieldParams` 动态列表，并在包含 `receiverMobileNumber` 时前置区号选择项
  List<Map<String, dynamic>> get _activeFields {
    if (_dynamicFields.isEmpty) {
      return _fallbackFieldConfigs;
    }
    final result = <Map<String, dynamic>>[];
    final hasMobile =
        _dynamicFields.any((f) => f['fieldName'] == 'receiverMobileNumber');
    bool areaInserted = false;
    for (final field in _dynamicFields) {
      final name = field['fieldName']?.toString() ?? '';
      if (name == 'receiverMobileAreaCode') {
        continue;
      }
      if (hasMobile && !areaInserted && name == 'receiverMobileNumber') {
        result.add(<String, dynamic>{
          'fieldName': 'receiverMobileAreaCode',
          'fieldUserType': 'receiver',
          'fieldType': 'area_code',
          'required': true,
        });
        areaInserted = true;
      }
      result.add(field);
    }
    return result;
  }

  /// 获取 `receiverIdType` 字段关联的服务端下拉枚举列表
  List<dynamic> get _idTypeSelectValues {
    for (final f in _dynamicFields) {
      if (f['fieldName'] == 'receiverIdType' && f['selectValues'] is List) {
        return f['selectValues'] as List;
      }
    }
    if (Get.isRegistered<MSXGlobalTransferController>()) {
      final cached = Get.find<MSXGlobalTransferController>().idTypeSelectValues;
      if (cached.isNotEmpty) return cached;
    }
    return const <dynamic>[];
  }

  /// 判断当前收款人证件类型是否为护照（兼容服务端 `valueId` 与文本枚举）
  bool get _isPassport {
    final raw = _controllers['receiverIdType']?.text.trim() ?? '';
    return MSXKycDynamicFieldHelper.isPassportDocumentType(
      raw,
      _idTypeSelectValues,
    );
  }

  /// 更新指定字段值并处理级联清空与错误清理
  void _setFieldValue(String key, String value) {
    setState(() {
      final ctrl = _controllers.putIfAbsent(key, () => TextEditingController());
      ctrl.text = value;
      _fieldErrors.remove(key);
      // 对齐 Web 端 payee-kyc.jsx：切换 receiverBankState 时清空已选城市并重新加载城市下拉项
      if (key == 'receiverBankState') {
        _controllers['receiverBankCity']?.text = '';
        _fieldErrors.remove('receiverBankCity');
        _bankCityOptions = <dynamic>[];
      }
    });
    if (key == 'receiverBankState') {
      _loadBankCities(value);
    }
  }

  /// 步骤 1 全量动态字段校验并流转至步骤 2（对齐 Web 端 `validateAllFields`）
  void _handleNext() {
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }
    if (_isLoadingFields) return;
    if (_fieldParamsLoadError && _dynamicFields.isEmpty) {
      XCMToast.message(
          MSXGlobalTransferStrings.tr(context, 'load_failed_retry'));
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final errors = <String, String>{};
    String? firstError;

    // 逐项校验动态字段；当存在收款人手机号字段时同步校验手机区号非空
    for (final field in _activeFields) {
      final name = field['fieldName']?.toString() ?? '';
      if (name.isEmpty) continue;

      if (name == 'receiverMobileAreaCode') {
        final hasDynamicMobile =
            _dynamicFields.any((f) => f['fieldName'] == 'receiverMobileNumber');
        final isReq =
            hasDynamicMobile || MSXKycDynamicFieldHelper.isFieldRequired(field);
        final areaVal = _controllers[name]?.text.trim() ?? '';
        if (isReq && areaVal.isEmpty) {
          final err = MSXGlobalTransferStrings.tr(
            context,
            'field_payee_mobile_area_code_required',
          );
          errors[name] = err;
          firstError ??= err;
        }
        continue;
      }

      final val = _controllers[name]?.text ?? '';
      final err = MSXKycDynamicFieldHelper.validateField(
        context: context,
        field: field,
        value: val,
        payoutCurrency: _payoutCurrency,
        fieldsTranslation: _fieldsTranslation,
      );
      if (err != null && err.isNotEmpty) {
        errors[name] = err;
        firstError ??= err;
      }
    }

    setState(() {
      _fieldErrors
        ..clear()
        ..addAll(errors);
    });

    if (firstError != null) {
      XCMToast.message(firstError);
      return;
    }

    setState(() {
      _currentStep = 2;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  /// 返回步骤 1
  void _handlePrev() {
    setState(() {
      _currentStep = 1;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  /// 选取并上传照片
  Future<void> _pickAndUploadPhoto(String type) async {
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }
    // 弹出底部操作表供用户选择拍照或从相册选择
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: Text(MSXGlobalTransferStrings.tr(ctx, 'take_photo')),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: Text(
                    MSXGlobalTransferStrings.tr(ctx, 'choose_from_gallery')),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.close),
                title: Text(MSXGlobalTransferStrings.tr(ctx, 'cancel')),
                onTap: () => Navigator.of(ctx).pop(null),
              ),
            ],
          ),
        );
      },
    );

    if (source == null || !mounted) return;
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }

    final seq = (_uploadSeq[type] ?? 0) + 1;
    _uploadSeq[type] = seq;
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: MSXKycImageCompressionHelper.maxImageDimension,
        maxHeight: MSXKycImageCompressionHelper.maxImageDimension,
        imageQuality: MSXKycImageCompressionHelper.defaultPickImageQuality,
      );
      if (picked == null || !mounted || _uploadSeq[type] != seq) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }

      // 调用 App 网关统一文件上传接口 POST /ex/user/file/upload（type=XCARD），
      // 先更新本地预览图，超过 2MB 自动按 4080px + 2MB 目标压缩，上传成功写入远程 S3 URL，失败或过期请求安全清理状态
      final file = File(picked.path);
      setState(() {
        _localPhotos[type] = file;
        _uploadingPhotos[type] = true;
      });

      final rawBytes = await picked.readAsBytes();
      final prepareHandler = widget.imagePrepareHandler ??
          MSXKycImageCompressionHelper.prepareImageForUpload;
      final prepared = await prepareHandler(
        bytes: rawBytes,
        fileName: picked.name,
        mimeType: picked.mimeType,
      );
      if (!mounted || _uploadSeq[type] != seq) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }

      final fileUrl = await _repository.uploadXCardFile(
        bytes: prepared.bytes,
        fileName: prepared.fileName,
        mimeType: prepared.mimeType,
      );
      if (!mounted || _uploadSeq[type] != seq) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (fileUrl.isNotEmpty) {
        setState(() {
          _photoPaths['${type}Path'] = fileUrl;
        });
        XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'upload_success'));
      } else {
        setState(() {
          _localPhotos.remove(type);
          _photoPaths['${type}Path'] = '';
        });
        XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'upload_failed_retry'));
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferPayeeKycPage] upload photo ($type) error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (mounted && _uploadSeq[type] == seq) {
        setState(() {
          _localPhotos.remove(type);
          _photoPaths['${type}Path'] = '';
        });
        if (!MSXGlobalTransferRepository.isUnauthorizedUploadError(e)) {
          XCMToast.message(
              MSXGlobalTransferStrings.resolveUploadErrorToast(context, e));
        }
      }
    } finally {
      if (mounted && _uploadSeq[type] == seq) {
        setState(() {
          _uploadingPhotos[type] = false;
        });
      }
    }
  }

  /// 删除已上传或已选取的照片（同时递增槽位序号，防止历史在途上传回调回写）
  void _handleDeletePhoto(String type) {
    setState(() {
      _uploadSeq[type] = (_uploadSeq[type] ?? 0) + 1;
      _uploadingPhotos[type] = false;
      _localPhotos.remove(type);
      _photoPaths['${type}Path'] = '';
    });
  }

  /// 步骤 2 最终提交保存收款人 KYC（严格对齐 Web 端 `payee-kyc.jsx` `handleSubmit` 参数契约）
  Future<void> _handleSubmit() async {
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }
    final front = _photoPaths['frontPhotoPath'] ?? '';
    final back = _photoPaths['backPhotoPath'] ?? '';
    final person = _photoPaths['personPhotoPath'] ?? '';

    if (_isPassport) {
      if (front.isEmpty || person.isEmpty) {
        XCMToast.message(MSXGlobalTransferStrings.tr(
            context, 'please_upload_required_photos'));
        return;
      }
    } else {
      if (front.isEmpty || back.isEmpty || person.isEmpty) {
        XCMToast.message(MSXGlobalTransferStrings.tr(
            context, 'please_upload_required_photos'));
        return;
      }
    }

    setState(() => isSubmitting = true);
    try {
      final isEdit = _payeeArg != null && _payeeArg!['id'] != null;
      final Map<String, dynamic> data = <String, dynamic>{};

      if (isEdit) {
        final rawId = _payeeArg!['id'];
        data['id'] = int.tryParse(rawId.toString()) ?? rawId;
      }

      // 组装动态表单字段（过滤辅助字段 receiverMobileAreaCode，并将 receiverIdType 转换为服务端 valueId）
      if (_dynamicFields.isNotEmpty) {
        for (final field in _dynamicFields) {
          final name = field['fieldName']?.toString() ?? '';
          if (name.isEmpty || name == 'receiverMobileAreaCode') continue;
          String val;
          if (MSXKycDynamicFieldHelper.hasFixedValue(field)) {
            val = field['fixedValue'].toString();
          } else if (MSXKycDynamicFieldHelper.isAutoCurrencyField(name)) {
            val = _payoutCurrency;
          } else {
            val = _controllers[name]?.text.trim() ?? '';
          }
          if (name == 'receiverIdType') {
            val = MSXKycDynamicFieldHelper.resolveSubmitIdTypeValue(
              val,
              _idTypeSelectValues,
            );
          }
          data[name] = val;
        }
      } else {
        data['payoutCurrency'] = _payoutCurrency;
        for (final entry in _controllers.entries) {
          if (entry.key == 'receiverMobileAreaCode') continue;
          String text = entry.value.text.trim();
          if (text.isEmpty) continue;
          if (entry.key == 'receiverIdType' && _idTypeSelectValues.isNotEmpty) {
            text = MSXKycDynamicFieldHelper.resolveSubmitIdTypeValue(
              text,
              _idTypeSelectValues,
            );
          }
          data[entry.key] = text;
        }
      }

      data['receiverCurrency'] = _payoutCurrency;

      // 组装证件照片参数（与 Web 端规范对齐）
      if (_isPassport) {
        data['cardPassportUrl'] = front;
        data['cardPersonUrl'] = person;
      } else {
        data['cardFrontUrl'] = front;
        data['cardBackUrl'] = back;
        data['cardPersonUrl'] = person;
      }

      final res = isEdit
          ? await _repository.upsertClientReceiver(data)
          : await _repository.addClientReceiver(data);

      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }

      if (MSXKycDynamicFieldHelper.isBizWriteResponseSuccess(res)) {
        if (mounted) {
          XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'save_success'),
          );
        }
        // 联动刷新控制器的当前币种收款人列表与底部 Tab 全量收款人列表
        if (Get.isRegistered<MSXGlobalTransferController>()) {
          final ctrl = Get.find<MSXGlobalTransferController>();
          ctrl.fetchPayees(refresh: true, filterByCurrency: true);
          ctrl.fetchPayees(refresh: true, filterByCurrency: false);
        }
        if (mounted) {
          await Navigator.of(context).maybePop();
        }
      } else if (mounted) {
        final msg = (res is Map ? res['msg']?.toString().trim() : null);
        XCMToast.message(
          (msg != null && msg.isNotEmpty)
              ? msg
              : MSXGlobalTransferStrings.tr(context, 'save_failed_retry'),
        );
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferPayeeKycPage] _handleSubmit error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (mounted) {
        final toastMsg =
            MSXKycDynamicFieldHelper.resolveSubmitErrorToast(context, e);
        if (toastMsg != null && toastMsg.isNotEmpty) {
          XCMToast.message(toastMsg);
        }
      }
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  /// 获取指定动态下拉字段的选项数据源（处理 `receiverBankCity` 级联城市选项）
  List<dynamic> _resolveSelectValuesForField(Map<String, dynamic> field) {
    final key = field['fieldName']?.toString() ?? '';
    if (key == 'receiverBankCity' && _bankCityOptions.isNotEmpty) {
      return _bankCityOptions;
    }
    if (field['selectValues'] is List) {
      return field['selectValues'] as List;
    }
    if (key == 'receiverIdType') {
      return _idTypeSelectValues;
    }
    return const <dynamic>[];
  }

  /// 呼出通用动态下拉模态弹窗（支持账户类型、银行列表、证件类型、国家、级联银行省市及服务端枚举）
  Future<void> _showDynamicSelectPicker(
    Map<String, dynamic> field,
    String label,
  ) async {
    final key = field['fieldName']!.toString();
    final current = _controllers[key]?.text.trim() ?? '';
    final selectValues = _resolveSelectValuesForField(field);
    final options = MSXKycDynamicFieldHelper.buildSelectOptions(
      context: context,
      fieldName: key,
      selectValues: selectValues,
      fieldsTranslation: _fieldsTranslation,
    );
    if (options.isEmpty) return;

    final enableSearch =
        MSXKycDynamicFieldHelper.isCountryField(key) || options.length > 8;
    final res = await MSXKYCOptionsData.showKycSelectModal<String>(
      context: context,
      title: label,
      options: options,
      selectedValue: current,
      enableSearch: enableSearch,
      searchHint: MSXKycDynamicFieldHelper.resolveSelectModalSearchHint(
        context: context,
        fieldName: key,
        label: label,
      ),
    );
    if (res != null && mounted) {
      _setFieldValue(key, res);
    }
  }

  /// 呼出收款人手机区号下拉选择弹窗（带搜索过滤）
  Future<void> _showAreaCodePicker() async {
    final current = _controllers['receiverMobileAreaCode']?.text.trim();
    final res = await MSXKYCOptionsData.showKycSelectModal<String>(
      context: context,
      title:
          MSXGlobalTransferStrings.tr(context, 'field_payee_mobile_area_code'),
      options: MSXKYCOptionsData.getAreaCodeOptions(context),
      selectedValue: current,
      enableSearch: true,
    );
    if (res != null && mounted) {
      _setFieldValue('receiverMobileAreaCode', res);
    }
  }

  /// 呼出日期选择器（兼容动态下发的收款人出生日期/证件有效期字段）
  Future<void> _showDatePickerForField(String key) async {
    final now = DateTime.now();
    final isBirth = key.toLowerCase().contains('birth');
    final firstDate = isBirth ? DateTime(1900, 1, 1) : DateTime(2000, 1, 1);
    final lastDate = isBirth ? now : DateTime(2099, 12, 31);

    DateTime initialDate = isBirth ? DateTime(1990, 1, 1) : now;
    final existing = DateTime.tryParse(_controllers[key]?.text.trim() ?? '');
    if (existing != null &&
        !existing.isBefore(firstDate) &&
        !existing.isAfter(lastDate)) {
      initialDate = existing;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null && mounted) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      _setFieldValue(key, '$y-$m-$d');
    }
  }

  /// 判断步骤 2 是否已上传齐全所有必填照片
  bool get _isSubmitEnabled {
    final front = _photoPaths['frontPhotoPath'] ?? '';
    final back = _photoPaths['backPhotoPath'] ?? '';
    final person = _photoPaths['personPhotoPath'] ?? '';

    if (_isPassport) {
      return front.isNotEmpty && person.isNotEmpty;
    } else {
      return front.isNotEmpty && back.isNotEmpty && person.isNotEmpty;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pendingExitOnSessionChange &&
        (ModalRoute.of(context)?.isCurrent ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pendingExitOnSessionChange) {
          _tryPopAfterSessionChange();
        }
      });
    }
    final isEdit = _payeeArg != null;

    // 收款人页面脚手架结构：顶部导航栏、双步骤指示器、可滚动表单/证件区域以及底部常驻胶囊按钮栏
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: AppBar(
        title: Text(
          isEdit
              ? MSXGlobalTransferStrings.tr(context, 'modify')
              : MSXGlobalTransferStrings.tr(context, 'add_new_payee'),
          style: context.font18().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: context.cvColors().textFirst,
              ),
        ),
        centerTitle: true,
        backgroundColor: context.cvColors().bgFirst,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new,
              size: 18, color: context.cvColors().textFirst),
          onPressed: () {
            if (_currentStep == 2) {
              _handlePrev();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: Column(
          children: [
            // 顶部横条步骤指示器
            MSXTwoStepProgressWidget(currentStep: _currentStep),
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: _currentStep == 1
                    ? _buildStepOneForm(context)
                    : _buildStepTwoPhotos(context),
              ),
            ),
            // 底部常驻胶囊操作栏
            MSXStepBottomBar(
              currentStep: _currentStep,
              isSubmitting: isSubmitting,
              isSubmitEnabled: _currentStep == 1
                  ? (!_isLoadingFields &&
                      !(_fieldParamsLoadError && _dynamicFields.isEmpty))
                  : _isSubmitEnabled,
              onNext: _handleNext,
              onPrev: _handlePrev,
              onSubmit: _handleSubmit,
            ),
          ],
        ),
      ),
    );
  }

  /// 步骤 1：银行信息、基础信息与联系方式地址动态分组表单
  Widget _buildStepOneForm(BuildContext context) {
    if (_isLoadingFields && _dynamicFields.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: MSXLogoLoadingIndicator()),
      );
    }

    if (_fieldParamsLoadError && _dynamicFields.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Text(
              MSXGlobalTransferStrings.tr(context, 'load_failed_retry'),
              style: context.font14().copyWith(
                    color: context.cvColors().textSecond,
                  ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _loadDynamicFieldParams,
              child: Text(MSXGlobalTransferStrings.tr(context, 'retry')),
            ),
          ],
        ),
      );
    }

    final bankWidgets = _buildSectionFields('bank');
    final basicWidgets = _buildSectionFields('basic');
    final contactWidgets = _buildSectionFields('contact');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bankWidgets.isNotEmpty) ...[
            _buildSectionHeader('bank_info'),
            ...bankWidgets,
          ],
          if (basicWidgets.isNotEmpty) ...[
            if (bankWidgets.isNotEmpty) const SizedBox(height: 12),
            _buildSectionHeader('basic_info'),
            ...basicWidgets,
          ],
          if (contactWidgets.isNotEmpty) ...[
            if (bankWidgets.isNotEmpty || basicWidgets.isNotEmpty)
              const SizedBox(height: 12),
            _buildSectionHeader('contact_info'),
            ...contactWidgets,
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 步骤 2：证件照片上传区域
  Widget _buildStepTwoPhotos(BuildContext context) {
    // 照片上传区域：大标题、清晰度提示文案及细边框白底卡片
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          MSXGlobalTransferStrings.tr(context, 'kyc_upload_photos'),
          style: context.font22().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: context.cvColors().textFirst,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          MSXGlobalTransferStrings.tr(context, 'please_ensure_photo_quality'),
          style: context.font13().copyWith(
                color: const Color(0xFF9CA3AF),
              ),
        ),
        const SizedBox(height: 24),

        // 正面照片（护照为护照个人信息页）
        MSXDocumentUploadCard(
          title: _isPassport
              ? MSXGlobalTransferStrings.tr(context, 'passport_photo')
              : MSXGlobalTransferStrings.tr(context, 'id_card_front_photo'),
          isRequired: true,
          isPortrait: false,
          imageUrl: _photoPaths['frontPhotoPath'],
          localFile: _localPhotos['frontPhoto'],
          isUploading: _uploadingPhotos['frontPhoto'] ?? false,
          onTap: () => _pickAndUploadPhoto('frontPhoto'),
          onDelete: () => _handleDeletePhoto('frontPhoto'),
        ),
        const SizedBox(height: 24),

        // 证件反面照片（仅身份证等非护照证件展示）
        if (!_isPassport) ...[
          MSXDocumentUploadCard(
            title: MSXGlobalTransferStrings.tr(context, 'id_card_back_photo'),
            isRequired: true,
            isPortrait: false,
            imageUrl: _photoPaths['backPhotoPath'],
            localFile: _localPhotos['backPhoto'],
            isUploading: _uploadingPhotos['backPhoto'] ?? false,
            onTap: () => _pickAndUploadPhoto('backPhoto'),
            onDelete: () => _handleDeletePhoto('backPhoto'),
          ),
          const SizedBox(height: 24),
        ],

        // 人像照片
        MSXDocumentUploadCard(
          title: MSXGlobalTransferStrings.tr(context, 'portrait_photo'),
          isRequired: true,
          isPortrait: true,
          imageUrl: _photoPaths['personPhotoPath'],
          localFile: _localPhotos['personPhoto'],
          isUploading: _uploadingPhotos['personPhoto'] ?? false,
          onTap: () => _pickAndUploadPhoto('personPhoto'),
          onDelete: () => _handleDeletePhoto('personPhoto'),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  /// 构建分组标题
  Widget _buildSectionHeader(String titleKey) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        MSXGlobalTransferStrings.tr(context, titleKey),
        style: context.font16().copyWith(
              fontWeight: MSXFontWeightXT.bold,
              color: context.cvColors().textFirst,
            ),
      ),
    );
  }

  /// 构建通用下拉选择输入容器（浅灰圆角填充，右侧带下拉三角箭头）
  Widget _buildSelectFieldContainer({
    required String label,
    required bool isRequired,
    required String displayVal,
    required String hint,
    required VoidCallback? onTap,
    String? errorText,
  }) {
    return MSXFormInputContainer(
      label: label,
      isRequired: isRequired,
      errorText: errorText,
      child: InkWell(
        onTap: onTap,
        child: Row(
          children: [
            Expanded(
              child: Text(
                displayVal.isNotEmpty ? displayVal : hint,
                style: context.font14().copyWith(
                      color: displayVal.isNotEmpty
                          ? context.cvColors().textFirst
                          : context.cvColors().textDisable,
                    ),
              ),
            ),
            if (onTap != null)
              Icon(Icons.keyboard_arrow_down,
                  size: 20, color: context.cvColors().textSecond),
          ],
        ),
      ),
    );
  }

  /// 构建指定 section 的所有字段项（根据动态配置渲染文本输入、下拉选择或日期框）
  List<Widget> _buildSectionFields(String section) {
    final fields = _activeFields.where((f) {
      final explicit = f['section']?.toString();
      if (explicit != null && explicit.isNotEmpty) {
        return explicit == section;
      }
      final name = f['fieldName']?.toString() ?? '';
      return MSXKycDynamicFieldHelper.classifyPayeeSection(name) == section;
    }).toList();

    return fields.map((field) {
      final key = field['fieldName']!.toString();
      final isReq = MSXKycDynamicFieldHelper.isFieldRequired(field);
      final rawType = (field['fieldType'] ?? 'text').toString().toLowerCase();
      final label = MSXKycDynamicFieldHelper.resolveFieldLabel(
        context: context,
        field: field,
        payoutCurrency: _payoutCurrency,
        fieldsTranslation: _fieldsTranslation,
      );
      final hint = MSXKycDynamicFieldHelper.resolveFieldHint(
        context: context,
        field: field,
        payoutCurrency: _payoutCurrency,
        fieldsTranslation: _fieldsTranslation,
      );
      final errorText = _fieldErrors[key];
      final isReadOnlyAuto = MSXKycDynamicFieldHelper.hasFixedValue(field) ||
          MSXKycDynamicFieldHelper.isAutoCurrencyField(key);
      final controller =
          _controllers.putIfAbsent(key, () => TextEditingController());

      // 1. 手机区号下拉选择框
      if (rawType == 'area_code' || key == 'receiverMobileAreaCode') {
        final val = controller.text.trim();
        final displayVal = val.isNotEmpty ? '+$val' : '';
        return _buildSelectFieldContainer(
          label: label,
          isRequired: isReq,
          displayVal: displayVal,
          hint: hint,
          errorText: errorText,
          onTap: _showAreaCodePicker,
        );
      }

      // 2. 日期选择器
      if (rawType == 'date') {
        final val = controller.text.trim();
        return _buildSelectFieldContainer(
          label: label,
          isRequired: isReq,
          displayVal: val,
          hint: hint,
          errorText: errorText,
          onTap: isReadOnlyAuto ? null : () => _showDatePickerForField(key),
        );
      }

      // 3. 下拉选择框（账户类型、证件类型、国家、银行、省/州、级联银行城市等）
      if (rawType == 'select' ||
          MSXKycDynamicFieldHelper.isCountryField(key) ||
          MSXKycDynamicFieldHelper.isIdTypeField(key)) {
        final val = controller.text.trim();
        final selectValues = _resolveSelectValuesForField(field);
        final options = MSXKycDynamicFieldHelper.buildSelectOptions(
          context: context,
          fieldName: key,
          selectValues: selectValues,
          fieldsTranslation: _fieldsTranslation,
        );
        String displayVal = '';
        if (val.isNotEmpty) {
          final match = options.firstWhere(
            (opt) => opt.value.toLowerCase() == val.toLowerCase(),
            orElse: () => KycSelectOption<String>(
              value: val,
              label: MSXKycDynamicFieldHelper.isCountryField(key)
                  ? MSXKYCOptionsData.findCountryDisplayName(context, val)
                  : val,
            ),
          );
          displayVal = match.label;
        }
        return _buildSelectFieldContainer(
          label: label,
          isRequired: isReq,
          displayVal: displayVal,
          hint: hint,
          errorText: errorText,
          onTap: isReadOnlyAuto
              ? null
              : () => _showDynamicSelectPicker(field, label),
        );
      }

      // 4. 普通文本输入框（带长度限制、只读自动填充与实时错误清理）
      final maxLen = MSXKycDynamicFieldHelper.resolveInputMaxLength(
          field, _payoutCurrency);
      return MSXFormInputContainer(
        label: label,
        isRequired: isReq,
        errorText: errorText,
        child: TextFormField(
          controller: controller,
          readOnly: isReadOnlyAuto,
          inputFormatters: maxLen != null
              ? <TextInputFormatter>[
                  LengthLimitingTextInputFormatter(maxLen),
                ]
              : null,
          onChanged: isReadOnlyAuto
              ? null
              : (_) {
                  if (_fieldErrors.containsKey(key)) {
                    setState(() {
                      _fieldErrors.remove(key);
                    });
                  }
                },
          style: context.font14().copyWith(color: context.cvColors().textFirst),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: context
                .font13()
                .copyWith(color: context.cvColors().textDisable),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      );
    }).toList();
  }
}
