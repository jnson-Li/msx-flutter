import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';

/// 充值加速页进入后默认选中的链。
///
/// - 未指定 [chainId]：取列表第一条；
/// - 指定了 [chainId]：只匹配 chainId 相同的链，找不到时返回 null，
///   不回落到第一条，避免把加速申请提交到用户没选的链；
/// - 链列表为空时返回 null。
///
/// 返回 null 时调用方保持未选中状态，由页面展示空态，不应抛出异常。
MSXWalletsChainInfoModel? pickFastRechargeChain(
  List<MSXWalletsChainInfoModel> chains,
  String chainId,
) {
  if (chains.isEmpty) {
    return null;
  }
  if (chainId.isEmpty) {
    return chains.first;
  }
  for (final chain in chains) {
    if (chain.chainId?.toString() == chainId) {
      return chain;
    }
  }
  return null;
}
