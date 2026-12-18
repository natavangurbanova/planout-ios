//
//  CSSTiming.swift
//  Planout
//

import Foundation

struct CubicBezier: Sendable {
    private let ax, bx, cx: Double
    private let ay, by, cy: Double

    init(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) {
        cx = 3 * x1
        bx = 3 * (x2 - x1) - cx
        ax = 1 - cx - bx

        cy = 3 * y1
        by = 3 * (y2 - y1) - cy
        ay = 1 - cy - by
    }

    private func sampleX(_ t: Double) -> Double { ((ax * t + bx) * t + cx) * t }
    private func sampleY(_ t: Double) -> Double { ((ay * t + by) * t + cy) * t }
    private func sampleDerivativeX(_ t: Double) -> Double { (3 * ax * t + 2 * bx) * t + cx }

    private func solveX(_ x: Double) -> Double {
        var t = x

        for _ in 0..<8 {
            let error = sampleX(t) - x
            if abs(error) < 1e-6 { return t }
            let derivative = sampleDerivativeX(t)
            if abs(derivative) < 1e-6 { break }
            t -= error / derivative
        }

        var low = 0.0, high = 1.0
        t = x
        while low < high {
            let value = sampleX(t)
            if abs(value - x) < 1e-6 { return t }
            if x > value { low = t } else { high = t }
            t = (high - low) / 2 + low
        }
        return t
    }

    func callAsFunction(_ progress: Double) -> Double {
        guard progress > 0 else { return 0 }
        guard progress < 1 else { return 1 }
        return sampleY(solveX(progress))
    }

    static let linear = CubicBezier(0, 0, 1, 1)
    static let easeInOut = CubicBezier(0.42, 0, 0.58, 1)
    static let easeOut = CubicBezier(0, 0, 0.58, 1)
}

struct KeyframeTrack: Sendable {
    struct Stop: Sendable {
        let at: Double
        let value: Double

        init(_ at: Double, _ value: Double) {
            self.at = at
            self.value = value
        }
    }

    let stops: [Stop]
    let easing: CubicBezier

    init(_ stops: [Stop], easing: CubicBezier = .easeInOut) {
        self.stops = stops.sorted { $0.at < $1.at }
        self.easing = easing
    }

    func value(at progress: Double) -> Double {
        guard let first = stops.first else { return 0 }
        guard let last = stops.last else { return 0 }

        if progress <= first.at { return first.value }
        if progress >= last.at { return last.value }

        for index in 1..<stops.count {
            let end = stops[index]
            guard progress <= end.at else { continue }

            let start = stops[index - 1]
            let span = end.at - start.at
            guard span > 0 else { return end.value }

            let local = easing((progress - start.at) / span)
            return start.value + (end.value - start.value) * local
        }

        return last.value
    }
}
