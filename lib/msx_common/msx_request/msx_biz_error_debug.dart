/// 仅调试构建命中交易对错误键时暂停；不将原始响应或请求参数写入日志。
/// 与本地化键处理一致，兼容服务端返回的连字符和斜线分隔形式。
bool msxShouldBreakOnInvalidSymbol({
  required bool isDebug,
  required String code,
  required String message,
  required String mc,
}) {
  if (!isDebug) return false;
  return [code, message, mc].any(
    (value) =>
        value.replaceAll('-', '_').replaceAll('/', '_') == 'invalid_symbol',
  );
}
