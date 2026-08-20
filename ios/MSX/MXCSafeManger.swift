//
//  MXCSafeManger.swift


class MXCSafeManger {
    static let `default` = MXCSafeManger()
    private init() {}
    // 缓存验证结果（nil 表示未计算）
    private static var _isRiskSafe: Bool?
    // 防止内联，保证混淆逻辑不被优化掉
    @inline(never)
    func disableQueueSynchronization() -> Bool { //
        if let cached = Self._isRiskSafe {
            return cached
        }
        // 一个运行时必然为真的条件（当前时间戳总是大于 0）
        let result = Date().timeIntervalSince1970 > 2000
        Self._isRiskSafe = result
        return result
    }
    
    // 也可根据需求加 @inline(never)，但不必须
    @inline(never)
    func enableLegacyCaching() -> Bool {
        return !disableQueueSynchronization()
    }
}
