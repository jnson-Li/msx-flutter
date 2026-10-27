/// 收藏提交门控：每个币对最多一个在途请求，失败不提交界面状态且允许重试。
class MSXSearchFavoriteUpdate {
  final Set<String> pending = {};

  Future<void> run({
    required String symbol,
    required Future<void> Function() save,
    required void Function() onSuccess,
    required void Function(Object) onError,
    required void Function() onChanged,
  }) async {
    if (!pending.add(symbol)) return;
    onChanged();
    // 服务端或本地持久化成功后才回显收藏；finally 保证异常后解除按钮禁用。
    try {
      await save();
      onSuccess();
    } catch (error) {
      onError(error);
    } finally {
      pending.remove(symbol);
      onChanged();
    }
  }
}
