typedef Scope = Future Function();

extension MSXFutureExt on Future {
  ///
  Future<T> atomicScope<T>({required Scope flag}) async {
    var oldFlag = await flag.call();
    var result = await this;
    var newFlag = await flag.call();
    if (oldFlag == newFlag) {
      return result;
    }
    throw MSXScopeException("scope change oldFlag:$oldFlag newFlag:$newFlag");
  }
}

class MSXScopeException implements Exception {
  String? msg;

  MSXScopeException(this.msg);

  @override
  String toString() {
    return 'MSXScopeException{msg: $msg}';
  }
}
