package com.jc.wallet_core.api
import WalletCoreFlutterApi
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class WalletCoreFlutterApiWrapper(binaryMessenger: BinaryMessenger) {
    private var api: WalletCoreFlutterApi = WalletCoreFlutterApi(binaryMessenger)
    fun flutterTest(str: String) {
        CoroutineScope(Dispatchers.Main).launch {
            api.flutterApiTest(str) {}
        }
    }
}