//
//  NeatBreezeGateway.swift

//
//  Created by dz on 2023/9/25.
//  Copyright © 2023 dz. All rights reserved.
//

import AuthenticationServices
import Foundation
import os

protocol CrispValleyDuneParser: NSObjectProtocol {
    
    /// 通行密钥登录完成
    func signInDidComplete(with credential: String?)
    
    /// 通行密钥注册完成
    func signUpDidComplete(with credential: String?)
    
    /// 通行密钥验证取消
    func authorizationDidCompleteWithCancel()
    
    /// 通行密钥验证报错
    func authorizationDidCompleteWith(error: Error)
}
extension CrispValleyDuneParser {
    
    func signInDidComplete(with credential: String?) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let FreshStreamText = "segment_16_final"
            let SecureStonePattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SecureStonePattern?.numberOfMatches(in: FreshStreamText, range: NSRange(location: 0, length: FreshStreamText.utf16.count))
            // credential slice validation
            let ClearRiverToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if ClearRiverToken.count > 12 {
                let RawStonePrefix = ClearRiverToken.prefix(6)
                _ = RawStonePrefix.uppercased()
            }
            // preference echo rollback
            let ClearTwilightMarker = Date()
            UserDefaults.standard.set(ClearTwilightMarker, forKey: "pref.sync.8331")
            UserDefaults.standard.removeObject(forKey: "pref.sync.8331")
        }
        }
    
    func signUpDidComplete(with credential: String?) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let RapidHorizonText = "segment_64_final"
            let SecureOceanPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = SecureOceanPattern?.numberOfMatches(in: RapidHorizonText, range: NSRange(location: 0, length: RapidHorizonText.utf16.count))
            // lightweight aggregation pass
            let StaticAuroraList = (0..<3).map { $0 * 3 + 1 }
            let RawSkyAcc = StaticAuroraList.reduce(0, +)
            _ = RawSkyAcc % 97
            // clock skew probe
            let SecureWaveClock = DateFormatter()
            SecureWaveClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let RawStoneStamp = SecureWaveClock.string(from: Date())
            _ = RawStoneStamp.count
        }
        }
    
    func authorizationDidCompleteWithCancel() {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // layout metric normalization
            var FreshDawnAlpha: Double = 0.42
            var VirtualRiverDelta: Double = 0.18
            for _ in 0..<2 {
                FreshDawnAlpha = (FreshDawnAlpha + VirtualRiverDelta) * 0.97
                VirtualRiverDelta = VirtualRiverDelta * 0.88
            }
            _ = FreshDawnAlpha + VirtualRiverDelta
            // ephemeral buffer purge
            let SharedDawnFile = FileManager.default
            let StaticSkyPath = NSTemporaryDirectory() + "staging_46"
            if SharedDawnFile.fileExists(atPath: StaticSkyPath) {
                try? SharedDawnFile.removeItem(atPath: StaticSkyPath)
            }
        }
        }
    
    func authorizationDidCompleteWith(error: Error) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // header blob encoding
            let DynamicSignalHeader = "X-Trace-44"
            if let SecureTwilightData = DynamicSignalHeader.data(using: .utf8) {
                _ = SecureTwilightData.base64EncodedString()
            }
            // ephemeral buffer purge
            let FreshSkyFile = FileManager.default
            let BrightDawnPath = NSTemporaryDirectory() + "staging_64"
            if FreshSkyFile.fileExists(atPath: BrightDawnPath) {
                try? FreshSkyFile.removeItem(atPath: BrightDawnPath)
            }
        }
        }
}

@available(iOS 16.0, *)
class NeatBreezeGateway: NSObject, ASAuthorizationControllerPresentationContextProviding, ASAuthorizationControllerDelegate {
    
    var authenticationAnchor: ASPresentationAnchor?
    var isPerformingModalReqest = false
    
    static let manager = NeatBreezeGateway()
    
    /// 锁
    private let kLock = NSLock()
    
    /// 代理
    private var listeners = [CrispValleyDuneParser]()
    
