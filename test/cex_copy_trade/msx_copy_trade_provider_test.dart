import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_pages/msx_leader/msx_leader_main_page/msx_provider/msx_copy_trade_provider.dart';
import 'package:msx/msx_user_center/msx_model/msx_user_center_model.dart';

void main() {
  test('profile stays empty without an account and accepts a local update',
      () async {
    final container = ProviderContainer(overrides: [
      copyTradeAccountProvider.overrideWith((ref) => null),
    ]);
    addTearDown(container.dispose);

    expect(
        await container.read(copyTradeAccountNickImgProvider.future), isNull);

    final profile = MSXNickImgModel(nickName: 'Trader', headImg: 'avatar-a');
    final notifier = container.read(copyTradeAccountNickImgProvider.notifier);
    notifier.updateData(profile);
    expect(container.read(copyTradeAccountNickImgProvider).valueOrNull,
        same(profile));

    notifier.refresh();
    expect(
        await container.read(copyTradeAccountNickImgProvider.future), isNull);
  });
}
