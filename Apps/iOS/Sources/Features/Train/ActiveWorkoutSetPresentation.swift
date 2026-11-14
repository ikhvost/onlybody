import Foundation

/// Ephemeral row identity, independent of its displayed number and the recovery file format.
struct ActiveWorkoutSetPresentation: Identifiable {
    let setID: WorkoutSetID
    let ordinal: UInt64
    init(setID: WorkoutSetID, removedOrdinals: [UInt64]) {
        self.setID = setID
        var ordinal = UInt64(max(0, setID.index))
        for removed in removedOrdinals {
            guard removed <= ordinal else { break }
            ordinal += 1
        }
        self.ordinal = ordinal
    }

    var id: String { "\(setID.itemID).\(ordinal)" }
}
