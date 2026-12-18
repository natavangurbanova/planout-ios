//
//  SVGPath.swift
//  Planout
//

import Synchronization
import SwiftUI

nonisolated enum SVGPath {

    static func path(_ d: String, in rect: CGRect, viewBox: CGFloat = 24) -> Path {
        let raw = parsed(d)
        let scale = min(rect.width, rect.height) / viewBox
        let transform = CGAffineTransform(translationX: rect.minX, y: rect.minY)
            .scaledBy(x: scale, y: scale)
        return raw.applying(transform)
    }

    private static let cache = Mutex<[String: Path]>([:])

    private static func parsed(_ d: String) -> Path {
        if let hit = cache.withLock({ $0[d] }) { return hit }

        var raw = Path()
        parse(d, into: &raw)
        cache.withLock { $0[d] = raw }
        return raw
    }

    private static func parse(_ d: String, into path: inout Path) {
        var scanner = Scanner(d)
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        var lastCubicControl: CGPoint?
        var lastQuadControl: CGPoint?
        var command: Character?

        while true {
            if let next = scanner.nextCommand() {
                command = next
            } else if command == nil || !scanner.peekIsNumber() {
                break
            } else if command == "M" {
                command = "L"
            } else if command == "m" {
                command = "l"
            }

            guard let cmd = command else { break }
            let relative = cmd.isLowercase

            func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y)
            }

            switch cmd {
            case "M", "m":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                current = point(x, y)
                subpathStart = current
                path.move(to: current)
                lastCubicControl = nil; lastQuadControl = nil

            case "L", "l":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                current = point(x, y)
                path.addLine(to: current)
                lastCubicControl = nil; lastQuadControl = nil

            case "H", "h":
                guard let x = scanner.nextNumber() else { return }
                current = CGPoint(x: relative ? current.x + x : x, y: current.y)
                path.addLine(to: current)
                lastCubicControl = nil; lastQuadControl = nil

            case "V", "v":
                guard let y = scanner.nextNumber() else { return }
                current = CGPoint(x: current.x, y: relative ? current.y + y : y)
                path.addLine(to: current)
                lastCubicControl = nil; lastQuadControl = nil

            case "C", "c":
                guard let x1 = scanner.nextNumber(), let y1 = scanner.nextNumber(),
                      let x2 = scanner.nextNumber(), let y2 = scanner.nextNumber(),
                      let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                let c1 = point(x1, y1), c2 = point(x2, y2), end = point(x, y)
                path.addCurve(to: end, control1: c1, control2: c2)
                current = end; lastCubicControl = c2; lastQuadControl = nil

            case "S", "s":
                guard let x2 = scanner.nextNumber(), let y2 = scanner.nextNumber(),
                      let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                let c1 = reflect(lastCubicControl, about: current)
                let c2 = point(x2, y2), end = point(x, y)
                path.addCurve(to: end, control1: c1, control2: c2)
                current = end; lastCubicControl = c2; lastQuadControl = nil

            case "Q", "q":
                guard let x1 = scanner.nextNumber(), let y1 = scanner.nextNumber(),
                      let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                let c = point(x1, y1), end = point(x, y)
                path.addQuadCurve(to: end, control: c)
                current = end; lastQuadControl = c; lastCubicControl = nil

            case "T", "t":
                guard let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                let c = reflect(lastQuadControl, about: current)
                let end = point(x, y)
                path.addQuadCurve(to: end, control: c)
                current = end; lastQuadControl = c; lastCubicControl = nil

            case "A", "a":
                guard let rx = scanner.nextNumber(), let ry = scanner.nextNumber(),
                      let rotation = scanner.nextNumber(),
                      let largeArc = scanner.nextFlag(), let sweep = scanner.nextFlag(),
                      let x = scanner.nextNumber(), let y = scanner.nextNumber() else { return }
                let end = point(x, y)
                addArc(to: &path, from: current, to: end,
                       rx: rx, ry: ry, rotation: rotation,
                       largeArc: largeArc, sweep: sweep)
                current = end; lastCubicControl = nil; lastQuadControl = nil

            case "Z", "z":
                path.closeSubpath()
                current = subpathStart
                lastCubicControl = nil; lastQuadControl = nil

            default:
                return
            }
        }
    }

    private static func reflect(_ control: CGPoint?, about point: CGPoint) -> CGPoint {
        guard let control else { return point }
        return CGPoint(x: 2 * point.x - control.x, y: 2 * point.y - control.y)
    }

    private static func addArc(
        to path: inout Path,
        from p0: CGPoint, to p1: CGPoint,
        rx rxIn: CGFloat, ry ryIn: CGFloat,
        rotation degrees: CGFloat,
        largeArc: Bool, sweep: Bool
    ) {
        guard p0 != p1 else { return }

        var rx = abs(rxIn), ry = abs(ryIn)
        guard rx > 0, ry > 0 else { path.addLine(to: p1); return }

        let phi = degrees * .pi / 180
        let cosPhi = cos(phi), sinPhi = sin(phi)

        let dx = (p0.x - p1.x) / 2, dy = (p0.y - p1.y) / 2
        let x1 = cosPhi * dx + sinPhi * dy
        let y1 = -sinPhi * dx + cosPhi * dy

        let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lambda > 1 {
            let s = sqrt(lambda)
            rx *= s; ry *= s
        }

        let sign: CGFloat = (largeArc != sweep) ? 1 : -1
        let numerator = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let denominator = rx * rx * y1 * y1 + ry * ry * x1 * x1
        let coefficient = sign * sqrt(max(0, numerator / denominator))

        let cxp = coefficient * rx * y1 / ry
        let cyp = -coefficient * ry * x1 / rx
        let cx = cosPhi * cxp - sinPhi * cyp + (p0.x + p1.x) / 2
        let cy = sinPhi * cxp + cosPhi * cyp + (p0.y + p1.y) / 2

        func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let dot = ux * vx + uy * vy
            let len = sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy)
            guard len > 0 else { return 0 }
            var a = acos(min(1, max(-1, dot / len)))
            if ux * vy - uy * vx < 0 { a = -a }
            return a
        }

        let ux = (x1 - cxp) / rx, uy = (y1 - cyp) / ry
        let vx = (-x1 - cxp) / rx, vy = (-y1 - cyp) / ry

        let theta1 = angle(1, 0, ux, uy)
        var sweepAngle = angle(ux, uy, vx, vy)
        if !sweep && sweepAngle > 0 { sweepAngle -= 2 * .pi }
        if sweep && sweepAngle < 0 { sweepAngle += 2 * .pi }

        let segments = max(1, Int(ceil(abs(sweepAngle) / (.pi / 2))))
        let delta = sweepAngle / CGFloat(segments)
        let alpha = 4.0 / 3.0 * tan(delta / 4)

        var theta = theta1
        for _ in 0..<segments {
            let theta2 = theta + delta
            let cos1 = cos(theta), sin1 = sin(theta)
            let cos2 = cos(theta2), sin2 = sin(theta2)

            let startX = cx + rx * cosPhi * cos1 - ry * sinPhi * sin1
            let startY = cy + rx * sinPhi * cos1 + ry * cosPhi * sin1
            let endX = cx + rx * cosPhi * cos2 - ry * sinPhi * sin2
            let endY = cy + rx * sinPhi * cos2 + ry * cosPhi * sin2

            let d1x = -rx * cosPhi * sin1 - ry * sinPhi * cos1
            let d1y = -rx * sinPhi * sin1 + ry * cosPhi * cos1
            let d2x = -rx * cosPhi * sin2 - ry * sinPhi * cos2
            let d2y = -rx * sinPhi * sin2 + ry * cosPhi * cos2

            path.addCurve(
                to: CGPoint(x: endX, y: endY),
                control1: CGPoint(x: startX + alpha * d1x, y: startY + alpha * d1y),
                control2: CGPoint(x: endX - alpha * d2x, y: endY - alpha * d2y)
            )
            theta = theta2
        }
    }

    private struct Scanner {
        private let chars: [Character]
        private var index = 0

        init(_ source: String) { chars = Array(source) }

        private mutating func skipSeparators() {
            while index < chars.count, chars[index] == " " || chars[index] == ","
                    || chars[index] == "\n" || chars[index] == "\t" || chars[index] == "\r" {
                index += 1
            }
        }

        mutating func nextCommand() -> Character? {
            skipSeparators()
            guard index < chars.count, chars[index].isLetter else { return nil }
            defer { index += 1 }
            return chars[index]
        }

        mutating func peekIsNumber() -> Bool {
            skipSeparators()
            guard index < chars.count else { return false }
            let c = chars[index]
            return c.isNumber || c == "-" || c == "+" || c == "."
        }

        mutating func nextFlag() -> Bool? {
            skipSeparators()
            guard index < chars.count else { return nil }
            switch chars[index] {
            case "0": index += 1; return false
            case "1": index += 1; return true
            default: return nil
            }
        }

        mutating func nextNumber() -> CGFloat? {
            skipSeparators()
            guard index < chars.count else { return nil }

            var buffer = ""
            if chars[index] == "-" || chars[index] == "+" {
                buffer.append(chars[index]); index += 1
            }

            var seenDot = false
            while index < chars.count {
                let c = chars[index]
                if c.isNumber {
                    buffer.append(c); index += 1
                } else if c == ".", !seenDot {
                    seenDot = true; buffer.append(c); index += 1
                } else if c == "e" || c == "E" {
                    buffer.append(c); index += 1
                    if index < chars.count, chars[index] == "-" || chars[index] == "+" {
                        buffer.append(chars[index]); index += 1
                    }
                } else {
                    break
                }
            }

            return Double(buffer).map { CGFloat($0) }
        }
    }
}

struct SVGShape: Shape, Sendable {
    let data: String
    var viewBox: CGFloat = 24

    func path(in rect: CGRect) -> Path {
        SVGPath.path(data, in: rect, viewBox: viewBox)
    }
}
