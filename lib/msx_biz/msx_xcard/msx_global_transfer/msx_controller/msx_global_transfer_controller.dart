import 'dart:async';
import 'dart:convert';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// 全球速汇提交前业务校验异常，携带多语言字典 key 或明确字段校验错误提示
class MSXGlobalTransferValidationException implements Exception {
  final String errorKeyOrMessage;

  const MSXGlobalTransferValidationException(this.errorKeyOrMessage);

  @override
  String toString() => errorKeyOrMessage;
}

/// 全球速汇 (Global Transfer) 状态与业务控制器
///
/// 严格对齐 Web 端 `msx_xcard_frontend` 逻辑架构与高精度计算规范：
/// 1. 四步流程状态流转 (Step 1 交易录入 -> Step 2 付款人选择 -> Step 3 收款人选择 -> Step 4 汇款目的)
/// 2. 金额双向换算 (汇率截断至3位小数、百分比+固定费率计算、100%内扣净额回写、反推四舍五入)
/// 3. 支持币种选择、可用资金余额及 Decimal 精确限额校验
/// 4. 付款人/收款人列表过滤、状态判断及 CNY 收款币种中国身份证限制
/// 5. 动态表单字段竞态保护、正则校验、自动填充与防重提交
class MSXGlobalTransferController extends GetxController {
  final MSXGlobalTransferRepository _repository;

  /// 暴露当前控制器绑定的仓储实例，便于结果页与子流程共享同一数据通道与测试桩
  MSXGlobalTransferRepository get repository => _repository;

  MSXGlobalTransferController({MSXGlobalTransferRepository? repository})
      : _repository = repository ?? MSXGlobalTransferRepository();

  /// 当前所处流程步骤 (1: 交易金额, 2: 付款人, 3: 收款人, 4: 汇款目的)
  final currentStep = 1.obs;

  /// Step 1 底部 Tab 选中的索引 (0: 汇款记录, 1: 付款人列表, 2: 收款人列表)
  final activeTabIndex = 0.obs;

  /// 支持的币种列表
  final currencies = <dynamic>[].obs;

  /// 当前选中的币种
  final selectedCurrency = Rx<dynamic>(null);

  /// 搜索币种关键词
  final currencySearchKeyword = ''.obs;

  /// 账户资金余额 (截断到两位)
  final accountBalance = '0.00'.obs;

  /// 用户发送金额 (USD)
  final sendNumber = ''.obs;

  /// 用户接收金额 (目标法币)
  final receiveNumber = ''.obs;

  /// 手续费总计 (截断至两位小数)
  final feeAmount = '0.00'.obs;

  /// 实际扣减金额 (外扣: 发送额 + 手续费; 内扣: 等于资金余额)
  final totalDeductionAmount = '0.00'.obs;

  /// 是否为内扣模式 (用户点击 100% 全部时激活)
  final isInternalDeduct = false.obs;

  /// 内扣模式下的基数金额
  String _internalBaseAmount = '';

  /// 是否展开汇率与费用详情
  final showFeeDetail = true.obs;

  /// 当前选中币种对应的付款人列表（用于步骤 1 KYC 提醒、步骤 2 选择付款人及校验，对齐 Web 端 index.jsx）
  final payerList = <dynamic>[].obs;

  /// 首页底部 Tab 展示的全量付款人列表（不按币种过滤，对齐 Web 端 PayerList.jsx）
  final allPayerList = <dynamic>[].obs;

  /// 当前选中的付款人
  final selectedPayer = Rx<dynamic>(null);

  /// 当前选中币种对应的收款人列表（用于步骤 3 选择收款人及校验，对齐 Web 端 index.jsx）
  final payeeList = <dynamic>[].obs;

  /// 首页底部 Tab 展示的全量收款人列表（不按币种过滤，对齐 Web 端 PayeeListView.jsx）
  final allPayeeList = <dynamic>[].obs;

  /// 当前选中的收款人
  final selectedPayee = Rx<dynamic>(null);

  /// 请求递增序列号：防止快速切换币种或并发请求时旧响应结果覆盖新请求结果
  int _balanceRequestSeq = 0;
  int _payerRequestSeq = 0;
  int _allPayerRequestSeq = 0;
  int _payeeRequestSeq = 0;
  int _allPayeeRequestSeq = 0;
  int _fieldParamsRequestSeq = 0;
  int _historyRequestSeq = 0;

  /// 登录态与用户信息更新事件订阅：在页面挂载期间监听账号切换、被挤下线或重新登录，清理上一账号缓存并释放订阅
  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;
  StreamSubscription<MSXUserInfoUpdateEvent>? _userInfoUpdateSubscription;
  String _ownerUserId = '';
  String _ownerToken = '';

  /// 语言切换事件订阅：在应用语言变化时刷新按 `my-stonks-lang` 下发的币种与动态表单翻译字典
  StreamSubscription<MSXLanChangeNotify>? _lanChangeSubscription;

  /// 汇款目的动态字段配置 (fieldUserType === 'common')
  final commonFields = <dynamic>[].obs;

  /// 服务端下发的证件类型下拉枚举（senderIdType / receiverIdType，用于 CNY 身份证限制反查）
  final idTypeSelectValues = <dynamic>[].obs;

  /// 动态表单键值对
  final purposeFormValues = <String, String>{}.obs;

  /// 汇款目的表单各字段校验报错信息（与 Web 端 purposeFormErrors 规范一致，驱动输入框报红与下方红字）
  final purposeFormErrors = <String, String>{}.obs;

  /// 字段多语言字典
  final fieldsTranslation = <String, dynamic>{}.obs;

  /// 首页底部 Tab（汇款记录、付款人列表、收款人列表）每页条数，严格对齐 Web 端 `TransferHistory.jsx` / `PayerList.jsx` / `PayeeListView.jsx` 的 `pageSize: 5`
  static const int tabPageSize = 5;

  /// 转账历史记录列表
  final historyList = <dynamic>[].obs;

  /// 历史记录分页加载状态与页码信息（对齐 XCard 底部分页器状态契约）
  final isHistoryLoading = false.obs;
  final hasLoadedHistory = false.obs;
  final hasMoreHistory = true.obs;
  final historyCurrentPage = 1.obs;
  final historyTotalPages = 1.obs;
  final historyTotalCount = 0.obs;

  /// 底部 Tab 付款人列表分页加载状态与页码信息
  final isPayerTabLoading = false.obs;
  final hasLoadedAllPayers = false.obs;
  final payerCurrentPage = 1.obs;
  final payerTotalPages = 1.obs;
  final payerTotalCount = 0.obs;

  /// 底部 Tab 收款人列表分页加载状态与页码信息
  final isPayeeTabLoading = false.obs;
  final hasLoadedAllPayees = false.obs;
  final payeeCurrentPage = 1.obs;
  final payeeTotalPages = 1.obs;
  final payeeTotalCount = 0.obs;

  /// 各子模块加载与异常状态标识，供页面展示局部加载态、错误提示与重试入口
  final isLoading = false.obs;
  final isPayerListLoading = false.obs;
  final isFieldParamsLoading = false.obs;
  final currencyLoadError = false.obs;
  final balanceLoadError = false.obs;
  final fieldParamsLoadError = false.obs;
  final historyLoadError = false.obs;

  /// 提交中状态
  final isSubmitting = false.obs;

  /// 上次编辑的输入框 ('send' | 'receive')
  String _lastEdited = 'send';

  /// 资金余额是否不足
  bool get isOverBalance {
    final balanceDec = Decimal.tryParse(accountBalance.value) ?? Decimal.zero;
    final totalDec =
        Decimal.tryParse(totalDeductionAmount.value) ?? Decimal.zero;
    return totalDec > balanceDec;
  }

  /// 过滤后的币种列表
  List<dynamic> get filteredCurrencies {
    final kw = currencySearchKeyword.value.trim().toLowerCase();
    if (kw.isEmpty) return currencies;
    return currencies.where((c) {
      final code = (c['payoutCurrency'] ?? '').toString().toLowerCase();
      final zh = (c['currencyNameZh'] ?? '').toString().toLowerCase();
      final en = (c['currencyNameEn'] ?? '').toString().toLowerCase();
      return code.contains(kw) || zh.contains(kw) || en.contains(kw);
    }).toList();
  }

