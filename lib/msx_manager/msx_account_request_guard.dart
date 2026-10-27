/// Tracks whether account-scoped asynchronous results still belong to the active account.
class MSXAccountRequestGuard {
  String? _identity;
  int _generation = 0;

  int get generation => _generation;

  bool updateIdentity(String? identity) {
    if (_identity == identity) return false;
    _identity = identity;
    _generation++;
    return true;
  }

  void invalidate() {
    _generation++;
  }

  bool accepts({required int generation, required String? identity}) {
    return generation == _generation && identity == _identity;
  }
}
