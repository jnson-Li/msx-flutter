import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

class MSXAppInfoState extends StateNotifier<MSXAppInfo?> {
  MSXAppInfoState(super.state);

  void update(MSXAppInfo? info) {
    state = info;
  }
}

class MSXUserInfoState extends StateNotifier<MSXUserInfoModel?> {
  MSXUserInfoState(super.state);

  void update(MSXUserInfoModel? info) {
    state = info;
  }
}

class MSXNumberFormatTest extends StatelessWidget {
  const MSXNumberFormatTest({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Row(children: []);
  }
}
