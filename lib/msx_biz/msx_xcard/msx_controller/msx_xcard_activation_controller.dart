import 'package:msx/msx_apis/msx_identity_verification/msx_identity_verification_repository.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_enum/msx_identity_verification_enum.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_model/msx_identity_verification_model.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

class MSXXCardActivationController extends GetxController {
  MSXXCardActivationController({
    MSXXCardRepository? repository,
    MSXIdentityVerificationRepository? identityRepository,
    Future<MSXRealAuthInfoVO?> Function()? authInfoFetcher,
  })  : _repository = repository ?? MSXXCardRepository(),
        _identityRepository =
            identityRepository ?? MSXIdentityVerificationRepository(),
        _authInfoFetcher = authInfoFetcher;

  final MSXXCardRepository _repository;
  final MSXIdentityVerificationRepository _identityRepository;
  final Future<MSXRealAuthInfoVO?> Function()? _authInfoFetcher;

  var isLoading = true.obs;

  var binOptions = <dynamic>[].obs;
  var cardExtInfo = <dynamic>[].obs;

  /// 对齐 Web 端 SwitchCards.jsx 默认展示的 4 张实体卡等级顺序（银卡 -> 金卡 -> 黑卡 -> 至尊卡）
  static const List<Map<String, dynamic>> defaultCards = [
    {
      'id': 1,
      'organization': 'Visa',
      'type': 'Physical',
      'card_level': 'level_silver',
    },
    {
      'id': 2,
      'organization': 'Visa',
      'type': 'Physical',
      'card_level': 'level_gold',
    },
    {
      'id': 3,
      'organization': 'Visa',
      'type': 'Physical',
      'card_level': 'level_black',
    },
    {
      'id': 4,
      'organization': 'Visa',
      'type': 'Physical',
      'card_level': 'level_supreme',
    },
  ];

  var selectedCardLevel = RxString('level_silver');
  var selectedBinTypeId = RxString(''); // Used to track the selected BIN

  /// 用户中心身份认证状态（notSubmit / inReview / approved / unapprovedAndRetry / unapprovedAndEnd）
  /// 默认先从本地缓存的用户信息初始化，随后由 getRealAuthInfo 接口刷新最新认证状态与失败原因
  final Rxn<MSXUserAuthStatus> identityAuthStatus = Rxn<MSXUserAuthStatus>();

  /// 用户中心身份认证审核被拒绝原因（若有）
  final RxString identityFailReason = ''.obs;

  @override
  void onInit() {
    super.onInit();
    _initAuthStatusFromCache();
    fetchCardType();
    fetchIdentityAuthStatus();
  }

  /// 从本地缓存的用户信息初始化身份认证状态，避免接口返回前状态缺失
  void _initAuthStatusFromCache() {
    try {
      final userInfo = MSXUserInfoManager().getUserInfo();
      if (userInfo == null) return;
      if (userInfo.authLevel == 2 ||
          userInfo.authLevel == 3 ||
          userInfo.realAuth == 2) {
        identityAuthStatus.value = MSXUserAuthStatus.approved;
      } else if (userInfo.realAuth == 1) {
        identityAuthStatus.value = MSXUserAuthStatus.unapprovedAndRetry;
      } else if (userInfo.realAuth == 0) {
        identityAuthStatus.value = MSXUserAuthStatus.notSubmit;
      }
    } catch (e) {
      debugPrint('Failed to read cached user auth info: $e');
    }
  }

  /// 查询用户中心实名认证详情，更新顶部 KYC 横幅展示所需的认证状态与拒绝原因
  Future<void> fetchIdentityAuthStatus() async {
    try {
      final realAuthInfo = _authInfoFetcher != null
          ? await _authInfoFetcher!()
          : await _identityRepository.getRealAuthInfo();
      final userAuthVo = realAuthInfo?.userAuthInfoVo;
      if (userAuthVo != null) {
        if (userAuthVo.advanceAuthStatus != null) {
          identityAuthStatus.value = userAuthVo.advanceAuthStatus;
        }
        identityFailReason.value = (userAuthVo.failReason ?? '').trim();
      }
    } catch (e) {
      debugPrint('Failed to fetch identity auth status: $e');
    }
  }

  Future<void> fetchCardType() async {
    try {
      isLoading.value = true;
      final res = await _repository.getCardType({});
      if (res is Map) {
        binOptions.value =
            res['card_base_info'] is List ? res['card_base_info'] : [];
        cardExtInfo.value =
            res['card_ext_info'] is List ? res['card_ext_info'] : [];

        // 对齐 Web 端 CardActivation.jsx 初始选中默认卡片等级为 level_silver
        if (selectedCardLevel.value.isEmpty) {
          selectedCardLevel.value = defaultCards.first['card_level'] as String;
        }

        // Match Web logic: filter physical cards and select first
        final physicalBins = getFilteredBinOptions();
        if (physicalBins.isNotEmpty) {
          selectedBinTypeId.value =
              physicalBins.first['cardTypeId']?.toString() ?? '';
        } else if (binOptions.isNotEmpty) {
          selectedBinTypeId.value =
              binOptions.first['cardTypeId']?.toString() ?? '';
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch card type: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // 获取对应的 extInfo
  Map<String, dynamic>? getCurrentCardExtInfo() {
    if (selectedCardLevel.value.isEmpty) return null;
    if (cardExtInfo.isEmpty) return null;

    final match = cardExtInfo.firstWhereOrNull(
        (ext) => ext['card_level'] == selectedCardLevel.value);

    return match as Map<String, dynamic>?;
  }

  // 根据当前卡片类型获取可用的 BIN 列表 (目前默认为实体卡)
  List<dynamic> getFilteredBinOptions() {
    return binOptions.where((bin) => bin['type'] == 'Physical').toList();
  }

  // 获取当前选中的 binInfo
  Map<String, dynamic>? getCurrentBinInfo() {
    if (selectedBinTypeId.value.isEmpty) {
      final filtered = getFilteredBinOptions();
      if (filtered.isNotEmpty) return filtered.first as Map<String, dynamic>;
      if (binOptions.isNotEmpty) {
        return binOptions.first as Map<String, dynamic>;
      }
      return null;
    }

    final match = binOptions.firstWhereOrNull(
        (bin) => bin['cardTypeId']?.toString() == selectedBinTypeId.value);

    return match as Map<String, dynamic>?;
  }
}
