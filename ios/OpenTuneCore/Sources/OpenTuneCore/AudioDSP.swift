import Foundation

/** A single band of the 10-band graphic/parametric equalizer. */
public struct EqBandDefinition: Sendable, Equatable, Identifiable {
    public let index: Int
    public let frequency: Double
    public let label: String
    public var id: Int { index }

    public static let standard: [EqBandDefinition] = [
        EqBandDefinition(index: 0, frequency: 31, label: "31"),
        EqBandDefinition(index: 1, frequency: 62, label: "62"),
        EqBandDefinition(index: 2, frequency: 125, label: "125"),
        EqBandDefinition(index: 3, frequency: 250, label: "250"),
        EqBandDefinition(index: 4, frequency: 500, label: "500"),
        EqBandDefinition(index: 5, frequency: 1000, label: "1k"),
        EqBandDefinition(index: 6, frequency: 2000, label: "2k"),
        EqBandDefinition(index: 7, frequency: 4000, label: "4k"),
        EqBandDefinition(index: 8, frequency: 8000, label: "8k"),
        EqBandDefinition(index: 9, frequency: 16000, label: "16k"),
    ]
}

/** Curated EQ presets inspired by Mochy Audio Lab. */
public struct EqPreset: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let gains: [Double]

    public static let flat = EqPreset(id: "flat", name: "Flat", gains: [Double](repeating: 0, count: 10))
    public static let bassBoost = EqPreset(id: "bass", name: "Bass Boost", gains: [6.5, 5.0, 3.5, 1.5, 0.0, 0.0, 0.0, 0.5, 1.0, 1.0])
    public static let vocal = EqPreset(id: "vocal", name: "Vocal", gains: [-2.0, -1.0, 0.0, 1.5, 3.0, 4.0, 4.5, 3.0, 1.5, 0.5])
    public static let treble = EqPreset(id: "treble", name: "Treble", gains: [0.0, 0.0, 0.0, 0.0, 0.5, 1.5, 3.0, 4.5, 5.5, 6.0])
    public static let pop = EqPreset(id: "pop", name: "Pop", gains: [-1.0, 2.0, 4.0, 3.5, 1.0, -1.0, -1.5, 1.5, 3.0, 4.0])
    public static let rock = EqPreset(id: "rock", name: "Rock", gains: [4.5, 3.5, 1.5, -1.0, -1.5, 0.5, 2.5, 4.0, 4.5, 4.5])
    public static let electronic = EqPreset(id: "electronic", name: "Electronic", gains: [5.0, 4.0, 1.5, -1.0, -1.5, 1.0, 2.5, 4.0, 4.5, 5.0])
    public static let acoustic = EqPreset(id: "acoustic", name: "Acoustic", gains: [2.5, 2.0, 1.5, 1.0, 1.5, 2.0, 2.5, 3.0, 2.5, 1.5])
    public static let lateNight = EqPreset(id: "latenight", name: "Late Night", gains: [3.5, 2.5, 1.0, 0.0, 1.0, 2.0, 1.5, 0.5, -1.0, -2.0])

    public static let all: [EqPreset] = [
        .flat, .bassBoost, .vocal, .treble, .pop, .rock, .electronic, .acoustic, .lateNight,
    ]
}

