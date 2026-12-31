import Foundation

/// A coarse, explainable recovery ETA. Estimate only (not medical / not Garmin proprietary).
public struct RecoveryEstimate: Sendable, Hashable, Codable {
    public var minHours: Int
    public var maxHours: Int
    /// 0-1 confidence based on available signals.
    public var confidence: Double
    public var reasons: [String]
    public var isEstimate: Bool

    public init(minHours: Int, maxHours: Int, confidence: Double, reasons: [String], isEstimate: Bool = true) {
        self.minHours = minHours
        self.maxHours = maxHours
        self.confidence = confidence
        self.reasons = reasons
        self.isEstimate = isEstimate
    }

    public var label: String { "\(minHours)–\(maxHours) h" }
}

enum RecoveryEstimator {
    static func estimate(_ ctx: ScoringContext) -> RecoveryEstimate? {
        // Need some training/load context; otherwise ETA is not meaningful.
        let recent = Array(ctx.recent(7))
        guard recent.count >= 3 else { return nil }

        let loads = recent.compactMap { $0.trainingLoad > 0 ? $0.trainingLoad : $0.activeEnergy }
        guard let latestLoad = loads.last else { return nil }
        let baselineLoad = Stats.mean(Array(loads.dropLast())) ?? latestLoad
        let floor = 150.0
        let strain = latestLoad / max(baselineLoad, floor)

        // Base window from strain/load.
        var minH: Double
        var maxH: Double
        var reasons: [String] = []
        switch strain {
        case ..<0.8:
            minH = 0; maxH = 12; reasons.append("Light recent load")
        case ..<1.3:
            minH = 6; maxH = 24; reasons.append("Moderate recent load")
        case ..<2.0:
            minH = 24; maxH = 48; reasons.append("Higher-than-usual recent load")
        default:
            minH = 48; maxH = 72; reasons.append("Very high recent load")
        }

        var confidence = 0.45

        // HRV adjustment (personal baseline z).
        if let hrv = hrvZ(ctx) {
            confidence += 0.2
            if hrv < -1.0 { minH += 12; maxH += 12; reasons.append("HRV below your baseline") }
            else if hrv < -0.5 { minH += 6; maxH += 6; reasons.append("HRV slightly below baseline") }
            else if hrv > 0.5 { minH -= 6; maxH -= 6; reasons.append("HRV above baseline") }
        }

        // Resting/sleeping HR adjustment (higher than baseline = worse).
        if let rhr = rhrZ(ctx) {
            confidence += 0.15
            if rhr < -1.0 { minH += 8; maxH += 8; reasons.append("Resting HR above baseline") } // inverted z
            else if rhr > 0.5 { minH -= 4; maxH -= 4; reasons.append("Resting HR near/below baseline") }
        }

        // Sleep adjustment.
        if let sleep = ctx.today.sleep {
            confidence += 0.2
            let hours = sleep.asleep / 3600
            let goal = ctx.configuration.sleepGoalHours
            if hours < goal - 1.5 { minH += 8; maxH += 12; reasons.append("Short sleep") }
            else if hours >= goal { minH -= 4; maxH -= 4; reasons.append("Sleep goal met") }
        }

        minH = Stats.clamp(minH, 0, 72)
        maxH = Stats.clamp(maxH, minH, 72)
        // Round to 6-hour buckets for readability.
        let minI = Int((minH / 6).rounded()) * 6
        let maxI = max(minI, Int((maxH / 6).rounded()) * 6)
        confidence = Stats.clamp(confidence, 0.2, 0.9)
        return RecoveryEstimate(minHours: min(minI, 72), maxHours: min(maxI, 72), confidence: confidence, reasons: Array(reasons.prefix(3)))
    }

    private static func hrvZ(_ ctx: ScoringContext) -> Double? {
        let metric: KeyPath<DayMetrics, Double?>
        if ctx.today.rmssdOvernight != nil {
            metric = \DayMetrics.rmssdOvernight
        } else if ctx.today.hrvOvernight != nil {
            metric = \DayMetrics.hrvOvernight
        } else {
            metric = \DayMetrics.hrvAllDay
        }
        guard let value = ctx.today[keyPath: metric], value > 0,
              let baseline = ctx.baseline(metric, minimumSpread: HRVScorer.minimumLogSpread, transform: log) else { return nil }
        return baseline.zScore(log(value))
    }

    private static func rhrZ(_ ctx: ScoringContext) -> Double? {
        let metric: KeyPath<DayMetrics, Double?> = ctx.today.sleepingHeartRate != nil ? \DayMetrics.sleepingHeartRate : \DayMetrics.appleRestingHeartRate
        guard let value = ctx.today[keyPath: metric],
              let baseline = ctx.baseline(metric, minimumSpread: RestingHeartRateScorer.minimumSpread) else { return nil }
        // Invert: higher than usual resting HR is worse.
        return -baseline.zScore(value)
    }
}
