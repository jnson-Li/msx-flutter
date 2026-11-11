import 'dart:io';


import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_diamond_node_slisder_invitation.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';

//新建邀请方案
/// [template] 为最近一条邀请码，用其本人份额（合伙人为实际返佣率）作为滑块默认值；为空时从 0 开始。
/// [profileInfo] 提供现货/合约手续费返佣基数（缺失时显示 "--"）并区分合伙人/普通用户；
/// 合伙人的总返佣率由弹窗内请求可分配上限接口获取，模板缺少合伙人比例时回退当前默认邀请码。
Future showAddDialog(BuildContext context, MSXInviteCodeListItemModel? template,
    {MSXProfileInfo? profileInfo}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return MSXAddRecommendCodeDialog(
          initialFutureSelfRate: template?.templateFutureSelfRate,
          initialSpotSelfRate: template?.templateSpotSelfRate,
          spotCommissionRate: profileInfo?.spotCommissionRate,
          futureCommissionRate: profileInfo?.futureCommissionRate,
          isPartner: profileInfo?.isPartner == true,
          partnerFutureSelfRate:
              template?.partnerFutureSelfCommissionRate ?? profileInfo?.partnerFutureSelfCommissionRate,
          partnerSpotSelfRate: template?.partnerSpotSelfCommissionRate ?? profileInfo?.partnerSpotSelfCommissionRate,
        );
      });
}

class MSXAddRecommendCodeDialog extends StatefulWidget {
  /// 普通用户：本人合约份额默认值（0～1）
  final num? initialFutureSelfRate;

  /// 普通用户：本人现货份额默认值（0～1）
  final num? initialSpotSelfRate;

  /// 合伙人：本人合约实际返佣率默认值（0～合约总返佣率）
  final num? partnerFutureSelfRate;

  /// 合伙人：本人现货实际返佣率默认值（0～现货总返佣率）
  final num? partnerSpotSelfRate;

  /// 现货手续费返佣基数，来自 /ex/invite/profile/info 的 spotCommissionRate
  final double? spotCommissionRate;

  /// 合约手续费返佣基数，来自 /ex/invite/profile/info 的 futureCommissionRate
  final double? futureCommissionRate;

  /// 渠道/合伙人不支持普通双份额协议，按四字段（总返佣率 + 本人实际返佣率）提交；
  /// 总返佣率取可分配上限接口 commission-limit，加载完成前滑块与确认按钮不可用
  final bool isPartner;

  final MSXInvitationRepository? repository;

  const MSXAddRecommendCodeDialog({
    super.key,
    this.initialFutureSelfRate,
    this.initialSpotSelfRate,
    this.spotCommissionRate,
    this.futureCommissionRate,
    this.isPartner = false,
    this.partnerFutureSelfRate,
    this.partnerSpotSelfRate,
    this.repository,
  });

  @override
  State<StatefulWidget> createState() => MSX_AddRecommendCodeDialogState();
}

class MSX_AddRecommendCodeDialogState extends State<MSXAddRecommendCodeDialog> {
  late final MSXInvitationRepository _invitationRepository;

  // 本人份额使用 Decimal 保存，好友份额 = 1 - 本人份额，展示与提交都不经过 double 运算
  late Decimal _futureSelfShare;
  late Decimal _spotSelfShare;

  // 合伙人总返佣率（取可分配上限接口），缺失、非法或 ≤0 时不允许提交
  Decimal? _futureTotalRate;
  Decimal? _spotTotalRate;

  // 合伙人可分配上限是否已成功加载；加载成功后递增版本号，让滑块按反推份额重建位置
  bool _limitLoaded = false;
  int _limitVersion = 0;

  // 合伙人未拖动滑块时原样提交接口下发的本人实际返佣率，避免份额反推再相乘产生尾差；拖动后置空
  Decimal? _futureSelfRateOrigin;
  Decimal? _spotSelfRateOrigin;

