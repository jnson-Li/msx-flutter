import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

StateProvider<bool> updateAddressProvide = StateProvider<bool>((ref) {
  return false;
});

resetUpdateAddressProvide() {
  updateAddressProvide = StateProvider<bool>((ref) {
    return false;
  },
  );
}
