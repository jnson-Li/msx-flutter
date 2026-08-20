package com.jc.wallet_core
import android.content.Context
import com.jc.wallet_core.api.WalletCoreApiImpl
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** WalletCorePlugin */
class WalletCorePlugin: FlutterPlugin, MethodCallHandler {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private lateinit var context: Context
  init {
    System.loadLibrary("TrustWalletCore")
  }

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    context = flutterPluginBinding.applicationContext
    WalletCoreApi.setUp(
            flutterPluginBinding.binaryMessenger,
            WalletCoreApiImpl(flutterPluginBinding.binaryMessenger, context)
    )
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
  }
}