  static String _currentSessionUserId() {
    return MSXUserInfoCase().getUserInfoCase?.userId?.toString().trim() ?? '';
  }

  static String _currentSessionToken() {
    final userToken = MSXUserInfoCase().getUserInfoCase?.token?.trim() ?? '';
    if (userToken.isNotEmpty) return userToken;
    return MSXRequest().userInfo?.token?.trim() ?? '';
  }

  static bool _isUnauthorizedError(Object error) {
    if (MSXGlobalTransferRepository.isUnauthorizedUploadError(error)) {
      return true;
    }
    return error is MSXJCBizError &&
        error.type == MSXJCErrorType.unauthorized;
  }

  @override
  void onInit() {
    super.onInit();
    _ownerUserId = _currentSessionUserId();
    _ownerToken = _currentSessionToken();
    // 监听全局登录态变更与用户信息更新：退出登录或切换账号时立即清空资金账户余额与收付款人私有数据，重新登录时自动刷新
    _loginStatusSubscription = eventBus
        .on<MSXUserLoginStatusEvent>()
        .listen(_handleLoginStatusChanged);
    _userInfoUpdateSubscription = eventBus
        .on<MSXUserInfoUpdateEvent>()
        .listen(_handleUserInfoUpdated);
    _lanChangeSubscription =
        eventBus.on<MSXLanChangeNotify>().listen(_handleLanguageChanged);
    initData();
  }

  @override
  void onClose() {
    _loginStatusSubscription?.cancel();
    _loginStatusSubscription = null;
    _userInfoUpdateSubscription?.cancel();
    _userInfoUpdateSubscription = null;
    _lanChangeSubscription?.cancel();
    _lanChangeSubscription = null;
    _invalidateInFlightRequests();
    super.onClose();
  }

  /// 响应全局语言切换事件：清理旧语言的校验提示并携带最新 `my-stonks-lang` 重新拉取币种、转账记录及动态字段翻译
  void _handleLanguageChanged(MSXLanChangeNotify _) {
    purposeFormErrors.clear();
    fetchCurrencies();
    fetchHistory(refresh: true);
    if (selectedCurrency.value != null) {
      fetchFieldParams();
    }
  }

  /// 递增所有异步请求序列号，使控制器销毁或登出前发出的在途旧响应自动失效
  void _invalidateInFlightRequests() {
    _balanceRequestSeq++;
    _payerRequestSeq++;
    _allPayerRequestSeq++;
    _payeeRequestSeq++;
    _allPayeeRequestSeq++;
    _fieldParamsRequestSeq++;
    _historyRequestSeq++;
  }

  /// 响应登录与退出登录事件：隔离不同用户资金账户余额、收付款人列表及历史记录
  void _handleLoginStatusChanged(MSXUserLoginStatusEvent event) {
    _ownerUserId = _currentSessionUserId();
    _ownerToken = _currentSessionToken();
    resetUserState();
    if (event.isLogin) {
      initData();
    }
  }

  /// 响应用户信息更新事件：当检测到 userId 或 accessToken 发生切换且尚未通过登录事件重置时，立即隔离并刷新新账号数据
  void _handleUserInfoUpdated(MSXUserInfoUpdateEvent event) {
    final nextUserId = _currentSessionUserId();
    final nextToken = (event.accessToken != null && event.accessToken!.trim().isNotEmpty)
        ? event.accessToken!.trim()
        : _currentSessionToken();
    final bool userChanged =
        nextUserId.isNotEmpty && nextUserId != _ownerUserId;
    final bool tokenChanged =
        nextToken.isNotEmpty && nextToken != _ownerToken;
    if (userChanged || tokenChanged) {
      _ownerUserId = nextUserId;
      _ownerToken = nextToken;
      resetUserState();
      initData();
    }
  }

  /// 清空当前用户私有余额、收付款人、历史记录与表单录入快照，并使在途请求失效
  void resetUserState() {
    _invalidateInFlightRequests();
    currentStep.value = 1;
    activeTabIndex.value = 0;
    accountBalance.value = '0.00';
    balanceLoadError.value = false;
    sendNumber.value = '';
    receiveNumber.value = '';
    feeAmount.value = '0.00';
    totalDeductionAmount.value = '0.00';
    isInternalDeduct.value = false;
    _internalBaseAmount = '';
    payerList.clear();
    allPayerList.clear();
    isPayerTabLoading.value = false;
    hasLoadedAllPayers.value = false;
    payerCurrentPage.value = 1;
    payerTotalPages.value = 1;
    payerTotalCount.value = 0;
    selectedPayer.value = null;
    payeeList.clear();
    allPayeeList.clear();
    isPayeeTabLoading.value = false;
    hasLoadedAllPayees.value = false;
    payeeCurrentPage.value = 1;
    payeeTotalPages.value = 1;
    payeeTotalCount.value = 0;
    selectedPayee.value = null;
    historyList.clear();
    isHistoryLoading.value = false;
    hasLoadedHistory.value = false;
    hasMoreHistory.value = true;
    historyLoadError.value = false;
    historyCurrentPage.value = 1;
    historyTotalPages.value = 1;
    historyTotalCount.value = 0;
    purposeFormValues.clear();
    purposeFormErrors.clear();
    isLoading.value = false;
    isPayerListLoading.value = false;
    isSubmitting.value = false;
  }

  /// 初始化主页面数据：不阻塞页面首屏渲染，并发拉取币种、账户余额、转账历史及底部 Tab 全量付款人/收款人；
  /// 拿到初始选中币种后立即异步预加载按 payoutCurrency 过滤的付款人、收款人及动态表单配置
  Future<void> initData() async {
    isLoading.value = false;
    isPayerListLoading.value = true;
    final int payerSeqBefore = _payerRequestSeq;
    final int payeeSeqBefore = _payeeRequestSeq;
    final int fieldSeqBefore = _fieldParamsRequestSeq;
    try {
      // 第一阶段：异步并发拉取次要数据，仅等待币种列表以确定默认 payoutCurrency
      unawaited(fetchAccountBalance());
      unawaited(fetchHistory(refresh: true));
      unawaited(fetchPayers(refresh: true, filterByCurrency: false));
      unawaited(fetchPayees(refresh: true, filterByCurrency: false));
      await fetchCurrencies();

      // 第二阶段：确定当前选中币种后，异步并发预加载步骤 2/3/4 所需数据，不阻塞主界面交互
      if (selectedCurrency.value != null) {
        if (_payerRequestSeq == payerSeqBefore) {
          unawaited(fetchPayers(refresh: true, filterByCurrency: true));
        }
        if (_payeeRequestSeq == payeeSeqBefore) {
          unawaited(fetchPayees(refresh: true, filterByCurrency: true));
        }
        if (_fieldParamsRequestSeq == fieldSeqBefore) {
          unawaited(fetchFieldParams());
        }
      } else if (_payerRequestSeq == payerSeqBefore) {
        isPayerListLoading.value = false;
      }
    } catch (e) {
      if (_payerRequestSeq == payerSeqBefore) {
        isPayerListLoading.value = false;
      }
      debugPrint(
        '[MSXGlobalTransferController] initData error: ${e.runtimeType}',
      );
    }
  }

  /// 从通用接口返回体中解包列表数据（兼容直接返回 List 或包装在 data/list/records/currencies 字段中）
  List<dynamic> _extractRecordsList(dynamic res) {
    if (res is List) return res;
    if (res is Map) {
      final direct =
          res['records'] ?? res['list'] ?? res['currencies'] ?? res['data'];
      if (direct is List) return direct;
      if (direct is Map) {
        final nested =
            direct['records'] ?? direct['list'] ?? direct['currencies'];
        if (nested is List) return List<dynamic>.from(nested);
      }
    }
    return <dynamic>[];
  }

  /// 从分页接口返回体中提取总条数（优先读取 Web 端对齐的 `total`，兼容 `count`、`pages` 与外层 `data` 包装）
  int _extractTotalCount(dynamic res, int currentListLength) {
    if (res is Map) {
      final dynamic inner = res['data'] is Map ? res['data'] : res;
      if (inner is Map) {
        final rawTotal = inner['total'] ?? inner['count'];
        if (rawTotal != null) {
          final parsed = int.tryParse(rawTotal.toString());
          if (parsed != null && parsed >= 0) {
            return parsed;
          }
        }
        final rawPages = inner['pages'];
        if (rawPages != null) {
          final parsedPages = int.tryParse(rawPages.toString());
          if (parsedPages != null && parsedPages > 0) {
            return parsedPages * tabPageSize;
          }
        }
      }
    }
    return currentListLength;
  }

