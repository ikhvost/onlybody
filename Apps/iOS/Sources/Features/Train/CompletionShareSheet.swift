import SwiftUI
import UIKit

struct CompletionShareSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    let summary: WorkoutCompletionSummary
    let elapsedString: String
    let weightUnit: WeightUnit
    let productBrand: ProductBrand
    let productDisplayName: String

    @State private var selectedStyle: CompletionShareStyle = .muscles
    @State private var renderedImage: UIImage?
    @State private var renderedData = Data()

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()

            VStack(spacing: Theme.space0) {
                NavBarView(title: locale.string(.uiCompletionShareWorkout)) {
                    Button {
                        dismiss()
                    } label: {
                        CloseIcon(color: Theme.text, size: Theme.type20)
                            .frame(width: Theme.touchSize, height: Theme.touchSize)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.glass).buttonBorderShape(.circle)
                    .accessibilityLabel(Text(.uiClose))
                    .accessibilityIdentifier("completion.share.close")
                }

                ScrollView {
                    VStack(spacing: Theme.space20) {
                        CompletionShareCardView(
                            summary: summary,
                            elapsedString: elapsedString,
                            weightUnit: weightUnit,
                            productBrand: productBrand,
                            productDisplayName: productDisplayName,
                            style: selectedStyle
                        )
                        .accessibilityIdentifier("completion.share.preview")

                        HStack(spacing: Theme.space8) {
                            ForEach(CompletionShareStyle.allCases, id: \.self) { style in
                                ChipView(
                                    label: styleTitle(for: style),
                                    isActive: selectedStyle == style,
                                    isSmall: true,
                                    verticalPadding: Theme.space8
                                ) {
                                    selectedStyle = style
                                }
                                .accessibilityIdentifier("completion.share.style.\(style.rawValue)")
                            }
                        }
                    }
                    .padding(.horizontal, Theme.horizontalPadding)
                    .padding(.vertical, Theme.space16)
                }
                .scrollIndicators(.hidden)
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: Theme.space12) {
                if let renderedImage {
                    let previewTitle = summary.workoutName.isEmpty
                        ? locale.string(.uiSessionComplete)
                        : summary.workoutName
                    ShareLink(
                        item: CompletionShareTransferable(pngData: renderedData),
                        preview: SharePreview(previewTitle, image: Image(uiImage: renderedImage))
                    ) {
                        HStack(spacing: Theme.space8) {
                            ShareIcon(color: Theme.accentDark, size: Theme.type18)
                                .accessibilityHidden(true)
                            Text(.uiCompletionShare)
                                .font(Theme.fontSans(Theme.typeBody, .bold))
                                .foregroundStyle(Theme.accentDark)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: Theme.buttonHeight)
                        .padding(.horizontal, Theme.cardInset)
                        .background(Theme.accent)
                        .clipShape(.capsule)
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityIdentifier("completion.share.confirm")
                }
            }
            .padding(Theme.cardInset)
            .background(Theme.bg)
        }
        .onAppear {
            renderCard()
        }
        .onChange(of: selectedStyle) { _, _ in
            renderCard()
        }
    }

    private func styleTitle(for style: CompletionShareStyle) -> String {
        switch style {
        case .muscles: locale.string(.uiCompletionMuscles)
        case .activity: locale.string(.uiCompletionActivity)
        case .stats: locale.string(.uiCompletionShareStyleStats)
        }
    }

    @MainActor
    private func renderCard() {
        let card = CompletionShareCardView(
            summary: summary,
            elapsedString: elapsedString,
            weightUnit: weightUnit,
            productBrand: productBrand,
            productDisplayName: productDisplayName,
            style: selectedStyle
        )
        .environment(\.locale, locale)
        .environment(\.colorScheme, .dark)

        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let image = renderer.uiImage {
            renderedImage = image
            renderedData = image.pngData() ?? Data()
        }
    }
}
