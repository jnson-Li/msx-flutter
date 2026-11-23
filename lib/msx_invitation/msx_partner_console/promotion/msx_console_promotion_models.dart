import 'package:decimal/decimal.dart';

/// 一个邀请码。比例为接口下发的小数原始字符串，例如 "0.3" 表示 30%。
///
/// [myRate] / [friendRate] 为总比例；合约、现货拆分后的四个比例缺失时回退到总比例，
/// 与 Web 邀请码列表的「合约/现货」展示规则一致。
class MSXInviteCodeItem {
  const MSXInviteCodeItem({
    required this.id,
    required this.code,
    required this.myRate,
    required this.friendRate,
    required this.link,
    String? myFutureRate,
    String? mySpotRate,
    String? friendFutureRate,
    String? friendSpotRate,
    this.remark = '',
    this.isDefault = false,
  })  : myFutureRate = myFutureRate ?? myRate,
        mySpotRate = mySpotRate ?? myRate,
        friendFutureRate = friendFutureRate ?? friendRate,
        friendSpotRate = friendSpotRate ?? friendRate;

  final String id;
  final String code;
  final String myRate;
  final String friendRate;

  /// 我的合约 / 现货返佣比例
  final String myFutureRate;
  final String mySpotRate;

  /// 好友（受邀人）的合约 / 现货返佣比例
  final String friendFutureRate;
  final String friendSpotRate;
  final String link;
  final String remark;

  /// 默认邀请码不能设为默认或删除，与 Web 一致
  final bool isDefault;

  MSXInviteCodeItem copyWith({String? remark, bool? isDefault}) =>
      MSXInviteCodeItem(
        id: id,
        code: code,
        myRate: myRate,
        friendRate: friendRate,
        myFutureRate: myFutureRate,
        mySpotRate: mySpotRate,
        friendFutureRate: friendFutureRate,
        friendSpotRate: friendSpotRate,
        link: link,
        remark: remark ?? this.remark,
        isDefault: isDefault ?? this.isDefault,
      );
}

/// 我可分配的返佣比例上限（小数原始字符串，0.45 表示 45%），来自
/// GET /partner/common/commission-limit。合约和现货上限相互独立，
/// 创建邀请码时作为各自的总返佣率，我的份额按总率分配。
class MSXRebateAllowance {
  const MSXRebateAllowance({required this.contract, required this.spot});

  final String contract;
  final String spot;
}

/// 单个产品（合约或现货）的返佣分配，规则与 App 新建邀请方案（合伙人）一致：
/// 滑块固定为 0 ~ 100%，按 1% 一档，表示「我占总返佣率的份额」；好友份额为 100% − 我的份额。
/// 提交时总返佣率取可分配上限，本人实际返佣率 = 总返佣率 × 我的份额。
///
/// 所有比例都用 Decimal 计算，滑块只使用整数档位 [step]。
class MSXRebateShare {
  /// [maxRate] 为接口下发的总返佣率（可分配上限）小数字符串；缺失、非法或不在 (0, 1] 内时
  /// 按 0 处理，此时没有可分配的返佣，滑块不可用。[step] 超出范围时截断到 0 ~ [steps]。
  MSXRebateShare(String? maxRate, [int step = 0])
      : this._(_totalRateOf(maxRate), step);

  MSXRebateShare._(this.totalRate, int step)
      : step = step.clamp(0, totalRate > Decimal.zero ? shareSteps : 0);

  /// 份额滑块的总档位数：0 ~ 100%，按 1% 一档
  static const int shareSteps = 100;

  /// 接口小数位上限（最多 18 位小数），与 App 的 partnerSelfRate 一致
  static const int _rateMaxScale = 18;

  static final Decimal _hundred = Decimal.fromInt(100);

  /// 总返佣率（小数），例如 0.45 表示 45%
  final Decimal totalRate;

  /// 滑块当前档位，即我的份额百分数
  final int step;

  static Decimal _totalRateOf(String? raw) {
    final rate = Decimal.tryParse(raw?.trim() ?? '');
    if (rate == null || rate <= Decimal.zero || rate > Decimal.one) {
      return Decimal.zero;
    }
    return rate;
  }

  /// 滑块总档位数：有可分配返佣时固定 100 档，否则为 0
  int get steps => available ? shareSteps : 0;

  /// 是否有可分配的返佣
  bool get available => totalRate > Decimal.zero;

  /// 我的份额（0 ~ 1），例如档位 33 → 0.33
  Decimal get selfShare => (Decimal.fromInt(step) / _hundred).toDecimal();

  /// 好友的份额（0 ~ 1）：1 − 我的份额，没有可分配返佣时为 0
  Decimal get friendShare => available ? Decimal.one - selfShare : Decimal.zero;

  /// 展示用的我的份额，例如档位 18 → "0.18"（显示 18%）
  String get selfRate => selfShare.toString();

  /// 展示用的好友份额，例如档位 18 → "0.82"（显示 82%）
  String get friendRate => friendShare.toString();

  /// 提交用的总返佣率，例如 45% → "0.45"
  String get maxRate => totalRate.toString();

  /// 提交用的本人实际返佣率 = 总返佣率 × 我的份额，向下截断到 18 位小数，
  /// 例如总率 0.45、份额 18% → "0.081"
  String get selfCommissionRate =>
      (totalRate * selfShare).floor(scale: _rateMaxScale).toString();

  MSXRebateShare withStep(int value) => MSXRebateShare._(totalRate, value);
}

/// 邀请码返佣分配：合约和现货各有一个独立的 [MSXRebateShare]。
class MSXInviteCodeSplit {
  const MSXInviteCodeSplit({required this.contract, required this.spot});

  final MSXRebateShare contract;
  final MSXRebateShare spot;
}

/// 推广工具的输入规则。
class MSXPromotionRules {
  MSXPromotionRules._();

  static const maxRemarkLength = 30;

  static final RegExp _code = RegExp(r'^[A-Za-z0-9]{4,12}$');

  /// 邀请码：4–12 位英文字母或数字
  static bool isValidCode(String value) => _code.hasMatch(value.trim());
}