/** One-tap Remix moods combining speed, pitch-lock, EQ and spatial FX. */
public enum RemixPreset: String, CaseIterable, Identifiable, Sendable {
    case normal
    case slowed
    case nightcore
    case vaporwave
    case bassBoosted
    case eightD

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .normal: return "Normal"
        case .slowed: return "Slowed"
        case .nightcore: return "Nightcore"
        case .vaporwave: return "Vaporwave"
        case .bassBoosted: return "Bass Boost"
        case .eightD: return "8D Audio"
        }
    }

    public var subtitle: String {
        switch self {
        case .normal: return "1.0× Studio"
        case .slowed: return "0.85× Warm"
        case .nightcore: return "1.25× Bright"
        case .vaporwave: return "0.78× Lo-Fi"
        case .bassBoosted: return "Sub Punch"
        case .eightD: return "360° Headphone"
        }
    }

    public var speed: Float {
        switch self {
        case .normal, .bassBoosted, .eightD: return 1.0
        case .slowed: return 0.85
        case .nightcore: return 1.25
        case .vaporwave: return 0.78
        }
    }

    public var keepPitch: Bool {
        switch self {
        case .slowed, .nightcore, .vaporwave: return false
        case .normal, .bassBoosted, .eightD: return true
        }
    }

    public func applied(to current: AudioLabConfig) -> AudioLabConfig {
        var next = current
        next.enabled = self != .normal
        switch self {
        case .normal:
            next.bandGains = EqPreset.flat.gains
            next.bassBoostDb = 0
            next.clarityDb = 0
            next.stereoWidth = 0
            next.eightDEnabled = false
        case .slowed:
            next.bandGains = EqPreset.lateNight.gains
            next.bassBoostDb = 3.5
            next.clarityDb = 0
            next.stereoWidth = 0.35
            next.eightDEnabled = false
        case .nightcore:
            next.bandGains = EqPreset.pop.gains
            next.bassBoostDb = 1.5
            next.clarityDb = 3.5
            next.stereoWidth = 0.2
            next.eightDEnabled = false
        case .vaporwave:
            next.bandGains = [4.0, 3.0, 1.5, 0.5, 0.0, -1.0, -2.0, -3.0, -3.5, -4.0]
            next.bassBoostDb = 4.0
            next.clarityDb = 0
            next.stereoWidth = 0.5
            next.eightDEnabled = false
        case .bassBoosted:
            next.bandGains = EqPreset.bassBoost.gains
            next.bassBoostDb = 6.5
            next.clarityDb = 1.5
            next.stereoWidth = 0.15
            next.eightDEnabled = false
        case .eightD:
            next.bandGains = EqPreset.flat.gains
            next.bassBoostDb = 1.5
            next.clarityDb = 2.0
            next.stereoWidth = 0.45
            next.eightDEnabled = true
            next.eightDRateHz = 0.18
        }
        return next
    }
}

/** Persistent configuration for Audio Lab (EQ, spatial FX, and playback tuning). */
public struct AudioLabConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var bandGains: [Double]
    public var preampDb: Double
    public var autoPreamp: Bool
    public var bassBoostDb: Double
    public var clarityDb: Double
    public var stereoWidth: Double
    public var eightDEnabled: Bool
    public var eightDRateHz: Double
    public var balance: Double
    public var loudnessNormalization: Bool
    public var smoothFade: Bool

    public init(
        enabled: Bool = false,
        bandGains: [Double] = EqPreset.flat.gains,
        preampDb: Double = 0,
        autoPreamp: Bool = true,
        bassBoostDb: Double = 0,
        clarityDb: Double = 0,
        stereoWidth: Double = 0,
        eightDEnabled: Bool = false,
        eightDRateHz: Double = 0.18,
        balance: Double = 0,
        loudnessNormalization: Bool = true,
        smoothFade: Bool = true
    ) {
        self.enabled = enabled
        self.bandGains = Self.normalizedBands(bandGains)
        self.preampDb = Self.clamp(preampDb, -12, 12)
        self.autoPreamp = autoPreamp
        self.bassBoostDb = Self.clamp(bassBoostDb, 0, 12)
        self.clarityDb = Self.clamp(clarityDb, 0, 12)
        self.stereoWidth = Self.clamp(stereoWidth, 0, 1)
        self.eightDEnabled = eightDEnabled
        self.eightDRateHz = Self.clamp(eightDRateHz, 0.08, 0.45)
        self.balance = Self.clamp(balance, -1, 1)
        self.loudnessNormalization = loudnessNormalization
        self.smoothFade = smoothFade
    }

    public static let `default` = AudioLabConfig()

    public var hasActiveDSP: Bool {
        guard enabled else { return false }
        let anyBand = bandGains.contains { abs($0) > 0.05 }
        return anyBand
            || abs(preampDb) > 0.05
            || bassBoostDb > 0.05
            || clarityDb > 0.05
            || stereoWidth > 0.01
            || eightDEnabled
            || abs(balance) > 0.01
    }

    /** Matches an EQ preset if all 10 bands align closely. */
    public var matchingPresetId: String? {
        EqPreset.all.first { preset in
            zip(bandGains, preset.gains).allSatisfy { abs($0 - $1) < 0.15 }
        }?.id
    }

    /** Calculates preamp after automatic headroom compensation so boosts stay clean. */
    public func effectivePreampDb() -> Double {
        let maxBoost = max(0, (bandGains.max() ?? 0), bassBoostDb * 0.75, clarityDb * 0.75)
        let autoOffset = autoPreamp ? -max(0, maxBoost - 1.5) * 0.65 : 0
        return Self.clamp(preampDb + autoOffset, -18, 12)
    }

    public func sanitized() -> AudioLabConfig {
        AudioLabConfig(
            enabled: enabled,
            bandGains: bandGains,
            preampDb: preampDb,
            autoPreamp: autoPreamp,
            bassBoostDb: bassBoostDb,
            clarityDb: clarityDb,
            stereoWidth: stereoWidth,
            eightDEnabled: eightDEnabled,
            eightDRateHz: eightDRateHz,
            balance: balance,
            loudnessNormalization: loudnessNormalization,
            smoothFade: smoothFade
        )
    }

    private static func normalizedBands(_ bands: [Double]) -> [Double] {
        (0..<10).map { i in
            let v = i < bands.count ? bands[i] : 0
            return clamp(v, -12, 12)
        }
    }

    private static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        guard v.isFinite else { return lo }
        return min(hi, max(lo, v))
    }
}