  /// 根据总条数与首页底部 Tab 每页大小计算总页数（对齐 XCard 分页器计算规则，至少为 1 页）
  int _computeTotalPages(int totalCount) {
    final int computed = (totalCount / tabPageSize).ceil();
    return computed > 0 ? computed : 1;
  }

  /// 同步更新付款人或收款人列表的当前选中项：剔除已拒绝项，保留原有效选中项或回退至首个有效项
  void _syncPartySelection(Rx<dynamic> selectedRx, List<dynamic> list) {
    if (list.isEmpty) {
      selectedRx.value = null;
      return;
    }
    dynamic firstValid;
    for (final p in list) {
      if (p is Map && p['status'] != 'rejected') {
        firstValid = p;
        break;
      }
    }
    if (selectedRx.value == null) {
      selectedRx.value = firstValid;
      return;
    }
    dynamic updated;
    for (final p in list) {
      if (p is Map && p['id'] == selectedRx.value?['id']) {
        updated = p;
        break;
      }
    }
    if (updated != null) {
      selectedRx.value = updated['status'] != 'rejected' ? updated : null;
    } else {
      selectedRx.value = firstValid;
    }
  }

  bool _isRetiredPayoutCurrency(dynamic currency) =>
      currency is Map &&
      currency['payoutCurrency']?.toString().trim().toUpperCase() == 'INR';

  /// 1. 获取支持的币种列表并设定初始币种（失败时标记 currencyLoadError 支持重试）
  Future<void> fetchCurrencies() async {
    currencyLoadError.value = false;
    try {
      final res = await _repository.getAvailableCurrencies();
      final list = _extractRecordsList(res)
          .where((item) => !_isRetiredPayoutCurrency(item))
          .toList();
      currencies.value = list;
      if (_isRetiredPayoutCurrency(selectedCurrency.value)) {
        selectedCurrency.value = null;
      }
      if (list.isNotEmpty) {
        if (selectedCurrency.value == null) {
          selectedCurrency.value = list.first;
        } else {
          final currentCcy =
              selectedCurrency.value?['payoutCurrency']?.toString();
          for (final item in list) {
            if (item is Map &&
                item['payoutCurrency']?.toString() == currentCcy) {
              selectedCurrency.value = item;
              break;
            }
          }
        }
        _recalculateAmountsForCurrentMode();
      }
    } catch (e) {
      currencyLoadError.value = true;
      debugPrint(
        '[MSXGlobalTransferController] fetchCurrencies error: ${e.runtimeType}',
      );
    }
  }

  /// 从 `/ex/spot/balance/fundAccount/balances` 响应中提取 USDT 资金账户可用余额 `walletBalance`
  /// 兼容 [MSXRequest] 已解包的 `data` Map 以及带外层 `code: 200, data: {...}` 的原始响应结构；
  /// 结构非法或数值无法解析时返回 null，避免把接口异常伪装为 0.00。
  String? _extractFundAccountWalletBalance(dynamic res) {
    if (res is! Map) return null;
    if (res.containsKey('code')) {
      final code = res['code'];
      if (code != 0 && code != 200 && code != '0' && code != '200') {
        return null;
      }
    }
    final dynamic body = res['data'] is Map ? res['data'] : res;
    if (body is! Map) return null;

    final rawAssets = body['assets'];
    if (rawAssets is! List) return null;

    for (final item in rawAssets) {
      if (item is! Map) continue;
      final currency = item['currency']?.toString().trim().toLowerCase() ?? '';
      if (currency == 'usdt') {
        final rawWalletBal = item['walletBalance']?.toString().trim() ?? '';
        final parsed = Decimal.tryParse(rawWalletBal);
        if (parsed == null || parsed < Decimal.zero) {
          return null;
        }
        final normalized = (rawWalletBal.contains('e') ||
                rawWalletBal.contains('E'))
            ? parsed.toString()
            : rawWalletBal;
        return truncateDecimals(normalized, 2);
      }
    }

    // 响应结构合法但暂无 USDT 资产行（如新账户）时，校验 totalUsdtAmount 合法后按 0.00 可用处理
    final totalUsdtStr = body['totalUsdtAmount']?.toString().trim() ?? '';
    final totalUsdt = Decimal.tryParse(totalUsdtStr);
    if (totalUsdt == null || totalUsdt < Decimal.zero) {
      return null;
    }
    return '0.00';
  }

