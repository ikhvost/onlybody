import SwiftUI

struct SettingsDataSection: View {
    @Environment(\.locale) private var locale
    let viewModel: SettingsViewModel
    let onImportBackup: () -> Void

    var body: some View {
        SettingsSection(title: locale.string(.uiData)) {
            SettingsDataActionRow(
                title: locale.string(.uiExportBackup),
                badge: "JSON",
                identifier: "settings.data.exportBackup",
                isDisabled: viewModel.isProcessingData
            ) {
                Task { await viewModel.exportBackupJSON() }
            }
            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
            SettingsDataActionRow(
                title: locale.string(.uiImportBackup),
                identifier: "settings.data.importBackup",
                isDisabled: viewModel.isProcessingData,
                action: onImportBackup
            )
            Rectangle().fill(Theme.border).frame(height: Theme.dividerThickness)
            SettingsDataActionRow(
                title: locale.string(.uiExportHistory),
                badge: "CSV",
                identifier: "settings.data.exportCSV",
                isDisabled: viewModel.isProcessingData
            ) {
                Task { await viewModel.exportHistoryCSV() }
            }
        }
    }
}