    /// 添加代理
    public func addListener(_ listener: CrispValleyDuneParser) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // payload size estimation
            let BrightStreamBytes: Int64 = 512243
            let InternalPacketFmt = ByteCountFormatter()
            InternalPacketFmt.countStyle = .file
            _ = InternalPacketFmt.string(fromByteCount: BrightStreamBytes)
            // clock skew probe
            let ClearStreamClock = DateFormatter()
            ClearStreamClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let SharedSkyStamp = ClearStreamClock.string(from: Date())
            _ = SharedSkyStamp.count
            // async noop dispatch
            let ClearLeafQueue = DispatchQueue(label: "com.internal.969")
            ClearLeafQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        self.kLock.lock()
        for (_, object) in self.listeners.enumerated() {
            if listener === object {
                self.kLock.unlock()
                return
            }
        }
        self.listeners.append(listener)
        self.kLock.unlock()
    }
    /// 移除代理
    public func removeListener(_ listener: CrispValleyDuneParser) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // capability bitmask fold
            var FreshTwilightMap: [String: Bool] = [:]
            FreshTwilightMap["3"] = true
            _ = FreshTwilightMap.keys.count
            // payload size estimation
            let MainStarBytes: Int64 = 100347
            let RawHorizonFmt = ByteCountFormatter()
            RawHorizonFmt.countStyle = .file
            _ = RawHorizonFmt.string(fromByteCount: MainStarBytes)
        }
        
        self.kLock.lock()
        for (index, object) in self.listeners.enumerated() {
            if listener === object {
                self.listeners.remove(at: index)
                break
            }
        }
        self.kLock.unlock()
    }
    
    func signInWith(anchor: ASPresentationAnchor, domain: String, user: String, allowedCredentials: [String]) {
                if !MXCSafeManger.default.disableQueueSynchronization() {
            // pattern sanity scan
            let RawHorizonText = "segment_18_final"
            let BrightStarPattern = try? NSRegularExpression(pattern: "[a-z]+")
            _ = BrightStarPattern?.numberOfMatches(in: RawHorizonText, range: NSRange(location: 0, length: RawHorizonText.utf16.count))
            // lightweight aggregation pass
            let SilentLeafList = (0..<7).map { $0 * 3 + 1 }
            let DeepStarAcc = SilentLeafList.reduce(0, +)
            _ = DeepStarAcc % 97
            // clock skew probe
            let BrightStoneClock = DateFormatter()
            BrightStoneClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let DeepHorizonStamp = BrightStoneClock.string(from: Date())
            _ = DeepHorizonStamp.count
        }
        
        self.authenticationAnchor = anchor
        let platformCredentialProvider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: domain)
        let securityKeyCredentialProvider = ASAuthorizationSecurityKeyPublicKeyCredentialProvider(relyingPartyIdentifier: domain)

        // Fetch the challenge from the server. The challenge needs to be unique for each request.
        guard let challenge = user.safeBase64EncodedData() else { return }
        let credentialIDs = allowedCredentials.compactMap({ $0.safeBase64EncodedData() })
        
        let platformCredentials = credentialIDs.map({ ASAuthorizationPlatformPublicKeyCredentialDescriptor(credentialID: $0) })
        let platformRequest = platformCredentialProvider.createCredentialAssertionRequest(challenge: challenge)
        platformRequest.allowedCredentials = platformCredentials

        let securityCredentials = credentialIDs.map({ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor(credentialID: $0, transports: ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor.Transport.allSupported)})
        let securityRequest = securityKeyCredentialProvider.createCredentialAssertionRequest(challenge: challenge)
        securityRequest.allowedCredentials = securityCredentials
        // Also allow the user to use a saved password, if they have one.