  /// 2. 获取用户资金账户可用余额（GET /ex/spot/balance/fundAccount/balances -> walletBalance）并截断两位小数
  Future<void> fetchAccountBalance() async {
    final int reqSeq = ++_balanceRequestSeq;
    balanceLoadError.value = false;
    try {
      final res = await _repository.getFundAccountBalances();
      if (reqSeq != _balanceRequestSeq) return;
      final extracted = _extractFundAccountWalletBalance(res);
      if (extracted == null) {
        accountBalance.value = '0.00';
        balanceLoadError.value = true;
        return;
      }
      accountBalance.value = extracted;
      if (isInternalDeduct.value) {
        _recalculateAmountsForCurrentMode();
      }
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
        return;
      }
      if (reqSeq == _balanceRequestSeq) {
        accountBalance.value = '0.00';
        balanceLoadError.value = true;
      }
      debugPrint(
        '[MSXGlobalTransferController] fetchAccountBalance error: ${e.runtimeType}',
      );
    }
  }

  /// 3. 获取付款人 (Sender) 列表
  /// 对齐 Web 端双列表逻辑与分页参数契约：
  /// - [filterByCurrency] 默认为 true（用于转账步骤 1/2）：携带当前选中币种 `payoutCurrency` 与 `pageSize: 100` 过滤（对齐 Web `index.jsx`），结果写入 [payerList] 并同步 [selectedPayer]；
  /// - [filterByCurrency] 为 false（用于首页底部 Tab 资料库）：不传 `payoutCurrency`，携带 `pageNum` 与 `pageSize: 5`（对齐 Web `PayerList.jsx`），结果写入 [allPayerList] 并同步分页器状态。
  Future<void> fetchPayers({
    bool refresh = false,
    bool filterByCurrency = true,
    int? page,
    bool showLoading = true,
  }) async {
    final int targetPage = page ?? (refresh ? 1 : payerCurrentPage.value);
    final int reqSeq =
        filterByCurrency ? ++_payerRequestSeq : ++_allPayerRequestSeq;
    if (filterByCurrency) {
      isPayerListLoading.value = true;
    } else if (showLoading) {
      isPayerTabLoading.value = true;
    }

    try {
      final Map<String, dynamic> params = {
        'pageNum': filterByCurrency ? 1 : targetPage,
        'pageSize': filterByCurrency ? 100 : tabPageSize,
      };
      if (filterByCurrency) {
        final payoutCcy = selectedCurrency.value?['payoutCurrency']?.toString();
        if (payoutCcy == null || payoutCcy.isEmpty) {
          return;
        }
        params['payoutCurrency'] = payoutCcy;
      }

      final res = await _repository.getClientSenders(params);
      if (res == null) return;
      if (filterByCurrency && reqSeq != _payerRequestSeq) return;
      if (!filterByCurrency && reqSeq != _allPayerRequestSeq) return;

      final list = _extractRecordsList(res);
      if (!filterByCurrency) {
        final int totalCount = _extractTotalCount(res, list.length);
        allPayerList.value = list;
        hasLoadedAllPayers.value = true;
        payerCurrentPage.value = targetPage;
        payerTotalCount.value = totalCount;
        payerTotalPages.value = _computeTotalPages(totalCount);
        return;
      }

      payerList.value = list;
      _syncPartySelection(selectedPayer, list);
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
        return;
      }
      debugPrint(
        '[MSXGlobalTransferController] fetchPayers error: ${e.runtimeType}',
      );
    } finally {
      if (filterByCurrency && reqSeq == _payerRequestSeq) {
        isPayerListLoading.value = false;
      } else if (!filterByCurrency && reqSeq == _allPayerRequestSeq) {
        isPayerTabLoading.value = false;
      }
    }
  }

  /// 底部 Tab 付款人列表分页器切页（对齐 XCard 分页器交互契约）
  Future<void> loadPayerPage(int page) async {
    if (isPayerTabLoading.value) return;
    if (page < 1 || page > payerTotalPages.value) return;
    if (page == payerCurrentPage.value) return;
    await fetchPayers(filterByCurrency: false, page: page);
  }

  /// 4. 获取收款人 (Receiver) 列表
  /// 对齐 Web 端双列表逻辑与分页参数契约：
  /// - [filterByCurrency] 默认为 true（用于转账步骤 3）：携带当前选中币种 `payoutCurrency` 与 `pageSize: 100` 过滤（对齐 Web `index.jsx`），结果写入 [payeeList] 并同步 [selectedPayee]；
  /// - [filterByCurrency] 为 false（用于首页底部 Tab 资料库）：不传 `payoutCurrency`，携带 `pageNum` 与 `pageSize: 5`（对齐 Web `PayeeListView.jsx`），结果写入 [allPayeeList] 并同步分页器状态。
  Future<void> fetchPayees({
    bool refresh = false,
    bool filterByCurrency = true,
    int? page,
    bool showLoading = true,
  }) async {
    final int targetPage = page ?? (refresh ? 1 : payeeCurrentPage.value);
    final int reqSeq =
        filterByCurrency ? ++_payeeRequestSeq : ++_allPayeeRequestSeq;
    if (!filterByCurrency && showLoading) {
      isPayeeTabLoading.value = true;
    }

    try {
      final Map<String, dynamic> params = {
        'pageNum': filterByCurrency ? 1 : targetPage,
        'pageSize': filterByCurrency ? 100 : tabPageSize,
      };
      if (filterByCurrency) {
        final payoutCcy = selectedCurrency.value?['payoutCurrency']?.toString();
        if (payoutCcy == null || payoutCcy.isEmpty) {
          return;
        }
        params['payoutCurrency'] = payoutCcy;
      }

      final res = await _repository.getClientReceivers(params);
      if (res == null) return;
      if (filterByCurrency && reqSeq != _payeeRequestSeq) return;
      if (!filterByCurrency && reqSeq != _allPayeeRequestSeq) return;

      final list = _extractRecordsList(res);
      if (!filterByCurrency) {
        final int totalCount = _extractTotalCount(res, list.length);
        allPayeeList.value = list;
        hasLoadedAllPayees.value = true;
        payeeCurrentPage.value = targetPage;
        payeeTotalCount.value = totalCount;
        payeeTotalPages.value = _computeTotalPages(totalCount);
        return;
      }

      payeeList.value = list;
      _syncPartySelection(selectedPayee, list);
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
        return;
      }
      debugPrint(
        '[MSXGlobalTransferController] fetchPayees error: ${e.runtimeType}',
      );
    } finally {
      if (!filterByCurrency && reqSeq == _allPayeeRequestSeq) {
        isPayeeTabLoading.value = false;
      }
    }
  }

  /// 底部 Tab 收款人列表分页器切页（对齐 XCard 分页器交互契约）
  Future<void> loadPayeePage(int page) async {
    if (isPayeeTabLoading.value) return;
    if (page < 1 || page > payeeTotalPages.value) return;
    if (page == payeeCurrentPage.value) return;
    await fetchPayees(filterByCurrency: false, page: page);
  }

  /// 判断字段是否为自动填充的转账金额字段（对齐 Web 端 isAutoTransferAmountField）
  static bool _isAutoTransferAmountField(String fieldName) {
    final lower = fieldName.trim().toLowerCase();
    return lower == 'transferamount' || lower == 'transfer_amount';
  }

  /// 将接收金额按 Web 端规范向下取整后格式化为两位小数（例如 724.5 -> 724.00）
  static String _formatAutoTransferAmount(String rawReceive) {
    final trimmed = rawReceive.trim();
    if (trimmed.isEmpty || trimmed == '.') return '';
    final dec = Decimal.tryParse(trimmed);
    if (dec == null || dec < Decimal.zero) return '';
    return dec.floor().toStringAsFixed(2);
  }

  /// 5. 获取动态表单字段与字段翻译（带请求序列号保护，防止快速切币种时旧响应覆盖新币种字段）
  Future<void> fetchFieldParams() async {
    final payoutCcy =
        selectedCurrency.value?['payoutCurrency']?.toString() ?? '';
    final int reqSeq = ++_fieldParamsRequestSeq;
    isFieldParamsLoading.value = true;
    fieldParamsLoadError.value = false;

    try {
      final Map<String, dynamic> params = {
        'payoutCurrency': payoutCcy,
        'transferType': '3',
        'payoutMethod': '1',
      };
      final res = await _repository.getAvailableFieldParams(params);
      if (reqSeq != _fieldParamsRequestSeq) return;

      List<dynamic>? rawFieldParams;
      if (res is Map) {
        if (res['fieldParams'] is List) {
          rawFieldParams = List<dynamic>.from(res['fieldParams'] as List);
        } else if (res['data'] is Map &&
            (res['data'] as Map)['fieldParams'] is List) {
          rawFieldParams =
              List<dynamic>.from((res['data'] as Map)['fieldParams'] as List);
        }
      }

      if (rawFieldParams != null) {
        // 提取证件类型枚举（senderIdType / receiverIdType），用于步骤二 CNY 身份证校验反查
        List<dynamic> extractedIdTypes = <dynamic>[];
        for (final item in rawFieldParams) {
          if (item is Map) {
            final fName = item['fieldName']?.toString();
            if ((fName == 'senderIdType' || fName == 'receiverIdType') &&
                item['selectValues'] is List) {
              extractedIdTypes =
                  List<dynamic>.from(item['selectValues'] as List);
              break;
            }
          }
        }
        idTypeSelectValues.value = extractedIdTypes;

        // 汇款目的表单仅过滤 fieldUserType === 'common' 并按 sorting 升序排列
        final common = rawFieldParams
            .where((f) => f is Map && f['fieldUserType'] == 'common')
            .map((f) {
          final mapCopy = Map<String, dynamic>.from(f as Map);
          // 对齐 Web 端：purposeOfRemittance 下拉项将 valueId == 9（其他）移至末尾
          if (mapCopy['fieldName'] == 'purposeOfRemittance' &&
              mapCopy['selectValues'] is List) {
            final vals = List<dynamic>.from(mapCopy['selectValues'] as List);
            final nonOther = vals
                .where(
                    (item) => item is Map && item['valueId']?.toString() != '9')
                .toList();
            final other = vals
                .where(
                    (item) => item is Map && item['valueId']?.toString() == '9')
                .toList();
            mapCopy['selectValues'] = [...nonOther, ...other];
          }
          return mapCopy;
        }).toList();

        common.sort((a, b) {
          final sa = int.tryParse(a['sorting']?.toString() ?? '') ?? 999999;
          final sb = int.tryParse(b['sorting']?.toString() ?? '') ?? 999999;
          return sa.compareTo(sb);
        });
        commonFields.value = common;

        // 初始化当前币种表单值，自动同步 transferAmount 字段
        final autoAmt = _formatAutoTransferAmount(receiveNumber.value);
        for (final field in common) {
          final name = field['fieldName']?.toString() ?? '';
          if (name.isEmpty) continue;
          if (_isAutoTransferAmountField(name)) {
            purposeFormValues[name] = autoAmt;
          } else if (!purposeFormValues.containsKey(name)) {
            purposeFormValues[name] = '';
          }
        }
      }

      final transRes = await _repository.getFieldsTranslation();
      if (reqSeq != _fieldParamsRequestSeq) return;
      if (transRes is Map) {
        final transData = transRes['data'] is Map
            ? Map<String, dynamic>.from(transRes['data'] as Map)
            : Map<String, dynamic>.from(transRes);
        fieldsTranslation.value = transData;
      }
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
        return;
      }
      if (reqSeq == _fieldParamsRequestSeq) {
        fieldParamsLoadError.value = true;
      }
      debugPrint(
        '[MSXGlobalTransferController] fetchFieldParams error: ${e.runtimeType}',
      );
    } finally {
      if (reqSeq == _fieldParamsRequestSeq) {
        isFieldParamsLoading.value = false;
      }
    }
  }

  /// 6. 获取转账历史记录列表（对齐 Web 端 `TransferHistory.jsx` 的 `pageNum` / `pageSize: 5` 与 `total` 总数契约，失败时记录 historyLoadError 支持重试）
  Future<void> fetchHistory({
    bool refresh = false,
    int? page,
    bool showLoading = true,
  }) async {
    final int targetPage = page ?? (refresh ? 1 : historyCurrentPage.value);
    if (!refresh && page == null && !hasMoreHistory.value) return;

    final int reqSeq = ++_historyRequestSeq;
    if (showLoading) {
      isHistoryLoading.value = true;
    }
    historyLoadError.value = false;
    try {
      final res = await _repository.getTransactionList({
        'pageNum': targetPage,
        'pageSize': tabPageSize,
      });
      if (reqSeq != _historyRequestSeq) return;

      final list = _extractRecordsList(res);
      final int totalCount = _extractTotalCount(res, list.length);
      final int totalPages = _computeTotalPages(totalCount);

      historyList.value = list;
      hasLoadedHistory.value = true;
      historyCurrentPage.value = targetPage;
      historyTotalCount.value = totalCount;
      historyTotalPages.value = totalPages;
      hasMoreHistory.value =
          targetPage < totalPages || list.length >= tabPageSize;
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
        return;
      }
      if (reqSeq == _historyRequestSeq) {
        historyLoadError.value = true;
      }
      debugPrint(
        '[MSXGlobalTransferController] fetchHistory error: ${e.runtimeType}',
      );
    } finally {
      if (reqSeq == _historyRequestSeq) {
        isHistoryLoading.value = false;
      }
    }
  }

  /// 底部 Tab 切换时按需刷新对应列表：首次尚未加载时展示局部 Loading，已加载过则保留当前页静默刷新（不触发重复 Loading 闪烁）
  void refreshActiveTabOnSwitch(int tabIndex) {
    activeTabIndex.value = tabIndex;
    if (tabIndex == 0) {
      if (hasLoadedHistory.value) {
        fetchHistory(page: historyCurrentPage.value, showLoading: false);
      } else if (!isHistoryLoading.value) {
        fetchHistory(refresh: true);
      }
    } else if (tabIndex == 1) {
      if (hasLoadedAllPayers.value) {
        fetchPayers(
          filterByCurrency: false,
          page: payerCurrentPage.value,
          showLoading: false,
        );
      } else if (!isPayerTabLoading.value) {
        fetchPayers(refresh: true, filterByCurrency: false);
      }
    } else if (tabIndex == 2) {
      if (hasLoadedAllPayees.value) {
        fetchPayees(
          filterByCurrency: false,
          page: payeeCurrentPage.value,
          showLoading: false,
        );
      } else if (!isPayeeTabLoading.value) {
        fetchPayees(refresh: true, filterByCurrency: false);
      }
    }
  }

  /// 底部 Tab 转账记录列表分页器切页（对齐 XCard 分页器交互契约）
  Future<void> loadHistoryPage(int page) async {
    if (isHistoryLoading.value) return;
    if (page < 1 || page > historyTotalPages.value) return;
    if (page == historyCurrentPage.value) return;
    await fetchHistory(page: page);
  }

  /// 根据当前输入驱动模式（send / receive / 100%内扣）在汇率或费率变化后联动重算金额
  void _recalculateAmountsForCurrentMode() {
    if (_lastEdited == 'receive') {
      _recalculateFromReceive(receiveNumber.value);
      return;
    }
    if (isInternalDeduct.value) {
      final balDec = Decimal.tryParse(accountBalance.value) ?? Decimal.zero;
      if (balDec > Decimal.zero) {
        _internalBaseAmount = accountBalance.value;
        _calculateFee(_internalBaseAmount);
        final feeDec = Decimal.tryParse(feeAmount.value) ?? Decimal.zero;
        final netSendDec = balDec - feeDec;
        final netSendStr = netSendDec > Decimal.zero
            ? truncateDecimals(netSendDec.toString(), 2)
            : '0.00';
        sendNumber.value = netSendStr;
        totalDeductionAmount.value = accountBalance.value;
        _updateReceiveNumber(netSendStr);
        return;
      }
    }
    _recalculateFromSend();
  }

  /// 切换选中币种：清理旧币种动态表单状态，按最后编辑方向重算金额并刷新当前币种列表
  void selectCurrency(dynamic currency) {
    if (_isRetiredPayoutCurrency(currency)) return;
    selectedCurrency.value = currency;
    commonFields.clear();
    idTypeSelectValues.clear();
    purposeFormValues.clear();
    purposeFormErrors.clear();
    fieldParamsLoadError.value = false;

    _recalculateAmountsForCurrentMode();

    // 联动按当前选中币种 (payoutCurrency) 刷新付款人、收款人及动态字段配置（对齐 Web 端 useEffect）
    fetchPayers(refresh: true, filterByCurrency: true);
    fetchPayees(refresh: true, filterByCurrency: true);
    fetchFieldParams();
  }

  /// 用户手动输入发送金额
  void onSendAmountChanged(String val) {
    _lastEdited = 'send';
    isInternalDeduct.value = false;
    _internalBaseAmount = '';
    sendNumber.value = val;
    _recalculateFromSend();
  }

  /// 用户手动输入接收金额 (反推发送金额)
  void onReceiveAmountChanged(String val) {
    _lastEdited = 'receive';
    isInternalDeduct.value = false;
    _internalBaseAmount = '';
    receiveNumber.value = val;
    _recalculateFromReceive(val);
  }

  /// 根据目标法币接收金额反推发送 USD 金额及外扣手续费；当汇率缺失或无效时清空发送金额防止旧值残留
  void _recalculateFromReceive(String val) {
    if (val.isEmpty || val == '.') {
      sendNumber.value = '';
      feeAmount.value = '0.00';
      totalDeductionAmount.value = '0.00';
      _syncTransferAmountToForm('');
      return;
    }

    try {
      final rateStr =
          selectedCurrency.value?['exchangeRate']?.toString() ?? '0';
      final rateTrunc3 = truncateDecimals(rateStr, 3);
      final rateDec = Decimal.tryParse(rateTrunc3);
      final recDec = Decimal.tryParse(val);

      if (rateDec == null || rateDec <= Decimal.zero || recDec == null) {
        sendNumber.value = '';
        feeAmount.value = '0.00';
        totalDeductionAmount.value = '0.00';
        _syncTransferAmountToForm('');
        return;
      }

      if (recDec <= Decimal.zero) {
        sendNumber.value = '0.00';
        feeAmount.value = '0.00';
        totalDeductionAmount.value = '0.00';
        _syncTransferAmountToForm('0');
        return;
      }

      // 反推公式: sendRaw = receive / rateTrunc3，对齐 Web 端 ROUND_HALF_UP 四舍五入保留两位小数
      final sendRaw = (recDec / rateDec).toDecimal(scaleOnInfinitePrecision: 8);
      final roundedStr = _roundHalfUpTo2(sendRaw);
      sendNumber.value = roundedStr;
      _calculateFee(roundedStr);
      _syncTransferAmountToForm(val);
    } catch (e) {
      sendNumber.value = '';
      feeAmount.value = '0.00';
      totalDeductionAmount.value = '0.00';
      _syncTransferAmountToForm('');
      debugPrint(
        '[MSXGlobalTransferController] _recalculateFromReceive error: ${e.runtimeType}',
      );
    }
  }

  /// 将非负 Decimal 按标准 HALF_UP 四舍五入保留两位小数字符串（对齐 Web BigNumber.ROUND_HALF_UP）
  static String _roundHalfUpTo2(Decimal value) {
    final scaled = value * Decimal.fromInt(100);
    final floored = scaled.floor();
    final remainder = scaled - floored;
    final half = Decimal.parse('0.5');
    final roundedCents = remainder >= half ? floored + Decimal.one : floored;
    final result = (roundedCents / Decimal.fromInt(100))
        .toDecimal(scaleOnInfinitePrecision: 2);
    return result.toStringAsFixed(2);
  }

  /// 百分比快捷选择按钮 (25%, 50%, 75%, 100%)
  void onPercentSelected(double percent) {
    _lastEdited = 'send';
    final balDec = Decimal.tryParse(accountBalance.value) ?? Decimal.zero;
    if (balDec <= Decimal.zero) return;

    if ((percent - 1.0).abs() < 0.001) {
      // 100% 全部：触发内扣模式 (总扣款恰好等于余额，手续费从余额内扣除)
      isInternalDeduct.value = true;
      _internalBaseAmount = accountBalance.value;

      // 依据余额全额计算手续费
      _calculateFee(_internalBaseAmount);

      final feeDec = Decimal.tryParse(feeAmount.value) ?? Decimal.zero;
      final netSendDec = balDec - feeDec;
      final netSendStr = netSendDec > Decimal.zero
          ? truncateDecimals(netSendDec.toString(), 2)
          : '0.00';

      // 严格对齐 Web 端体验：输入框展示净发送额，总扣减额为原账户余额
      sendNumber.value = netSendStr;
      totalDeductionAmount.value = accountBalance.value;

      // 根据净额计算到账法币
      _updateReceiveNumber(netSendStr);
    } else {
      // 25%, 50%, 75%：外扣模式
      isInternalDeduct.value = false;
      _internalBaseAmount = '';
      final percentDec = Decimal.parse(percent.toString());
      final calcSend = balDec * percentDec;
      final sendStr = truncateDecimals(calcSend.toString(), 2);
      sendNumber.value = sendStr;
      _recalculateFromSend();
    }
  }

  /// 发送金额变动后，重新计算手续费与接收金额
  void _recalculateFromSend() {
    final amtStr = sendNumber.value;
    _calculateFee(isInternalDeduct.value ? _internalBaseAmount : amtStr);
    _updateReceiveNumber(amtStr);
  }

  /// 计算手续费：(基数金额 × 费率%) + 固定手续费
  void _calculateFee(String baseAmountStr) {
    if (baseAmountStr.isEmpty) {
      feeAmount.value = '0.00';
      totalDeductionAmount.value = '0.00';
      return;
    }

    try {
      final baseDec = Decimal.tryParse(baseAmountStr) ?? Decimal.zero;
      final feeRateStr = selectedCurrency.value?['feeRate']?.toString() ?? '0';
      final feeFixStr = (selectedCurrency.value?['fixedFee'] ??
                  selectedCurrency.value?['feeFix'])
              ?.toString() ??
          '0';
      final feeRateDec = Decimal.tryParse(feeRateStr) ?? Decimal.zero;
      final feeFixDec = Decimal.tryParse(feeFixStr) ?? Decimal.zero;

      if (baseDec > Decimal.zero) {
        // feeRate 为百分比 (例如 0.5 代表 0.5%)
        final percentDec = (feeRateDec / Decimal.fromInt(100))
            .toDecimal(scaleOnInfinitePrecision: 6);
        final percentFeeBN = baseDec * percentDec;
        final percentFeeTrunc2 = truncateDecimals(percentFeeBN.toString(), 2);

        final totalFee =
            (Decimal.tryParse(percentFeeTrunc2) ?? Decimal.zero) + feeFixDec;
        final totalFeeTrunc2 = truncateDecimals(totalFee.toString(), 2);
        feeAmount.value = totalFeeTrunc2;

        if (isInternalDeduct.value) {
          totalDeductionAmount.value = accountBalance.value;
        } else {
          final sendDec = Decimal.tryParse(sendNumber.value) ?? Decimal.zero;
          final totalDeduct =
              sendDec + (Decimal.tryParse(totalFeeTrunc2) ?? Decimal.zero);
          totalDeductionAmount.value = totalDeduct.toStringAsFixed(2);
        }
      } else {
        feeAmount.value = '0.00';
        totalDeductionAmount.value = '0.00';
      }
    } catch (e) {
      feeAmount.value = '0.00';
      totalDeductionAmount.value = '0.00';
      debugPrint(
        '[MSXGlobalTransferController] _calculateFee error: ${e.runtimeType}',
      );
    }
  }

  /// 依据发送金额计算接收目标法币数量 (汇率统一截断3位，结果截断2位)
  void _updateReceiveNumber(String amtStr) {
    if (_lastEdited == 'receive') return;
    if (amtStr.isEmpty || amtStr == '.') {
      receiveNumber.value = '';
      _syncTransferAmountToForm('');
      return;
    }

    try {
      final amtDec = Decimal.tryParse(amtStr);
      final rateStr =
          selectedCurrency.value?['exchangeRate']?.toString() ?? '0';
      final rateTrunc3 = truncateDecimals(rateStr, 3);
      final rateDec = Decimal.tryParse(rateTrunc3);

      if (amtDec != null &&
          amtDec > Decimal.zero &&
          rateDec != null &&
          rateDec > Decimal.zero) {
        final recRaw = amtDec * rateDec;
        final recTrunc2 = truncateDecimals(recRaw.toString(), 2);
        receiveNumber.value = recTrunc2;
        _syncTransferAmountToForm(recTrunc2);
      } else {
        receiveNumber.value = '';
        _syncTransferAmountToForm('');
      }
    } catch (e) {
      receiveNumber.value = '';
      _syncTransferAmountToForm('');
      debugPrint(
        '[MSXGlobalTransferController] _updateReceiveNumber error: ${e.runtimeType}',
      );
    }
  }

  /// 同步接收金额至动态表单的 transferAmount 字段（按 Web 端规范向下取整保留两位 .00）
  void _syncTransferAmountToForm(String val) {
    final autoAmt = _formatAutoTransferAmount(val);
    for (final f in commonFields) {
      final name = f['fieldName']?.toString() ?? '';
      if (_isAutoTransferAmountField(name)) {
        purposeFormValues[name] = autoAmt;
      }
    }
  }

  /// 选择付款人
  void selectPayer(dynamic payer) {
    if (payer != null && payer['status'] == 'rejected') return;
    selectedPayer.value = payer;
  }

  /// 选择收款人
  void selectPayee(dynamic payee) {
    if (payee != null && payee['status'] == 'rejected') return;
    selectedPayee.value = payee;
  }

  /// 动态表单字段值改变（对齐 Web 端逻辑：用户选择或输入内容时即时清除对应字段的报错红字与边框）
  void onPurposeFieldChanged(String key, String value) {
    purposeFormValues[key] = value;
    if (purposeFormErrors[key]?.isNotEmpty == true) {
      purposeFormErrors[key] = '';
    }
  }

  /// 步骤1校验：使用 Decimal 精确校验币种汇率、发送金额、账户可用余额及最小/最大限额
  String? validateStepOne() {
    final currency = selectedCurrency.value;
    final payoutCcy = currency?['payoutCurrency']?.toString() ?? '';
    final rateTrunc3 =
        truncateDecimals(currency?['exchangeRate']?.toString() ?? '', 3);
    final rateDec = Decimal.tryParse(rateTrunc3);
    if (currency == null ||
        payoutCcy.isEmpty ||
        rateDec == null ||
        rateDec <= Decimal.zero) {
      return 'please_select_exchange_currency';
    }

    final sendDec = Decimal.tryParse(sendNumber.value);
    if (sendDec == null || sendDec <= Decimal.zero) {
      return 'please_enter_valid_send_amount';
    }
    if (isOverBalance) {
      return 'insufficient_xcard_balance';
    }

    // 校验接收数量在收款币种最小/最大限额范围内（全程使用 Decimal 杜绝浮点误差）
    final recDec = Decimal.tryParse(receiveNumber.value) ?? Decimal.zero;
    final minQuota = Decimal.tryParse(currency['minQuota']?.toString() ?? '');
    final maxQuota = Decimal.tryParse(currency['maxQuota']?.toString() ?? '');

    if (minQuota != null && minQuota > Decimal.zero && recDec < minQuota) {
      return 'minimum_limit_not_met';
    }
    if (maxQuota != null && maxQuota > Decimal.zero && recDec > maxQuota) {
      return 'maximum_limit_exceeded';
    }

    return null;
  }

  /// 将步骤校验返回的错误 key 或文案解析为用户可见的多语言完整提示文案
  ///
  /// 对齐 Web `index.jsx` (898-908)：当命中 `minimum_limit_not_met` 或 `maximum_limit_exceeded` 时，
  /// 使用 Decimal 规范化当前选中币种的 `minQuota` / `maxQuota` 数值并拼接目标币种单位，
  /// 生成如 `最小限额不能低于：500 CAD`、`最大限额不能超过：50000 CAD` 的完整提示，避免仅显示不带金额的前缀。
  String resolveValidationErrorMessage(
    BuildContext? context,
    String errorKeyOrMessage,
  ) {
    final baseText =
        MSXGlobalTransferStrings.tr(context, errorKeyOrMessage).trimRight();
    if (errorKeyOrMessage != 'minimum_limit_not_met' &&
        errorKeyOrMessage != 'maximum_limit_exceeded') {
      return baseText;
    }

    final currency = selectedCurrency.value;
    if (currency is! Map) {
      return baseText;
    }

    final quotaField =
        errorKeyOrMessage == 'minimum_limit_not_met' ? 'minQuota' : 'maxQuota';
    final rawQuota = currency[quotaField]?.toString().trim() ?? '';
    final quotaDec = Decimal.tryParse(rawQuota);
    final quotaText = (quotaDec != null && quotaDec > Decimal.zero)
        ? quotaDec.toString()
        : rawQuota;
    if (quotaText.isEmpty) {
      return baseText;
    }

    final unit = currency['payoutCurrency']?.toString().trim() ?? '';
    final suffix = unit.isNotEmpty ? '$quotaText $unit' : quotaText;
    return '$baseText：$suffix';
  }

  /// 解析付款人记录中的证件类型，判断在 CNY 收款币种场景下是否命中中国身份证限制（对齐 Web index.jsx 941-977）
  bool _isPayerUsingChineseIdCard(dynamic selected) {
    if (selected is! Map) return false;
    Map<dynamic, dynamic> extData = const {};
    final rawExt = selected['extData'];
    if (rawExt is Map) {
      extData = rawExt;
    } else if (rawExt is String && rawExt.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawExt);
        if (decoded is Map) extData = decoded;
      } catch (e) {
        debugPrint(
          '[MSXGlobalTransferController] parse payer extData fallback: ${e.runtimeType}',
        );
      }
    }

    final rawSenderIdType = extData['senderIdType'] ??
        selected['senderIdType'] ??
        extData['idType'] ??
        selected['idType'];
    final target = (rawSenderIdType ?? '').toString().trim();
    if (target.isEmpty) return false;

    if (idTypeSelectValues.isNotEmpty) {
      for (final opt in idTypeSelectValues) {
        if (opt is! Map) continue;
        final vid = opt['valueId']?.toString();
        final vv = opt['value']?.toString();
        final matched = (vid != null && vid == target) ||
            (vv != null && vv.toLowerCase() == target.toLowerCase());
        if (matched) {
          return (vv ?? '').trim().toLowerCase() == 'identification card';
        }
      }
    }

    final lowerTarget = target.toLowerCase();
    return lowerTarget == 'identification card' ||
        lowerTarget == 'id_card' ||
        target == '身份证';
  }

  /// 步骤2校验：必须选择未被拒绝的付款人，且收款币种为 CNY 时限制使用中国身份证
  String? validateStepTwo() {
    if (payerList.isEmpty) {
      return 'please_add_sender_first';
    }
    if (selectedPayer.value == null) {
      return 'please_select_sender';
    }
    if (selectedPayer.value?['status'] == 'rejected') {
      return 'kyc_rejected';
    }
    final payoutCcy =
        selectedCurrency.value?['payoutCurrency']?.toString().toUpperCase();
    if (payoutCcy == 'CNY' && _isPayerUsingChineseIdCard(selectedPayer.value)) {
      return 'fee_rate_cny_id_card_restriction';
    }
    return null;
  }

  /// 步骤3校验：必须选择已审核通过或待审核的收款人
  String? validateStepThree() {
    if (payeeList.isEmpty) {
      return 'please_add_payee_first';
    }
    if (selectedPayee.value == null) {
      return 'please_select_payee';
    }
    if (selectedPayee.value?['status'] == 'rejected') {
      return 'payee_kyc_rejected';
    }
    return null;
  }

  /// 解析动态表单字段的多语言展示标题（与 MSXPurposeStepWidget 共享同一解析规则，保证展示与必填报错文案一致）
  String _resolvePurposeFieldLabel(
    BuildContext? context,
    String name,
    dynamic field,
  ) {
    return MSXPurposeFieldL10n.resolveFieldTitle(
      context: context,
      name: name,
      field: field,
      fieldsTranslation: fieldsTranslation,
    );
  }

  /// 步骤4校验：汇款目的动态字段必填校验与服务端 regex 正则格式校验
  /// 严格对齐 Web 端 `validateCommonField` 架构：
  /// 1. 若动态字段仍在加载或拉取失败，阻断提交并提示重试，避免使用兜底字段误提交；
  /// 2. 校验必填项（required / mandatory 及核心目的/关系/附言字段）；
  /// 3. 对非空输入执行服务端下发的 `regex` 正则校验（含 transferAmount `.00` 专属提示）。
  String? validateStepFour([BuildContext? context]) {
    if (isFieldParamsLoading.value || fieldParamsLoadError.value) {
      return MSXGlobalTransferStrings.tr(context, 'load_failed_retry');
    }

    final List<dynamic> fields = commonFields.isNotEmpty
        ? commonFields.toList()
        : [
            {
              'fieldName': 'purposeOfRemittance',
              'fieldTitle': MSXGlobalTransferStrings.tr(context, 'purpose'),
              'mandatory': true,
            },
            {
              'fieldName': 'relationshipWithReceiver',
              'fieldTitle':
                  MSXGlobalTransferStrings.tr(context, 'relationship'),
              'mandatory': true,
            },
            {
              'fieldName': 'remark',
              'fieldTitle': MSXGlobalTransferStrings.tr(context, 'remark'),
              'mandatory': true,
            },
          ];

    final Map<String, String> newErrors = {};
    String? firstError;

    for (final field in fields) {
      final name = field['fieldName']?.toString() ?? '';
      if (name.isEmpty) continue;
      final lowerName = name.toLowerCase();
      final bool isMandatory = (field['required'] == true ||
          field['required'] == 1 ||
          field['required'] == '1' ||
          field['mandatory'] == true ||
          field['mandatory'] == 1 ||
          field['mandatory'] == '1' ||
          lowerName == 'purposeofremittance' ||
          lowerName == 'relationshipwithreceiver' ||
          lowerName == 'remark' ||
          lowerName == 'postscript');

      final label = _resolvePurposeFieldLabel(context, name, field);
      final trimmed = (purposeFormValues[name] ?? '').trim();

      if (isMandatory && trimmed.isEmpty) {
        final template = MSXGlobalTransferStrings.tr(context, 'field_required');
        final err = template.contains('{name}')
            ? template.replaceAll('{name}', label)
            : '$label $template';
        newErrors[name] = err;
        firstError ??= err;
        continue;
      }

      // 服务端下发 regex 时执行正则格式校验（对齐 Web index.jsx 829-844）
      final regexPattern = field['regex']?.toString() ?? '';
      if (trimmed.isNotEmpty && regexPattern.isNotEmpty) {
        try {
          final regExp = RegExp(regexPattern);
          if (!regExp.hasMatch(trimmed)) {
            String err;
            if (_isAutoTransferAmountField(name)) {
              err = MSXGlobalTransferStrings.tr(
                context,
                'transfer_amount_regex_error',
              );
            } else {
              final template = MSXGlobalTransferStrings.tr(
                context,
                'field_format_invalid',
              );
              err = template.contains('{name}')
                  ? template.replaceAll('{name}', label)
                  : label;
            }
            newErrors[name] = err;
            firstError ??= err;
          }
        } catch (e) {
          debugPrint(
            '[MSXGlobalTransferController] invalid field regex ($name): ${e.runtimeType}',
          );
        }
      }
    }

    purposeFormErrors.value = newErrors;
    return firstError;
  }

  /// 步骤前进导航（对齐 Web 端 useEffect：进入步骤 2 拉取当前币种付款人，进入步骤 3 拉取当前币种收款人）
  bool nextStep() {
    if (currentStep.value == 1) {
      final err = validateStepOne();
      if (err != null) return false;
      currentStep.value = 2;
      fetchPayers(refresh: true, filterByCurrency: true);
      return true;
    }
    if (currentStep.value == 2) {
      final err = validateStepTwo();
      if (err != null) return false;
      currentStep.value = 3;
      fetchPayees(refresh: true, filterByCurrency: true);
      return true;
    }
    if (currentStep.value == 3) {
      final err = validateStepThree();
      if (err != null) return false;
      currentStep.value = 4;
      return true;
    }
    return true;
  }

  /// 步骤后退导航（对齐 Web 端 useEffect 依赖 currentTransferStep 刷新当前币种列表）
  void prevStep() {
    if (currentStep.value > 1) {
      currentStep.value--;
      fetchPayers(refresh: true, filterByCurrency: true);
      if (currentStep.value >= 3) {
        fetchPayees(refresh: true, filterByCurrency: true);
      }
    }
  }

  /// 跳转至特定步骤（对齐 Web 端 useEffect 依赖 currentTransferStep 刷新当前币种列表）
  void goToStep(int step) {
    if (step >= 1 && step <= 4) {
      currentStep.value = step;
      fetchPayers(refresh: true, filterByCurrency: true);
      if (step >= 3) {
        fetchPayees(refresh: true, filterByCurrency: true);
      }
    }
  }

  /// 重置流程状态并回到全球速汇第一步页面（Step 1）
  /// 清理汇款目的校验错误，切回转账记录 Tab，并异步刷新账户余额与历史转账记录
  void resetToStepOne() {
    currentStep.value = 1;
    activeTabIndex.value = 0;
    purposeFormErrors.clear();
    fetchHistory(refresh: true);
    fetchAccountBalance();
  }

  /// 提取付款人或收款人唯一 ID（对齐 Web index.jsx 1861-1864：优先记录自身 id，回退 extData 或 senderId/receiverId）
  dynamic _extractPartyId(dynamic party, String fallbackIdKey) {
    if (party is! Map) return null;
    final ext = party['extData'] is Map ? (party['extData'] as Map) : const {};
    return party['id'] ??
        ext['id'] ??
        party[fallbackIdKey] ??
        ext[fallbackIdKey];
  }

  /// 发起汇款最终提交（内置防重提交锁与提交前四步全量复核）
  Future<dynamic> submitTransfer({
    required String twoFACode,
    String? tradePwd,
  }) async {
    if (isSubmitting.value) {
      return null;
    }

    final preCheckErr = validateStepOne() ??
        validateStepTwo() ??
        validateStepThree() ??
        validateStepFour();
    if (preCheckErr != null) {
      throw MSXGlobalTransferValidationException(preCheckErr);
    }

    isSubmitting.value = true;
    try {
      final currency = selectedCurrency.value;
      final Map<String, dynamic> params = {
        'twoFACode': twoFACode,
        'payoutCurrency': currency?['payoutCurrency'] ?? '',
        'transferType': 3,
        'payoutMethod': 1,
        'sendAmount': sendNumber.value,
        'transferAmount': receiveNumber.value,
        'senderId': _extractPartyId(selectedPayer.value, 'senderId'),
        'receiverId': _extractPartyId(selectedPayee.value, 'receiverId'),
        'fee': feeAmount.value,
        'exchangeRate': currency?['exchangeRate'],
        'lang': MSXGlobalTransferStrings.getCurrentLanguageCode(),
      };

      if (tradePwd != null && tradePwd.isNotEmpty) {
        params['tradePwd'] = tradePwd;
      }

      // 动态合入汇款目的等公共字段（仅提交当前币种 commonFields 中非空字段）
      for (final field in commonFields) {
        final name = field['fieldName']?.toString();
        if (name != null && purposeFormValues.containsKey(name)) {
          final val = purposeFormValues[name];
          if (val != null && val.isNotEmpty) {
            params[name] = val;
          }
        }
      }

      final res = await _repository.transfer(params);
      return res;
    } catch (e) {
      if (_isUnauthorizedError(e)) {
        _ownerUserId = '';
        _ownerToken = '';
        resetUserState();
      }
      rethrow;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// 高精度截断小数辅助方法
  static String truncateDecimals(String value, int decimals) {
    if (value.isEmpty) return '0';
    try {
      final dotIdx = value.indexOf('.');
      if (dotIdx == -1) return value;
      if (decimals <= 0) return value.substring(0, dotIdx);
      final endIdx = dotIdx + 1 + decimals;
      if (endIdx >= value.length) return value;
      return value.substring(0, endIdx);
    } catch (e) {
      debugPrint(
        '[MSXGlobalTransferController] truncateDecimals error: ${e.runtimeType}',
      );
      return '0';
    }
  }

  /// 统一格式化全球速汇交易汇率（契约定义：1 sendCurrency = exchangeRate payoutCurrency）
  ///
  /// 供汇款记录列表、汇款结果页摘要卡片与转账详情页三处共用，确保汇率方向与展示格式一致；
  /// 全程使用 Decimal 校验汇率有效性（必须 > 0），当汇率或任一币种缺失/非法时安全返回 '--'。
  static String formatExchangeRate({
    required dynamic rawRate,
    required String? sendCurrency,
    required String? payoutCurrency,
    int maxDecimals = 3,
  }) {
    final sendCcy = (sendCurrency ?? '').trim();
    final payoutCcy = (payoutCurrency ?? '').trim();
    final rateStr = rawRate?.toString().trim() ?? '';
    if (sendCcy.isEmpty ||
        sendCcy == '--' ||
        payoutCcy.isEmpty ||
        payoutCcy == '--' ||
        rateStr.isEmpty ||
        rateStr == '--' ||
        rateStr.toLowerCase() == 'null') {
      return '--';
    }
    final rateDec = Decimal.tryParse(rateStr);
    if (rateDec == null || rateDec <= Decimal.zero) {
      return '--';
    }
    final formattedRate =
        maxDecimals > 0 ? truncateDecimals(rateStr, maxDecimals) : rateStr;
    final truncatedDec = Decimal.tryParse(formattedRate);
    if (truncatedDec == null || truncatedDec <= Decimal.zero) {
      return '--';
    }
    return '1 $sendCcy = $formattedRate $payoutCcy';
  }

  /// 按长度比例对银行账号执行脱敏，仅保留末尾必要识别位，杜绝 ≤10 位短账号明文暴露或 11~12 位账号掩码过弱
  ///
  /// 规则：
  /// - 空值或占位符返回 `'--'`
  /// - 长度 1 位返回 `'****'`
  /// - 长度 2~4 位仅保留末 1 位（如 `'1234'` -> `'****4'`）
  /// - 长度 5~7 位仅保留末 2 位（如 `'123456'` -> `'****56'`）
  /// - 长度 ≥8 位统一仅保留末 4 位（如 `'6222029999'` -> `'****9999'`）
  static String maskBankAccount(String? rawAccount) {
    final cleaned =
        (rawAccount ?? '').replaceAll('-', '').replaceAll(' ', '').trim();
    if (cleaned.isEmpty || cleaned == '--') return '--';
    if (cleaned.length == 1) return '****';
    if (cleaned.length <= 4) {
      return '****${cleaned.substring(cleaned.length - 1)}';
    }
    if (cleaned.length <= 7) {
      return '****${cleaned.substring(cleaned.length - 2)}';
    }
    return '****${cleaned.substring(cleaned.length - 4)}';
  }

  /// 按长度比例对证件号码执行脱敏，确保各长度区间均隐藏超过半数字符
  ///
  /// 规则：
  /// - 空值或占位符返回 `'--'`
  /// - 长度 ≤2 位返回 `'****'`
  /// - 长度 3~4 位仅保留末 1 位（如 `'A123'` -> `'****3'`）
  /// - 长度 5~8 位仅保留首 1 位与末 1 位（如 `'P1234567'` -> `'P****7'`）
  /// - 长度 9~12 位仅保留首 2 位与末 2 位（如 `'E12345678'` -> `'E1****78'`）
  /// - 长度 >12 位仅保留首 3 位与末 3 位（如 `'110101199001011234'` -> `'110****234'`）
  static String maskIdNumber(String? rawId) {
    final cleaned = (rawId ?? '').replaceAll(' ', '').trim();
    if (cleaned.isEmpty || cleaned == '--') return '--';
    if (cleaned.length <= 2) return '****';
    if (cleaned.length <= 4) {
      return '****${cleaned.substring(cleaned.length - 1)}';
    }
    if (cleaned.length <= 8) {
      return '${cleaned[0]}****${cleaned.substring(cleaned.length - 1)}';
    }
    if (cleaned.length <= 12) {
      return '${cleaned.substring(0, 2)}****${cleaned.substring(cleaned.length - 2)}';
    }
    return '${cleaned.substring(0, 3)}****${cleaned.substring(cleaned.length - 3)}';
  }
}
