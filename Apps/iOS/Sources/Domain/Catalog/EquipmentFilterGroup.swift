/// A broad equipment category used to group exercises in catalog filters.
nonisolated struct EquipmentFilterGroup: Sendable, Equatable {
    let key: String
    let equipment: Set<String>
}
