/// 仅识别接口已有的六种到期交割类型，RWA、空值和未知类型均不按交割处理。
/// 交易对、持仓和行情模型共用此规则，避免通过排除永续/预测误判其它合约。
bool isFuturesDeliveryContractType(String? contractType) => const {
      'CURRENT_WEEK',
      'NEXT_WEEK',
      'CURRENT_MONTH',
      'NEXT_MONTH',
      'CURRENT_QUARTER',
      'NEXT_QUARTER',
    }.contains(contractType);
