import Foundation

/// Coarse physiological tension/stress-load estimate. NOT emotion recognition and NOT medical advice.
public struct TensionEstimate: Sendable, Hashable, Codable {
    public enum Level: String, Sendable, Codable { case relaxed, normal, elevated }
    public var level: Level
    /// 0-1 confidence based on available signals.
    public var confidence: Double
    public var reasons: [String]
    public var isEstimate: Bool

    public init(level: Level, confidence: Double, reasons: [String], isEstimate: Bool = true) {
        self.level = level
        self.confidence = confidence
        self.reasons = reasons
        self.isEstimate = isEstimate
    }

    public var label: String {
        switch level {
        case .relaxed: return "Relaxed"
        case .normal: return "Normal"
        case .elevated: return "Elevated"
        }
    }
}

enum TensionEstimator {
    static func estimate(_ ctx: ScoringContext) -> TensionEstimate? {
        var score: Double = 0
        var confidence = 0.2
        var reasons: [String] = []

        // HRV below personal baseline can indicate higher physiological load/tension (not a specific emotion).
        if let hrv = hrvZ(ctx) {
            confidence += 0.3
            if hrv < -1.0 { score += 2; reasons.append("HRV below your baseline") }
            else if hrv < -0.5 { score += 1; reasons.append("HRV slightly below baseline") }
            else if hrv > 0.5 { score -= 1; reasons.append("HRV above baseline") }
        }

        // Higher resting/sleeping HR than baseline can indicate strain.
        if let rhr = rhrZ(ctx) {
            confidence += 0.2
            if rhr < -1.0 { score += 2; reasons.append("Resting HR above baseline") }
            else if rhr < -0.5 { score += 1; reasons.append("Resting HR slightly above baseline") }
            else if rhr > 0.5 { score -= 1; reasons.append("Resting HR below baseline") }
        }

        // Poor/short sleep can increase physiological tension.
        if let sleep = ctx.today.sleep {
            confidence += 0.2
            let hours = sleep.asleep / 3600
            let goal = ctx.configuration.sleepGoalHours
            if hours < goal - 1.5 || sleep.interruptions >= 4 { score += 1; reasons.append("Sleep was short or disrupted") }
            else if hours >= goal && sleep.interruptions <= 1 { score -= 1; reasons.append("Sleep was settled") }
        }

        // Respiratory rate above baseline (if available) can add context.
        if let rr = ctx.today.respiratoryRate, let baseline = ctx.baseline(\.respiratoryRate, minimumSpread: 0.5) {
            confidence += 0.1
            let delta = rr - baseline.median
            if delta >= 1.5 { score += 1; reasons.append("Breathing rate above baseline") }
        }

        guard confidence >= 0.4 else { return nil }
        let level: TensionEstimate.Level
        if score >= 3 { level = .elevated }
        else if score <= -1 { level = .relaxed }
        else { level = .normal }
        if reasons.isEmpty { reasons = ["Close to your usual baseline"] }
        return TensionEstimate(level: level, confidence: Stats.clamp(confidence, 0.2, 0.9), reasons: Array(reasons.prefix(3)))
    }

    private static func hrvZ(_ ctx: ScoringContext) -> Double? {
        let metric: KeyPath<DayMetrics, Double?>
        if ctx.today.rmssdOvernight != nil { metric = \DayMetrics.rmssdOvernight }
        else if ctx.today.hrvOvernight != nil { metric = \DayMetrics.hrvOvernight }
        else { metric = \DayMetrics.hrvAllDay }
        guard let value = ctx.today[keyPath: metric], value > 0,
              let baseline = ctx.baseline(metric, minimumSpread: HRVScorer.minimumLogSpread, transform: log) else { return nil }
        return baseline.zScore(log(value))
    }

    private static func rhrZ(_ ctx: ScoringContext) -> Double? {
        let metric: KeyPath<DayMetrics, Double?> = ctx.today.sleepingHeartRate != nil ? \DayMetrics.sleepingHeartRate : \DayMetrics.appleRestingHeartRate
        guard let value = ctx.today[keyPath: metric],
              let baseline = ctx.baseline(metric, minimumSpread: RestingHeartRateScorer.minimumSpread) else { return nil }
        return -baseline.zScore(value)
    }
}