/**
 * RBJ Audio EQ Cookbook second-order biquad filter coefficients (normalized by a0).
 * Used both for real-time audio processing and plotting the live EQ curve in UI.
 */
public struct BiquadCoefficients: Sendable, Equatable {
    public let b0: Double
    public let b1: Double
    public let b2: Double
    public let a1: Double
    public let a2: Double

    public static let bypass = BiquadCoefficients(b0: 1, b1: 0, b2: 0, a1: 0, a2: 0)

    public static func peaking(sampleRate: Double, frequency: Double, q: Double = 1.41, gainDb: Double) -> BiquadCoefficients {
        guard abs(gainDb) > 0.01, sampleRate > 0, frequency > 0, frequency < sampleRate * 0.49 else {
            return .bypass
        }
        let a = pow(10.0, gainDb / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let alpha = sin(w0) / (2.0 * max(0.2, q))
        let b0 = 1.0 + alpha * a
        let b1 = -2.0 * cosW0
        let b2 = 1.0 - alpha * a
        let a0 = 1.0 + alpha / a
        let a1 = -2.0 * cosW0
        let a2 = 1.0 - alpha / a
        return BiquadCoefficients(b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0)
    }

    public static func lowShelf(sampleRate: Double, frequency: Double, slope: Double = 0.75, gainDb: Double) -> BiquadCoefficients {
        guard abs(gainDb) > 0.01, sampleRate > 0, frequency > 0, frequency < sampleRate * 0.49 else {
            return .bypass
        }
        let a = pow(10.0, gainDb / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = (sinW0 / 2.0) * sqrt((a + 1.0 / a) * (1.0 / max(0.1, slope) - 1.0) + 2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(a) * alpha
        let b0 = a * ((a + 1.0) - (a - 1.0) * cosW0 + twoSqrtAAlpha)
        let b1 = 2.0 * a * ((a - 1.0) - (a + 1.0) * cosW0)
        let b2 = a * ((a + 1.0) - (a - 1.0) * cosW0 - twoSqrtAAlpha)
        let a0 = (a + 1.0) + (a - 1.0) * cosW0 + twoSqrtAAlpha
        let a1 = -2.0 * ((a - 1.0) + (a + 1.0) * cosW0)
        let a2 = (a + 1.0) + (a - 1.0) * cosW0 - twoSqrtAAlpha
        return BiquadCoefficients(b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0)
    }

    public static func highShelf(sampleRate: Double, frequency: Double, slope: Double = 0.75, gainDb: Double) -> BiquadCoefficients {
        guard abs(gainDb) > 0.01, sampleRate > 0, frequency > 0, frequency < sampleRate * 0.49 else {
            return .bypass
        }
        let a = pow(10.0, gainDb / 40.0)
        let w0 = 2.0 * Double.pi * frequency / sampleRate
        let cosW0 = cos(w0)
        let sinW0 = sin(w0)
        let alpha = (sinW0 / 2.0) * sqrt((a + 1.0 / a) * (1.0 / max(0.1, slope) - 1.0) + 2.0)
        let twoSqrtAAlpha = 2.0 * sqrt(a) * alpha
        let b0 = a * ((a + 1.0) + (a - 1.0) * cosW0 + twoSqrtAAlpha)
        let b1 = -2.0 * a * ((a - 1.0) + (a + 1.0) * cosW0)
        let b2 = a * ((a + 1.0) + (a - 1.0) * cosW0 - twoSqrtAAlpha)
        let a0 = (a + 1.0) - (a - 1.0) * cosW0 + twoSqrtAAlpha
        let a1 = 2.0 * ((a - 1.0) - (a + 1.0) * cosW0)
        let a2 = (a + 1.0) - (a - 1.0) * cosW0 - twoSqrtAAlpha
        return BiquadCoefficients(b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0)
    }

    /** Frequency response magnitude in decibels at [frequency]. */
    public func magnitudeDb(at frequency: Double, sampleRate: Double) -> Double {
        guard sampleRate > 0 else { return 0 }
        let w = 2.0 * Double.pi * frequency / sampleRate
        let cos1 = cos(w), sin1 = sin(w)
        let cos2 = cos(2.0 * w), sin2 = sin(2.0 * w)
        let numRe = b0 + b1 * cos1 + b2 * cos2
        let numIm = -b1 * sin1 - b2 * sin2
        let denRe = 1.0 + a1 * cos1 + a2 * cos2
        let denIm = -a1 * sin1 - a2 * sin2
        let numSq = numRe * numRe + numIm * numIm
        let denSq = max(1e-18, denRe * denRe + denIm * denIm)
        return 10.0 * log10(max(1e-12, numSq / denSq))
    }
}

/** Combined EQ + Bass + Clarity filter bank + response curve evaluator. */
public enum AudioResponseCurve {
    public static func filters(for config: AudioLabConfig, sampleRate: Double) -> [BiquadCoefficients] {
        guard config.enabled else { return [] }
        var list: [BiquadCoefficients] = []
        for (band, gain) in zip(EqBandDefinition.standard, config.bandGains) where abs(gain) > 0.05 {
            list.append(.peaking(sampleRate: sampleRate, frequency: band.frequency, q: 1.41, gainDb: gain))
        }
        if config.bassBoostDb > 0.05 {
            list.append(.lowShelf(sampleRate: sampleRate, frequency: 95, slope: 0.75, gainDb: config.bassBoostDb))
        }
        if config.clarityDb > 0.05 {
            list.append(.highShelf(sampleRate: sampleRate, frequency: 4200, slope: 0.75, gainDb: config.clarityDb))
        }
        return list
    }

    /** Evaluates the combined dB curve across log-spaced frequencies for UI plotting. */
    public static func curvePoints(for config: AudioLabConfig, sampleRate: Double = 44100, count: Int = 64) -> [(frequency: Double, db: Double)] {
        let chain = filters(for: config, sampleRate: sampleRate)
        let minLog = log10(24.0)
        let maxLog = log10(18000.0)
        let steps = max(2, count)
        return (0..<steps).map { i in
            let t = Double(i) / Double(steps - 1)
            let freq = pow(10.0, minLog + t * (maxLog - minLog))
            let db = chain.reduce(0.0) { $0 + $1.magnitudeDb(at: freq, sampleRate: sampleRate) }
            return (freq, db)
        }
    }
}

/** Direct Form II transposed biquad state for a single mono channel. */
private struct BiquadState {
    var z1: Double = 0
    var z2: Double = 0

    mutating func reset() {
        z1 = 0
        z2 = 0
    }

    mutating func process(_ x: Double, _ c: BiquadCoefficients) -> Double {
        let y = c.b0 * x + z1
        z1 = c.b1 * x - c.a1 * y + z2
        z2 = c.b2 * x - c.a2 * y
        return y
    }
}

/**
 * Real-time stereo Float32 DSP processor:
 * 10-band EQ + Bass shelf + Clarity shelf + M/S stereo widener + 8D auto-pan + L/R balance + soft limiter.
 */
public final class AudioDSPChain {
    private var sampleRate: Double = 44100
    private var currentConfig: AudioLabConfig = .default
    private var coefficients: [BiquadCoefficients] = []
    private var leftStates: [BiquadState] = []
    private var rightStates: [BiquadState] = []
    private var eightDPhase: Double = 0

    public init() {}

    public func configure(sampleRate: Double, config: AudioLabConfig) {
        let sanitized = config.sanitized()
        let rateChanged = abs(sampleRate - self.sampleRate) > 1
        let filtersChanged = rateChanged
            || sanitized.enabled != currentConfig.enabled
            || sanitized.bandGains != currentConfig.bandGains
            || sanitized.bassBoostDb != currentConfig.bassBoostDb
            || sanitized.clarityDb != currentConfig.clarityDb

        self.sampleRate = max(8000, sampleRate)
        self.currentConfig = sanitized

        if filtersChanged {
            let next = AudioResponseCurve.filters(for: sanitized, sampleRate: self.sampleRate)
            if next.count != coefficients.count || rateChanged {
                leftStates = [BiquadState](repeating: BiquadState(), count: next.count)
                rightStates = [BiquadState](repeating: BiquadState(), count: next.count)
            }
            coefficients = next
        }
    }

    public func reset() {
        for i in leftStates.indices { leftStates[i].reset() }
        for i in rightStates.indices { rightStates[i].reset() }
        eightDPhase = 0
    }

    /** Processes non-interleaved stereo samples in-place. */
    public func processStereo(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frames: Int) {
        guard currentConfig.hasActiveDSP, frames > 0 else { return }
        let preampLinear = pow(10.0, currentConfig.effectivePreampDb() / 20.0)
        let width = currentConfig.stereoWidth
        let panStep = currentConfig.eightDEnabled ? (2.0 * Double.pi * currentConfig.eightDRateHz / sampleRate) : 0
        let staticBal = currentConfig.balance

        for i in 0..<frames {
            var l = Double(left[i]) * preampLinear
            var r = Double(right[i]) * preampLinear

            for f in 0..<coefficients.count {
                let c = coefficients[f]
                l = leftStates[f].process(l, c)
                r = rightStates[f].process(r, c)
            }

            if width > 0.01 {
                let mid = 0.5 * (l + r)
                let side = 0.5 * (l - r) * (1.0 + width * 0.85)
                l = mid + side
                r = mid - side
            }

            var pan = staticBal
            if currentConfig.eightDEnabled {
                eightDPhase += panStep
                if eightDPhase > 2.0 * Double.pi { eightDPhase -= 2.0 * Double.pi }
                pan = max(-1.0, min(1.0, pan + sin(eightDPhase) * 0.72))
            }

            if abs(pan) > 0.01 {
                let angle = (pan + 1.0) * (Double.pi / 4.0)
                let gainL = cos(angle) * 1.41421356237
                let gainR = sin(angle) * 1.41421356237
                l *= gainL
                r *= gainR
            }

            left[i] = Float(softLimit(l))
            right[i] = Float(softLimit(r))
        }
    }

    /** Processes a single mono buffer in-place. */
    public func processMono(_ samples: UnsafeMutablePointer<Float>, frames: Int) {
        guard currentConfig.hasActiveDSP, frames > 0 else { return }
        let preampLinear = pow(10.0, currentConfig.effectivePreampDb() / 20.0)
        for i in 0..<frames {
            var x = Double(samples[i]) * preampLinear
            for f in 0..<coefficients.count {
                x = leftStates[f].process(x, coefficients[f])
            }
            samples[i] = Float(softLimit(x))
        }
    }

    private func softLimit(_ x: Double) -> Double {
        guard x.isFinite else { return 0 }
        if abs(x) <= 0.88 { return x }
        return tanh(x)
    }
}