  // 防止重复点击确认导致重复创建邀请码
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _invitationRepository = widget.repository ?? MSXInvitationRepository();
    if (widget.isPartner) {
      // 合伙人：先置 0，等可分配上限返回后再按「本人实际返佣率 / 总率」反推份额
      _futureSelfShare = Decimal.zero;
      _spotSelfShare = Decimal.zero;
      _loadCommissionLimit();
    } else {
      _futureSelfShare = MSXInvitationUtils.toCommissionShare(widget.initialFutureSelfRate) ?? Decimal.zero;
      _spotSelfShare = MSXInvitationUtils.toCommissionShare(widget.initialSpotSelfRate) ?? Decimal.zero;
    }
  }

  /// 加载合伙人可分配上限作为两产品总返佣率。
  /// 失败提示由请求层统一弹出；失败或上限非法时保持不可提交，避免使用未确认的总率创建邀请码。
  void _loadCommissionLimit() {
    _invitationRepository.getCommissionLimit().then((limit) {
      if (!mounted) return;
      setState(() {
        _futureTotalRate = limit?.futureMaxRate;
        _spotTotalRate = limit?.spotMaxRate;
        // 本人实际返佣率钳位到 0～总率，再反推滑块份额；未拖动时提交钳位后的原值
        _futureSelfRateOrigin = _clampSelfRate(widget.partnerFutureSelfRate, _futureTotalRate);
        _spotSelfRateOrigin = _clampSelfRate(widget.partnerSpotSelfRate, _spotTotalRate);
        _futureSelfShare = MSXInvitationUtils.partnerShare(_futureTotalRate, _futureSelfRateOrigin) ?? Decimal.zero;
        _spotSelfShare = MSXInvitationUtils.partnerShare(_spotTotalRate, _spotSelfRateOrigin) ?? Decimal.zero;
        _limitLoaded = _futureTotalRate != null && _spotTotalRate != null;
        _limitVersion++;
      });
    }).onError((error, stackTrace) {
      debugPrint("加载合伙人可分配返佣上限失败 errorType=${error.runtimeType}");
    });
  }

  /// 合伙人在可分配上限加载成功前不可拖动滑块，普通用户始终可拖动
  bool get _sliderEnabled => !widget.isPartner || _limitLoaded;

  /// 接口下发的合伙人本人实际返佣率钳位到 0～总率；总率不可用时返回 null
  Decimal? _clampSelfRate(num? rate, Decimal? total) {
    final self = MSXInvitationUtils.toCommissionShare(rate);
    if (self == null || total == null || total <= Decimal.zero) return null;
    return self > total ? total : self;
  }

  /// 合伙人必须成功取得两产品总返佣率（>0）才能按四字段提交；普通用户始终可提交
  bool get _canSubmit => !widget.isPartner || _limitLoaded;

  /// 滑块回调为 0～100 的整数百分比，精确转换为 0～1 的份额
  Decimal _shareFromSlider(int percent) => (Decimal.fromInt(percent) / Decimal.fromInt(100)).toDecimal();

  /// 带圆点的说明文案：圆点固定在首行左侧，文案换行后与首行文字左对齐
  Widget _buildTipItem(String text) {
    final style = context.cvColors().textSecond.s14W400;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("· ", style: style),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n().update_recommend_setting,
                          style: context.cvColors().textFirst.s18W700,
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Icon(
                            Icons.close,
                            size: 24,
                            color: context.cvColors().textFirst,
                          ),
                        ),
                      ],
                    )),
                const SizedBox(height: 5),
                // 标题下方的返佣说明：返佣基数与实际返佣计算方式，每条文案超长时自动换行
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTipItem(context
                          .l10n()
                          .update_recommend_setting_base_rate_tips
                          .format([
                        MSXInvitationUtils.formatCommissionRate(
                            widget.spotCommissionRate),
                        MSXInvitationUtils.formatCommissionRate(
                            widget.futureCommissionRate),
                      ])),
                      const SizedBox(height: 4),
                      _buildTipItem(context
                          .l10n()
                          .update_recommend_setting_actual_rebate_tips),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // 返佣份额设置区域：合约在上、现货在下，合伙人与普通用户一致；
                // 拖动后合伙人不再沿用接口原始本人返佣率，改按「总率 × 份额」提交
                _buildShareSection(
                  title: context.l10n().invitation_setting_future_ratio,
                  selfShare: _futureSelfShare,
                  onChanged: (share) {
                    _futureSelfShare = share;
                    _futureSelfRateOrigin = null;
                  },
                ),
                const SizedBox(height: 28),
                _buildShareSection(
                  title: context.l10n().invitation_setting_spot_ratio,
                  selfShare: _spotSelfShare,
                  onChanged: (share) {
                    _spotSelfShare = share;
                    _spotSelfRateOrigin = null;
                  },
                ),
                const SizedBox(height: 40),
                Padding(
                    padding: EdgeInsets.fromLTRB(20, 0, 20, Platform.isAndroid ? 24 : 40),
                    child: Row(
                      children: [
                        Expanded(
                            child: InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24), color: context.cvColors().bgSecond),
                            child: Text(
                              context.l10n().cancel,
                              textAlign: TextAlign.center,
                              style: context.cvColors().textFirst.s16W500,
                            ),
                          ),
                        )),
                        const SizedBox(width: 12),
                        Expanded(
                            child: InkWell(
                          onTap: _canSubmit ? () => _save(context) : null,
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration:
                                BoxDecoration(
                                    borderRadius: BorderRadius.circular(24),
                                    color: _canSubmit
                                        ? context.cvColors().textFirst
                                        : context.cvColors().textFirst.withValues(alpha: 0.2)),
                            child: Text(
                              context.l10n().confirm,
                              textAlign: TextAlign.center,
                              style: context.cvColors().textInverseMain.s16W500,
                            ),
                          ),
                        ))
                      ],
                    ))
              ],
            ),
          )
        ],
      ),
    );
  }


  /// 单组份额设置：标题 + 滑块 + 「我的返佣 / 好友返佣」数值行（好友份额 = 1 - 我的份额）
  Widget _buildShareSection({
    required String title,
    required Decimal selfShare,
    required ValueChanged<Decimal> onChanged,
  }) {
    final labelStyle = context.font14().copyWith(color: context.cvColors().textSecond);
    final valueStyle = context.cvColors().textBrand.s14W700;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.cvColors().textFirst.s16W500),
          const SizedBox(height: 12),
          // 合伙人上限加载前忽略手势；加载后版本号变化，重建滑块以显示反推的默认位置
          IgnorePointer(
            ignoring: !_sliderEnabled,
            child: MSXJCDiamondNodeSlisderInvitation(
            key: ValueKey('$title-$_limitVersion'),
            // double 仅用于滑块位置绘制，不回流到份额计算
            value: selfShare.toDouble(),
            height: 4.0,
            nodeWidth: 0,
            sliderWidth: 16.0,
            isShowBubble: false,
            width: MediaQuery.of(context).size.width - 40,
            valueChanged: (percent) {
              if (!_sliderEnabled) return;
              setState(() => onChanged(_shareFromSlider(percent)));
            },
          ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        context.l10n().my_rate_proportion.format([""]),
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(MSXInvitationUtils.formatCommissionRateDecimal(selfShare), style: valueStyle),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    // 使用 Flexible 避免在 BottomSheet 中溢出
                    Flexible(
                      child: Text(
                        context.l10n().friend_rate_proportion.format([""]),
                        textAlign: TextAlign.right,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(MSXInvitationUtils.formatCommissionRateDecimal(Decimal.one - selfShare), style: valueStyle),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 新增邀请码：普通用户成对提交合约、现货本人份额；
  /// 合伙人按四字段提交两产品总返佣率与本人实际返佣率（未拖动时沿用原值，拖动后为总率 × 份额）。
  /// 失败提示由请求层统一弹出，这里恢复可提交状态并记录上下文；弹窗已关闭时不再导航。
  void _save(BuildContext context) {
    if (_submitting || !_canSubmit) return;
    setState(() => _submitting = true);
    final Future request = widget.isPartner
        ? _invitationRepository.addPartnerInviteCode(
            spotCommissionRate: _spotTotalRate!,
            spotSelfCommissionRate:
                _spotSelfRateOrigin ?? MSXInvitationUtils.partnerSelfRate(_spotTotalRate!, _spotSelfShare),
            futureCommissionRate: _futureTotalRate!,
            futureSelfCommissionRate:
                _futureSelfRateOrigin ?? MSXInvitationUtils.partnerSelfRate(_futureTotalRate!, _futureSelfShare),
          )
        : _invitationRepository.addInviteCode(
            spotSelfCommissionRate: _spotSelfShare,
            futureSelfCommissionRate: _futureSelfShare,
          );
    request.then((_) {
      if (!mounted) return;
      XCMToast.success(this.context.l10n().success);
      Navigator.of(this.context).pop({"needRefresh": true});
    }).onError((error, stackTrace) {
      debugPrint("新增邀请码失败 isPartner=${widget.isPartner} errorType=${error.runtimeType}");
      if (mounted) setState(() => _submitting = false);
    });
  }
}
