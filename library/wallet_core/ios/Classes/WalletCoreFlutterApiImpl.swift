import Flutter
import UIKit

class WalletCoreFlutterApiImplementation {
    let messageApi: WalletCoreFlutterApi
    init(binaryMessenger: FlutterBinaryMessenger) {
        self.messageApi = WalletCoreFlutterApi(binaryMessenger: binaryMessenger)
    }
    
    func flutterTest(str: String) {
        DispatchQueue.main.async {
            self.messageApi.flutterApiTest(test: str) { _ in }
        }
    }
    
}
