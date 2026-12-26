import CoreGraphics
import Foundation

/// Procedural rolling snowy hills generator.
/// Smooth, deterministic, and gently escalates difficulty with distance.
final class TerrainGenerator {
    var seed: CGFloat
    var hillAmpMult: CGFloat

    init(seed: CGFloat = 17.3, hillAmpMult: CGFloat = 1.0) {
        self.seed = seed
        self.hillAmpMult = hillAmpMult
    }

    /// Terrain surface Y (in world points) at horizontal position `x`.
    func height(at x: CGFloat) -> CGFloat {
        // Gentle flat launch zone for the first ~140 pt so start feels welcoming.
        if x < -100 {
            return 120 + (abs(x + 100) * 0.45) // gentle snow wall behind start
        }
        let ramp = smoothstep(edge0: 0, edge1: 280, x: max(0, x))
        let distanceFactor = min(1.85, 1.0 + max(0, x) / 6800.0) * hillAmpMult

        let base: CGFloat = 120.0
        let h1 = sin(x * 0.0042 + seed) * 68.0 * distanceFactor
        let h2 = sin(x * 0.0097 + seed * 1.9) * 34.0 * distanceFactor
        let h3 = cos(x * 0.0173 + seed * 0.7) * 14.0 * min(1.4, distanceFactor)
        // Slight uphill trend interspersed with fun downhill drops.
        let climb = max(0, x) * 0.018 * max(0.5, hillAmpMult)

        return base + ramp * (h1 + h2 + h3 + climb)
    }

    /// Approximate slope derivative dy/dx at `x`.
    func slope(at x: CGFloat) -> CGFloat {
        let eps: CGFloat = 4.0
        return (height(at: x + eps) - height(at: x - eps)) / (2.0 * eps)
    }

    /// Unit surface normal pointing upward out of the snow.
    func normal(at x: CGFloat) -> CGVector {
        let m = slope(at: x)
        let len = hypot(m, 1.0)
        return CGVector(dx: -m / len, dy: 1.0 / len)
    }

    /// Surface angle in radians.
    func angle(at x: CGFloat) -> CGFloat {
        return atan(slope(at: x))
    }

    private func smoothstep(edge0: CGFloat, edge1: CGFloat, x: CGFloat) -> CGFloat {
        let t = max(0, min(1, (x - edge0) / (edge1 - edge0)))
        return t * t * (3 - 2 * t)
    }
}
