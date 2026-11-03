import 'dart:async';
import 'dart:io';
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
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';

/// 全球速汇 - 合规材料补充提交页面 (RFI)
///
/// 严格对齐设计稿 `/Users/may/Downloads/收款人 · 05 补充合规资料 · APP.png` 与 Web 端 `submit-compliance-documents.jsx`：
/// 1. 顶部居中标题「提交合规资料」，下方展示「转账失败，需补充合规资料信息文件」与照片清晰度提示；
/// 2. 按 Web 端逻辑支持按汇款人 (`sender`) / 收款人 (`receiver`) 分组及 `sorting` 升序排列动态渲染 `rfiInfos`；
/// 3. 支持文本输入 (`input`)、下拉选择 (`select` 模态半屏弹窗)、照片上传 (`file` 复用 `MSXDocumentUploadCard` 样式)，且每项底部展示灰字 `desc` 说明；
/// 4. 底部提供全圆角胶囊「提交」按钮（未填完必填项或上传中置灰禁用，填完激活为黑底白字），提交成功后刷新转账记录并返回。
class MSXGlobalTransferCompliancePage extends StatefulWidget {
  final Map<String, dynamic>? arguments;
  final MSXGlobalTransferRepository? repository;
  final ImagePicker? imagePicker;

  const MSXGlobalTransferCompliancePage({
    Key? key,
    this.arguments,
    this.repository,
    this.imagePicker,
  }) : super(key: key);

  @override
  State<MSXGlobalTransferCompliancePage> createState() =>
      _MSXGlobalTransferCompliancePageState();
}

