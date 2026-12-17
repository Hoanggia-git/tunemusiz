import XCTest
@testable import OpenTuneCore

final class AudioDSPTests: XCTestCase {
    func testPeakingFilterHitsTargetGainAtCenterFrequency() {
        let c = BiquadCoefficients.peaking(sampleRate: 44100, frequency: 1000, q: 1.41, gainDb: 6.0)
        let at1k = c.magnitudeDb(at: 1000, sampleRate: 44100)
        let at100 = c.magnitudeDb(at: 100, sampleRate: 44100)
        XCTAssertEqual(at1k, 6.0, accuracy: 0.2)
        XCTAssertLessThan(abs(at100), 0.3)
    }

    func testResponseCurveMatchesConfigEnabledState() {
        var config = AudioLabConfig.default
        XCTAssertFalse(config.hasActiveDSP)
        XCTAssertTrue(AudioResponseCurve.filters(for: config, sampleRate: 48000).isEmpty)

        config.enabled = true
        config.bassBoostDb = 6.0
        XCTAssertTrue(config.hasActiveDSP)
        let points = AudioResponseCurve.curvePoints(for: config, sampleRate: 48000, count: 32)
        XCTAssertEqual(points.count, 32)
        XCTAssertGreaterThan(points.first!.db, 4.5)
        XCTAssertLessThan(abs(points.last!.db), 0.5)
    }

    func testDSPChainProcessesStereoWithoutClippingOrNaN() {
        let chain = AudioDSPChain()
        var config = RemixPreset.bassBoosted.applied(to: .default)
        config.eightDEnabled = true
        chain.configure(sampleRate: 44100, config: config)

        let frames = 1024
        var left = [Float](repeating: 0, count: frames)
        var right = [Float](repeating: 0, count: frames)
        for i in 0..<frames {
            let t = Double(i) / 44100.0
            left[i] = Float(0.95 * sin(2.0 * .pi * 60.0 * t))
            right[i] = Float(0.95 * cos(2.0 * .pi * 60.0 * t))
        }

        left.withUnsafeMutableBufferPointer { lBuf in
            right.withUnsafeMutableBufferPointer { rBuf in
                chain.processStereo(left: lBuf.baseAddress!, right: rBuf.baseAddress!, frames: frames)
            }
        }

        for sample in left + right {
            XCTAssertFalse(sample.isNaN)
            XCTAssertFalse(sample.isInfinite)
            XCTAssertLessThanOrEqual(abs(sample), 1.0)
        }
    }

    func testPresetMatching() {
        var config = AudioLabConfig.default
        config.bandGains = EqPreset.pop.gains
        XCTAssertEqual(config.matchingPresetId, EqPreset.pop.id)
    }

    func testStereoReverbProducesTailWithoutOverflow() {
        let chain = AudioDSPChain()
        var config = AudioLabConfig.default
        config.enabled = true
        config.reverbPreset = .plate
        config.reverbMix = 0.5
        config.reverbRoomSize = 0.8
        chain.configure(sampleRate: 44100, config: config)

        let frames = 4096
        var left = [Float](repeating: 0, count: frames)
        var right = [Float](repeating: 0, count: frames)
        left[0] = 0.9
        right[0] = 0.9

        left.withUnsafeMutableBufferPointer { lBuf in
            right.withUnsafeMutableBufferPointer { rBuf in
                chain.processStereo(left: lBuf.baseAddress!, right: rBuf.baseAddress!, frames: frames)
            }
        }

        let tailEnergy = left[1500..<3500].reduce(Float(0)) { $0 + abs($1) }
        XCTAssertGreaterThan(tailEnergy, 0.01)
        for sample in left + right {
            XCTAssertFalse(sample.isNaN)
            XCTAssertLessThanOrEqual(abs(sample), 1.0)
        }
    }
}
