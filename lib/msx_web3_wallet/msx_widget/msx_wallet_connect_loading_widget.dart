import 'dart:io';

import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'package:msx/generated/jc_assets.dart';

class MSXWalletConnectLoading {
  MSXWalletConnectLoading._internal();

  /// Show the loading dialog
  static void show({
    String text = "MSXLoading...",
    String imagePath = MsximageAsset.assetPngMsxWeb3WalletConnectLoading,
  }) {
    BackButtonInterceptor.add(_interceptor);
    EasyLoading.show(
      indicator: _buildCustomIndicator(imagePath, text),
      dismissOnTap: true,
    );
  }

  /// Custom indicator (progress + walletconnect image)
  static Widget _buildCustomIndicator(String imagePath, String text) {
    return Center(
      child: Container(
        width: 135,
        height: 160,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            const BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 58,
                  height: 58,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                  ),
                ),
                Image.asset(
                  imagePath,
                  width: 48,
                  height: 48,
                ),
              ],
            ),
            const SizedBox(height: 25),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  /// Handle back button while loading
  static bool _interceptor(bool stopEvent, RouteInfo info) {
    if (EasyLoading.isShow) {
      EasyLoading.dismiss();
      return true;
    }
    return false;
  }

  /// Dismiss loading dialog
  static void dismiss() {
    if (EasyLoading.isShow) {
      EasyLoading.dismiss();
    }
    BackButtonInterceptor.remove(_interceptor);
  }

  /// Configure EasyLoading theme
  static void config({bool isDark = false}) {
    EasyLoading.instance
      ..boxShadow = [const BoxShadow(color: Colors.transparent)]
      ..displayDuration = const Duration(milliseconds: 2000)
      ..indicatorType = Platform.isIOS
          ? EasyLoadingIndicatorType.ring
          : EasyLoadingIndicatorType.wave
      ..loadingStyle = EasyLoadingStyle.custom
      ..indicatorSize = 24.0
      ..radius = 10.0
      ..progressColor = const Color(0xFFBCFF2F)
      ..backgroundColor = Colors.white
      ..indicatorColor = Colors.blue
      ..textColor = isDark ? Colors.white : Colors.black
      ..userInteractions = false
      ..dismissOnTap = false;
  }
}