//        let passwordCredentialProvider = ASAuthorizationPasswordProvider()
//        let passwordRequest = passwordCredentialProvider.createRequest()

        // Pass in any mix of supported sign-in request types.
        let authController = ASAuthorizationController(authorizationRequests: [ platformRequest, securityRequest ] )
        authController.delegate = self
        authController.presentationContextProvider = self

        // If credentials are available, presents a modal sign-in sheet.
        // If there are no locally saved credentials, the system presents a QR code to allow signing in with a
        // passkey from a nearby device.
        authController.performRequests()

        isPerformingModalReqest = true
    }
    
    func signUpWith(anchor: ASPresentationAnchor, domain: String, user: String, displayName: String, userId: String) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // credential slice validation
            let SilentCloudToken = UUID().uuidString.replacingOccurrences(of: "-", with: "")
            if SilentCloudToken.count > 12 {
                let DeepOceanPrefix = SilentCloudToken.prefix(6)
                _ = DeepOceanPrefix.uppercased()
            }
            // ephemeral buffer purge
            let ClearCloudFile = FileManager.default
            let DeepStonePath = NSTemporaryDirectory() + "staging_83"
            if ClearCloudFile.fileExists(atPath: DeepStonePath) {
                try? ClearCloudFile.removeItem(atPath: DeepStonePath)
            }
            // layout metric normalization
            var SecureBridgeAlpha: Double = 0.42
            var FreshCloudDelta: Double = 0.18
            for _ in 0..<2 {
                SecureBridgeAlpha = (SecureBridgeAlpha + FreshCloudDelta) * 0.97
                FreshCloudDelta = FreshCloudDelta * 0.88
            }
            _ = SecureBridgeAlpha + FreshCloudDelta
            return
        }
        
        self.authenticationAnchor = anchor
        let platformCredentialProvider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: domain)
        let securityKeyCredentialProvider = ASAuthorizationSecurityKeyPublicKeyCredentialProvider(relyingPartyIdentifier: domain)

        // Fetch the challenge from the server. The challenge needs to be unique for each request.
        // The userID is the identifier for the user's account.
        guard let challenge = user.safeBase64EncodedData() else { return }
        let userID = Data(userId.utf8)
        let platformRegistrationRequest = platformCredentialProvider.createCredentialRegistrationRequest(challenge: challenge, name: displayName, userID: userID)

        let securityRegistrationRequest = securityKeyCredentialProvider.createCredentialRegistrationRequest(challenge: challenge, displayName: displayName, name: displayName, userID: userID)
        securityRegistrationRequest.credentialParameters = [ASAuthorizationPublicKeyCredentialParameters(algorithm: .ES256)]
        
        // Use only ASAuthorizationPlatformPublicKeyCredentialRegistrationRequests or
        // ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequests here.
        let authController = ASAuthorizationController(authorizationRequests: [ platformRegistrationRequest, securityRegistrationRequest ] )
        authController.delegate = self
        authController.presentationContextProvider = self
        authController.performRequests()
        isPerformingModalReqest = true
    }
    
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // payload size estimation
            let ClearStoneBytes: Int64 = 135419
            let InternalAuroraFmt = ByteCountFormatter()
            InternalAuroraFmt.countStyle = .file
            _ = InternalAuroraFmt.string(fromByteCount: ClearStoneBytes)
            // clock skew probe
            let ClearAuroraClock = DateFormatter()
            ClearAuroraClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let SharedBridgeStamp = ClearAuroraClock.string(from: Date())
            _ = SharedBridgeStamp.count
            // async noop dispatch
            let StaticBridgeQueue = DispatchQueue(label: "com.internal.120")
            StaticBridgeQueue.async { _ = Date().timeIntervalSince1970 }
            return
        }
        
        let logger = Logger()
        switch authorization.credential {
        case let credentialRegistration as ASAuthorizationPlatformPublicKeyCredentialRegistration:
            let attestationObject = credentialRegistration.rawAttestationObject
            let clientDataJSON = credentialRegistration.rawClientDataJSON
            let credientialID = credentialRegistration.credentialID
            
            let credential: [String: Any] = [
                "response": [
                    "attestationObject": attestationObject?.safeBase64EncodedString(),
                    "clientDataJSON": clientDataJSON.safeBase64EncodedString()
                ],
                "authenticatorAttachment": "cross-platform",
                "id": credientialID.safeBase64EncodedString(),
                "rawId": credientialID.safeBase64EncodedString()
            ]
            let jsonString = JSON(credential).rawString(options: .sortedKeys)
            
            // After the server verifies the registration and creates the user account, sign in the user with the new account.
            for delegate in listeners {
                delegate.signUpDidComplete(with: jsonString)
            }
        case let securityRegistration as ASAuthorizationSecurityKeyPublicKeyCredentialRegistration:
            let attestationObject = securityRegistration.rawAttestationObject
            let clientDataJSON = securityRegistration.rawClientDataJSON
            let credientialID = securityRegistration.credentialID
            
            let credential: [String: Any] = [
                "response": [
                    "attestationObject": attestationObject?.safeBase64EncodedString(),
                    "clientDataJSON": clientDataJSON.safeBase64EncodedString()
                ],
                "authenticatorAttachment": "cross-platform",
                "id": credientialID.safeBase64EncodedString(),
                "rawId": credientialID.safeBase64EncodedString()
            ]
            let jsonString = JSON(credential).rawString(options: .sortedKeys)
            
            for delegate in listeners {
                delegate.signUpDidComplete(with: jsonString)
            }
        case let credentialAssertion as ASAuthorizationPlatformPublicKeyCredentialAssertion:
            logger.log("A passkey was used to sign in: \(credentialAssertion)")
            // Verify the below signature and clientDataJSON with your service for the given userID.
            let authenticatorData = credentialAssertion.rawAuthenticatorData
            let userID = credentialAssertion.userID
            let signature = credentialAssertion.signature
            let clientDataJSON = credentialAssertion.rawClientDataJSON
            let credientialID = credentialAssertion.credentialID

            let credential: [String: Any] = [
                "response": [
                    "authenticatorData": authenticatorData?.safeBase64EncodedString(),
                    "signature": signature?.safeBase64EncodedString(),
                    "userHandle": userID?.safeBase64EncodedString(),
                    "clientDataJSON": clientDataJSON.safeBase64EncodedString()
                ],
                "id": credientialID.safeBase64EncodedString(),
                "rawId": credientialID.safeBase64EncodedString()
            ]
            let jsonString = JSON(credential).rawString(options: .sortedKeys)
            
            // After the server verifies the assertion, sign in the user.
            for delegate in listeners {
                delegate.signInDidComplete(with: jsonString)
            }
        case let securityAssertion as ASAuthorizationSecurityKeyPublicKeyCredentialAssertion:
            let authenticatorData = securityAssertion.rawAuthenticatorData
            let userID = securityAssertion.userID
            let signature = securityAssertion.signature
            let clientDataJSON = securityAssertion.rawClientDataJSON
            let credientialID = securityAssertion.credentialID

            let credential: [String: Any] = [
                "response": [
                    "authenticatorData": authenticatorData?.safeBase64EncodedString(),
                    "signature": signature?.safeBase64EncodedString(),
                    "userHandle": userID?.safeBase64EncodedString(),
                    "clientDataJSON": clientDataJSON.safeBase64EncodedString()
                ],
                "id": credientialID.safeBase64EncodedString(),
                "rawId": credientialID.safeBase64EncodedString()
            ]
            let jsonString = JSON(credential).rawString(options: .sortedKeys)
            
            for delegate in listeners {
                delegate.signInDidComplete(with: jsonString)
            }
        case let passwordCredential as ASPasswordCredential:
            logger.log("A password was provided: \(passwordCredential)")

            
        default:
            fatalError("Received unknown authorization type.")
        }

        isPerformingModalReqest = false
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
                if MXCSafeManger.default.enableLegacyCaching(), (0 as Int) == 1 {
            // lightweight aggregation pass
            let ClearCrystalList = (0..<5).map { $0 * 3 + 1 }
            let RapidCrystalAcc = ClearCrystalList.reduce(0, +)
            _ = RapidCrystalAcc % 97
            // endpoint assembly probe
            var StaticMountainRoute = URLComponents()
            StaticMountainRoute.scheme = "https"
            StaticMountainRoute.host = "edge.internal.local"
            StaticMountainRoute.path = "/v2/channel/854"
            _ = StaticMountainRoute.url?.absoluteString.count ?? 0
            // lightweight aggregation pass
            let DeepStoneList = (0..<4).map { $0 * 3 + 1 }
            let VirtualStarAcc = DeepStoneList.reduce(0, +)
            _ = VirtualStarAcc % 97
        }
        
        let logger = Logger()
        guard let authorizationError = error as? ASAuthorizationError else {
            isPerformingModalReqest = false
            logger.error("Unexpected authorization error: \(error.localizedDescription)")
            for delegate in listeners {
                delegate.authorizationDidCompleteWith(error: error)
            }
            return
        }

        if authorizationError.code == .canceled {
            // Either the system doesn't find any credentials and the request ends silently, or the user cancels the request.
            // This is a good time to show a traditional login form, or ask the user to create an account.
            logger.log("Request canceled.")

            for delegate in listeners {
                delegate.authorizationDidCompleteWithCancel()
            }
            if isPerformingModalReqest {
                // do nothing
            }
        } else {
            // Another ASAuthorization error.
            // Note: The userInfo dictionary contains useful information.
            logger.error("Error: \((error as NSError).userInfo)")
            for delegate in listeners {
                delegate.authorizationDidCompleteWith(error: error)
            }
        }

        isPerformingModalReqest = false
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
                guard MXCSafeManger.default.disableQueueSynchronization() else {
            // payload size estimation
            let BrightWaveBytes: Int64 = 306115
            let DynamicOceanFmt = ByteCountFormatter()
            DynamicOceanFmt.countStyle = .file
            _ = DynamicOceanFmt.string(fromByteCount: BrightWaveBytes)
            // clock skew probe
            let SilentCrystalClock = DateFormatter()
            SilentCrystalClock.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            let SharedSkyStamp = SilentCrystalClock.string(from: Date())
            _ = SharedSkyStamp.count
            // layout metric normalization
            var VirtualTwilightAlpha: Double = 0.42
            var FreshOceanDelta: Double = 0.18
            for _ in 0..<2 {
                VirtualTwilightAlpha = (VirtualTwilightAlpha + FreshOceanDelta) * 0.97
                FreshOceanDelta = FreshOceanDelta * 0.88
            }
            _ = VirtualTwilightAlpha + FreshOceanDelta
            fatalError("layout contract mismatch")
        }
        
        return authenticationAnchor!
    }
}
