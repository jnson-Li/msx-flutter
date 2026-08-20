import Flutter
import UIKit

public class WalletCorePlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let binaryMessenger = registrar.messenger();
        let messageApi = WalletCoreFlutterApiImplementation(binaryMessenger: binaryMessenger)
        WalletCoreApiSetup.setUp(binaryMessenger: binaryMessenger, api: WalletCoreApiImplementation(messageApi: messageApi))
    }
}