class _MSXGlobalTransferCompliancePageState
    extends State<MSXGlobalTransferCompliancePage> {
  late final MSXGlobalTransferRepository _repository;
  late final ImagePicker _picker;

  bool isSubmitting = false;

  // 存储每个 rfiId 的上传状态、本地预览文件、上传成功后的远程路径与并发序号
  final Map<String, bool> _uploadingMap = {};
  final Map<String, File> _photos = {};
  final Map<String, String> _photoPaths = {};
  final Map<String, int> _uploadSeq = {};

  // 存储输入框与下拉选择的值: rfiId -> String
  final Map<String, String> _fieldValues = {};
  final Map<String, TextEditingController> _controllers = {};

  // 国际化动态字典翻译（对齐 Web 端 allFieldsTranslation）
  Map<String, dynamic> _allFieldsTranslation = {};

  // 当前合规订单号与补充项列表（账号切换或被顶下线时立即清空，防止将 A 账号订单补充材料提交到 B 账号会话下）
  List<dynamic> _rfiList = <dynamic>[];
  String _orderNo = '';

  // 页面创建时绑定的登录会话标识与事件订阅
  String _ownerUserId = '';
  String _ownerToken = '';
  bool _pendingExitOnSessionChange = false;
  bool _hasPoppedOnSessionChange = false;
  Animation<double>? _secondaryRouteAnimation;
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXUserInfoUpdateEvent>? _userInfoUpdateSubscription;

  List<dynamic> get rfiList => _rfiList;

  String get orderNo => _orderNo;

  /// 是否存在任意图片正在上传中
  bool get isAnyUploading => _uploadingMap.values.any((v) => v == true);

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

    final rawList = widget.arguments?['rfiInfos'];
    _rfiList = rawList is List ? List<dynamic>.from(rawList) : <dynamic>[];
    _orderNo = widget.arguments?['orderNo']?.toString() ??
        widget.arguments?['merchantOrderNo']?.toString() ??
        '';

    _loginStatusSubscription = eventBus
        .on<MSXUserLoginStatusEvent>()
        .listen(_handleLoginStatusChanged);
    _userInfoUpdateSubscription = eventBus
        .on<MSXUserInfoUpdateEvent>()
        .listen(_handleUserInfoUpdated);

    _repository = widget.repository ?? MSXGlobalTransferRepository();
    _picker = widget.imagePicker ?? ImagePicker();
    _loadTranslations();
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

  /// 校验当前全局会话是否仍属于打开该合规页面时的同一账号与同一有效登录会话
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

    if (currentUserId.isNotEmpty || currentToken.isNotEmpty) {
      return false;
    }
    return true;
  }

  void _handleLoginStatusChanged(MSXUserLoginStatusEvent event) {
    _handleAccountSessionChanged();
  }

  void _handleUserInfoUpdated(MSXUserInfoUpdateEvent event) {
    if (!_isSessionStillOwned(incomingToken: event.accessToken)) {
      _handleAccountSessionChanged(incomingToken: event.accessToken);
    }
  }

  /// 账号被挤下线 (`401`)、退出登录或切换新账号时，立即清空上一账号的订单号、RFI 补充材料与照片，并自动关闭当前合规页
  void _handleAccountSessionChanged({
    String? incomingToken,
    bool shouldPopPage = true,
  }) {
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
      _rfiList = <dynamic>[];
      _orderNo = '';
      isSubmitting = false;
      _uploadingMap.clear();
      _photos.clear();
      _photoPaths.clear();
      _fieldValues.clear();
      for (final ctrl in _controllers.values) {
        ctrl.text = '';
      }
    });

    if (shouldPopPage) {
      _tryPopAfterSessionChange();
    }
  }

  /// 安全关闭发生过账号切换的历史合规页面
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

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    _userInfoUpdateSubscription?.cancel();
    _userInfoUpdateSubscription = null;
    _secondaryRouteAnimation?.removeStatusListener(_onSecondaryRouteStatus);
    _secondaryRouteAnimation = null;
    for (var c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// 拉取动态字段多语言字典翻译（兼容直接解包 Map 或带 code/data 包装结构）
  Future<void> _loadTranslations() async {
    try {
      final res = await _repository.getFieldsTranslation();
      if (!mounted || res == null) return;
      if (res is Map) {
        if (res['code'] == 0 && res['data'] is Map) {
          setState(() {
            _allFieldsTranslation = Map<String, dynamic>.from(res['data']);
          });
        } else if (!res.containsKey('code')) {
          setState(() {
            _allFieldsTranslation = Map<String, dynamic>.from(res);
          });
        }
      }
    } catch (e) {
      // 翻译字典拉取失败时记录上下文并自动回退使用字段自带的 fieldTitle / fieldDescription
      debugPrint(
        '[MSXGlobalTransferCompliancePage] _loadTranslations error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
      }
    }
  }

  /// 唤起拍照/相册选择操作表并上传图片材料（对齐收款人/付款人 KYC 上传交互）
  Future<void> _pickAndUploadImage(String rfiId) async {
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }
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

    final seq = (_uploadSeq[rfiId] ?? 0) + 1;
    _uploadSeq[rfiId] = seq;
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70,
      );
      if (image == null || !mounted || _uploadSeq[rfiId] != seq) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }

      // 调用 App 网关统一文件上传接口 POST /ex/user/file/upload（type=XCARD），
      // 上传成功后保存返回的 S3 URL，失败或过期请求安全清理状态
      setState(() {
        _uploadingMap[rfiId] = true;
        _photos[rfiId] = File(image.path);
      });

      final bytes = await image.readAsBytes();
      final fileUrl = await _repository.uploadXCardFile(
        bytes: bytes,
        fileName: image.name,
        mimeType: image.mimeType,
      );
      if (!mounted || _uploadSeq[rfiId] != seq) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (fileUrl.isNotEmpty) {
        setState(() {
          _photoPaths[rfiId] = fileUrl;
        });
        XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'upload_success'));
      } else {
        setState(() {
          _photos.remove(rfiId);
          _photoPaths.remove(rfiId);
        });
        XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'upload_failed_retry'));
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferCompliancePage] _pickAndUploadImage error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (mounted && _uploadSeq[rfiId] == seq) {
        setState(() {
          _photos.remove(rfiId);
          _photoPaths.remove(rfiId);
        });
        if (!MSXGlobalTransferRepository.isUnauthorizedUploadError(e)) {
          XCMToast.message(
              MSXGlobalTransferStrings.resolveUploadErrorToast(context, e));
        }
      }
    } finally {
      if (mounted && _uploadSeq[rfiId] == seq) {
        setState(() {
          _uploadingMap[rfiId] = false;
        });
      }
    }
  }

  /// 移除已上传图片（同时递增槽位序号，防止历史在途上传回调回写）
  void _removePhoto(String rfiId) {
    setState(() {
      _uploadSeq[rfiId] = (_uploadSeq[rfiId] ?? 0) + 1;
      _uploadingMap[rfiId] = false;
      _photos.remove(rfiId);
      _photoPaths.remove(rfiId);
    });
  }

  /// 校验提交按钮是否处于禁用态（对齐 Web 端 handleSubmitDisabled：存在未填必填项或正在上传/提交时禁用）
  bool _isSubmitDisabled() {
    if (isAnyUploading || isSubmitting || rfiList.isEmpty || orderNo.isEmpty) {
      return true;
    }
    for (final item in rfiList) {
      if (item is! Map) continue;
      final info = item['rfiFieldInfo'] is Map ? item['rfiFieldInfo'] : {};
      final bool required = info['required'] == true ||
          info['required'] == 1 ||
          info['required'] == 'true';
      if (!required) continue;

      final type = (info['fieldType'] ?? '').toString().toLowerCase();
      final rfiId = item['rfiId']?.toString() ?? '';

      if (type == 'file') {
        if ((_photoPaths[rfiId] ?? '').trim().isEmpty) return true;
      } else {
        final val = _fieldValues[rfiId] ?? '';
        if (val.trim().isEmpty) return true;
      }
    }
    return false;
  }

  /// 提交合规材料（对齐 Web 端 handleSubmit：按 rfiId 组装非空 rfiValue 列表并调用 submitRfi）
  Future<void> _submit() async {
    if (!_isSessionStillOwned()) {
      _handleAccountSessionChanged(shouldPopPage: true);
      return;
    }
    if (_isSubmitDisabled()) return;

    FocusManager.instance.primaryFocus?.unfocus();
    final List<Map<String, dynamic>> rfiInfosPayload = [];
    for (final item in rfiList) {
      if (item is! Map) continue;
      final rfiId = item['rfiId'];
      final rfiIdStr = rfiId?.toString() ?? '';
      final info = item['rfiFieldInfo'] is Map ? item['rfiFieldInfo'] : {};
      final type = (info['fieldType'] ?? '').toString().toLowerCase();

      String rfiValue = '';
      if (type == 'file') {
        rfiValue = _photoPaths[rfiIdStr] ?? '';
      } else {
        rfiValue = _fieldValues[rfiIdStr] ?? '';
      }

      if (rfiValue.trim().isNotEmpty) {
        rfiInfosPayload.add({
          'rfiId': rfiId,
          'rfiValue': rfiValue.trim(),
        });
      }
    }

    final payload = {
      'orderNo': orderNo,
      'rfiInfos': rfiInfosPayload,
    };

    // 提交合规补充材料：兼容 MSXDioWrapper 对 {code: 0, data: null} 解包为 null 的成功态，并保留后端 MSXJCBizError 提示不被覆盖
    try {
      setState(() => isSubmitting = true);
      final res = await _repository.submitRfi(payload);
      if (!mounted) return;
      if (!_isSessionStillOwned()) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (MSXKycDynamicFieldHelper.isBizWriteResponseSuccess(res)) {
        XCMToast.message(
            MSXGlobalTransferStrings.tr(context, 'submit_success'));
        if (Get.isRegistered<MSXGlobalTransferController>()) {
          Get.find<MSXGlobalTransferController>().fetchHistory(refresh: true);
        }
        Navigator.of(context).maybePop();
      } else {
        final msg = (res is Map ? (res['msg'] ?? res['message']) : null) ??
            MSXGlobalTransferStrings.tr(context, 'submit_failed');
        XCMToast.message(msg.toString());
      }
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferCompliancePage] _submit error: ${e.runtimeType}',
      );
      if (_isUnauthorizedError(e)) {
        _handleAccountSessionChanged(shouldPopPage: true);
        return;
      }
      if (mounted) {
        final toastMsg = MSXKycDynamicFieldHelper.resolveSubmitErrorToast(
          context,
          e,
          fallbackKey: 'submit_failed',
        );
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

  /// 按 Web 端逻辑对分组内的 RFI 项按 `rfiFieldInfo.sorting` 升序排列
  List<dynamic> _sortRfiItems(List<dynamic> items) {
    final copy = List<dynamic>.from(items);
    copy.sort((a, b) {
      final infoA = (a is Map && a['rfiFieldInfo'] is Map)
          ? a['rfiFieldInfo'] as Map
          : const {};
      final infoB = (b is Map && b['rfiFieldInfo'] is Map)
          ? b['rfiFieldInfo'] as Map
          : const {};
      final sortA = num.tryParse(infoA['sorting']?.toString() ?? '') ?? 0;
      final sortB = num.tryParse(infoB['sorting']?.toString() ?? '') ?? 0;
      return sortA.compareTo(sortB);
    });
    return copy;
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
    final colors = context.cvColors();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 拆分汇款人 (sender)、收款人 (receiver) 及未标记 customerType 的其他项（对齐 Web 端 submit-compliance-documents.jsx）
    final senderItems = _sortRfiItems(rfiList
        .where((i) =>
            i is Map &&
            (i['customerType']?.toString().toLowerCase() ?? '') == 'sender')
        .toList());
    final receiverItems = _sortRfiItems(rfiList
        .where((i) =>
            i is Map &&
            (i['customerType']?.toString().toLowerCase() ?? '') == 'receiver')
        .toList());
    final otherItems = _sortRfiItems(rfiList.where((i) {
      if (i is! Map) return false;
      final ct = i['customerType']?.toString().toLowerCase() ?? '';
      return ct != 'sender' && ct != 'receiver';
    }).toList());

    final bool submitDisabled = _isSubmitDisabled();
    final Color submitBtnBg = submitDisabled
        ? (isDark ? colors.bgSecond : const Color(0xFFF2F4F6))
        : colors.textFirst;
    final Color submitBtnText = submitDisabled
        ? (isDark ? const Color(0xFF6B7280) : const Color(0xFFC0C4CC))
        : (isDark ? Colors.black : Colors.white);

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          MSXGlobalTransferStrings.tr(context, 'submit_compliance_documents'),
          style: context.font18().copyWith(
                fontWeight: MSXFontWeightXT.bold,
                color: colors.textFirst,
              ),
        ),
        backgroundColor: colors.bgFirst,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: colors.textFirst,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: rfiList.isEmpty
            ? Center(
                child: Text(
                  MSXGlobalTransferStrings.tr(context, 'no_records'),
                  style: context.font14().copyWith(color: colors.textSecond),
                ),
              )
            : Column(
                children: [
                  // 顶部可滚动表单与卡片区域：展示原因说明、清晰度要求、基础信息及分组动态字段
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 顶部主提示：「转账失败，需补充合规资料信息文件」
                          Text(
                            MSXGlobalTransferStrings.tr(
                              context,
                              'transfer_failed_need_compliance_documents',
                            ),
                            style: context.font15().copyWith(
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: colors.textFirst,
                                ),
                          ),
                          const SizedBox(height: 8),
                          // 顶部副提示：「请确保照片清晰、完整，四角可见，信息无遮挡」
                          Text(
                            MSXGlobalTransferStrings.tr(
                              context,
                              'please_ensure_photo_quality',
                            ),
                            style: context.font13().copyWith(
                                  color: const Color(0xFF9CA3AF),
                                ),
                          ),
                          const SizedBox(height: 20),
                          // 大标题：「基础信息」（严格对齐设计稿 `收款人 · 05 补充合规资料 · APP.png`）
                          Text(
                            MSXGlobalTransferStrings.tr(context, 'basic_info'),
                            style: context.font22().copyWith(
                                  fontWeight: MSXFontWeightXT.bold,
                                  color: colors.textFirst,
                                ),
                          ),
                          const SizedBox(height: 16),

                          // 1. 汇款人信息分组（当同时存在汇款人与收款人字段时展示子标题区分）
                          if (senderItems.isNotEmpty) ...[
                            if (receiverItems.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  MSXGlobalTransferStrings.tr(
                                      context, 'field_remitter_info'),
                                  style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.bold,
                                        color: colors.textFirst,
                                      ),
                                ),
                              ),
                            ...senderItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: _buildRfiFieldItem(context, item),
                              ),
                            ),
                          ],

                          // 2. 收款人信息分组
                          if (receiverItems.isNotEmpty) ...[
                            if (senderItems.isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 4, bottom: 12),
                                child: Text(
                                  MSXGlobalTransferStrings.tr(
                                      context, 'field_payee_info'),
                                  style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.bold,
                                        color: colors.textFirst,
                                      ),
                                ),
                              ),
                            ...receiverItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: _buildRfiFieldItem(context, item),
                              ),
                            ),
                          ],

                          // 3. 未指定 customerType 的通用合规字段
                          if (otherItems.isNotEmpty)
                            ...otherItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: _buildRfiFieldItem(context, item),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // 底部固定全圆角胶囊「提交」按钮（对齐设计稿底部胶囊样式）
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: colors.bgFirst,
                    ),
                    child: SafeArea(
                      top: false,
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          key: const Key('compliance_submit_btn'),
                          onPressed: submitDisabled ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: submitBtnBg,
                            disabledBackgroundColor: submitBtnBg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            elevation: 0,
                          ),
                          child: isSubmitting
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: submitBtnText,
                                  ),
                                )
                              : Text(
                                  MSXGlobalTransferStrings.tr(
                                      context, 'submit_btn'),
                                  style: context.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.bold,
                                        color: submitBtnText,
                                      ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  /// 渲染单个动态合规字段（对齐 Web 端 renderField 的 `file` / `select` / `input` 三种类型与设计稿视觉）
  Widget _buildRfiFieldItem(BuildContext context, dynamic item) {
    final info = (item is Map && item['rfiFieldInfo'] is Map)
        ? item['rfiFieldInfo']
        : {};
    final type = (info['fieldType'] ?? '').toString().toLowerCase();
    final rfiId = item['rfiId']?.toString() ?? '';
    final fieldName = (info['fieldName'] ?? '').toString();
    final fieldTitle = (info['fieldTitle'] ?? fieldName).toString();
    final rawTrans = _allFieldsTranslation[fieldName];
    final String title = rawTrans is Map
        ? (rawTrans['title'] ?? rawTrans['label'] ?? fieldTitle).toString()
        : (rawTrans ?? fieldTitle).toString();
    final bool required = info['required'] == true ||
        info['required'] == 1 ||
        info['required'] == 'true';

    final descKey = (info['fieldDescription'] ?? '').toString();
    final rawDescTrans =
        descKey.isNotEmpty ? _allFieldsTranslation[descKey] : null;
    final String desc = rawDescTrans != null
        ? (rawDescTrans is Map
                ? (rawDescTrans['desc'] ?? rawDescTrans['title'] ?? descKey)
                : rawDescTrans)
            .toString()
        : (rawTrans is Map && rawTrans['desc'] != null
            ? rawTrans['desc'].toString()
            : descKey);

    // 1. 文件上传类型 (file)：复用 MSXDocumentUploadCard 白底细边框卡片 + 底部灰字说明
    if (type == 'file') {
      final file = _photos[rfiId];
      final uploadedUrl = _photoPaths[rfiId];
      final uploading = _uploadingMap[rfiId] ?? false;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXDocumentUploadCard(
            title: title,
            isRequired: required,
            localFile: file,
            imageUrl: uploadedUrl,
            isUploading: uploading,
            onTap: () => _pickAndUploadImage(rfiId),
            onDelete: () => _removePhoto(rfiId),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              desc,
              style: context.font12().copyWith(
                    color: const Color(0xFF9CA3AF),
                  ),
            ),
          ],
        ],
      );
    }

    // 2. 下拉选择类型 (select)：浅灰无边框圆角容器 + 模态半屏选择器 + 底部灰字说明
    if (type == 'select') {
      final rawOptions =
          info['selectValues'] is List ? info['selectValues'] as List : [];
      final List<KycSelectOption<String>> options = [];
      for (int i = 0; i < rawOptions.length; i++) {
        final opt = rawOptions[i];
        if (opt is Map) {
          final val =
              (opt['value'] ?? opt['valueId'] ?? opt['key'] ?? '$i').toString();
          final label =
              (opt['label'] ?? opt['name'] ?? opt['value'] ?? val).toString();
          options.add(KycSelectOption<String>(value: val, label: label));
        } else if (opt != null) {
          options.add(KycSelectOption<String>(
              value: opt.toString(), label: opt.toString()));
        }
      }
      if (options.isEmpty &&
          rawTrans is Map &&
          rawTrans['fieldContent'] is Map) {
        final contentMap = rawTrans['fieldContent'] as Map;
        contentMap.forEach((k, v) {
          options.add(KycSelectOption<String>(
              value: k.toString(), label: v.toString()));
        });
      }

      final currentVal = _fieldValues[rfiId] ?? '';
      final matched = options.firstWhere(
        (o) => o.value == currentVal,
        orElse: () =>
            KycSelectOption<String>(value: currentVal, label: currentVal),
      );
      final displayVal = currentVal.isNotEmpty ? matched.label : '';

      return _buildFieldWithDescription(
        context: context,
        label: title,
        isRequired: required,
        description: desc,
        child: InkWell(
          key: Key('compliance_select_$rfiId'),
          onTap: () async {
            final selected = await MSXKYCOptionsData.showKycSelectModal<String>(
              context: context,
              title: title,
              options: options,
              selectedValue: currentVal,
            );
            if (selected != null && mounted) {
              setState(() {
                _fieldValues[rfiId] = selected;
              });
            }
          },
          child: Row(
            children: [
              Expanded(
                child: Text(
                  displayVal.isNotEmpty
                      ? displayVal
                      : MSXGlobalTransferStrings.tr(context, 'please_select'),
                  style: context.font14().copyWith(
                        color: displayVal.isNotEmpty
                            ? context.cvColors().textFirst
                            : const Color(0xFF9CA3AF),
                      ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down,
                size: 20,
                color: context.cvColors().textSecond,
              ),
            ],
          ),
        ),
      );
    }

    // 3. 默认文本输入类型 (input)：浅灰无边框圆角输入框 + 底部灰字说明
    final controller = _controllers.putIfAbsent(
      rfiId,
      () => TextEditingController(text: _fieldValues[rfiId] ?? ''),
    );
    final hintText =
        '${MSXGlobalTransferStrings.tr(context, 'please_enter')}$title';

    return _buildFieldWithDescription(
      context: context,
      label: title,
      isRequired: required,
      description: desc,
      child: TextField(
        key: Key('compliance_input_$rfiId'),
        controller: controller,
        textInputAction: TextInputAction.done,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onChanged: (val) {
          setState(() {
            _fieldValues[rfiId] = val;
          });
        },
        style: context.font14().copyWith(
              color: context.cvColors().textFirst,
            ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: context.font14().copyWith(
                color: const Color(0xFF9CA3AF),
              ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  /// 构建带上方标题、浅灰圆角输入容器及下方辅助说明文案的表单项组件（对齐设计稿 `收款人 · 05 补充合规资料 · APP.png`）
  Widget _buildFieldWithDescription({
    required BuildContext context,
    required String label,
    required bool isRequired,
    required String description,
    required Widget child,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillBg =
        isDark ? context.cvColors().bgSecond : const Color(0xFFF2F4F6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (isRequired)
              const Text(
                '* ',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            Expanded(
              child: Text(
                label,
                style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst,
                    ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: fillBg,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.centerLeft,
          child: child,
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            description,
            style: context.font12().copyWith(
                  color: const Color(0xFF9CA3AF),
                ),
          ),
        ],
      ],
    );
  }
}
