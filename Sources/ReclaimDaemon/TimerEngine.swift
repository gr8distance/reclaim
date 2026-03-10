import Foundation
import ReclaimShared

final class TimerEngine {
    /// Calculate remaining seconds for a block.
    /// Uses wall-clock endTime with anti-tamper clamping.
    func remainingSeconds(state: BlockState) -> Int {
        let wallRemaining = Int(state.endTime.timeIntervalSinceNow)

        // Clamp: if remaining > original duration, clock was set back
        let clamped = min(wallRemaining, state.originalDurationSeconds)

        return max(clamped, 0)
    }

    /// Check if the block has expired
    func isExpired(state: BlockState) -> Bool {
        return remainingSeconds(state: state) <= 0
    }
}
