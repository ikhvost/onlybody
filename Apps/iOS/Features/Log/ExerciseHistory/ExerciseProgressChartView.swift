import Charts
import SwiftUI

struct ExerciseProgressChartView: View {
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.locale) private var locale
    let summary: ExerciseProgressSummary
    @Binding var selectedMetric: ExerciseProgressMetric
    let chartValue: (ExerciseProgressPoint) -> Double

    private var yDomain: ClosedRange<Double> {
        let values = summary.points.map(chartValue)
        guard let minValue = values.min(), let maxValue = values.max() else { return 0...10 }
        if !selectedMetric.isWeightMetric {
            let minInt = Int(floor(minValue))
            let maxInt = Int(ceil(maxValue))
            if minInt == maxInt {
                return max(0, Double(minInt - 1))...Double(maxInt + 1)
            }
            let pad = max(0.35, Double(maxInt - minInt) * 0.12)
            return max(0, Double(minInt) - pad)...(Double(maxInt) + pad)
        }
        if abs(maxValue - minValue) < 0.001 {
            let padding = max(1, maxValue * 0.1)
            return max(0, minValue - padding)...(maxValue + padding)
        }
        let padding = (maxValue - minValue) * 0.12
        return max(0, minValue - padding)...(maxValue + padding)
    }

    private var integerYAxisValues: [Double] {
        let values = summary.points.map(chartValue)
        guard let minValue = values.min(), let maxValue = values.max() else { return [0, 5, 10] }
        let minInt = Int(floor(minValue))
        let maxInt = Int(ceil(maxValue))
        if minInt == maxInt {
            let low = max(0, minInt - 1)
            return Array(Set([low, minInt, maxInt + 1])).sorted().map(Double.init)
        }
        let step = max(1, Int(ceil(Double(maxInt - minInt) / 4.0)))
        var ticks = Array(stride(from: minInt, through: maxInt, by: step))
        if ticks.last != maxInt {
            ticks.append(maxInt)
        }
        return ticks.map(Double.init)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.space14) {
            VStack(alignment: .leading, spacing: Theme.space10) {
                MonoLabel(text: locale.string(.uiProgressTrend), size: Theme.typeMeta, color: Theme.text2, tracking: 0.8)

                HStack(spacing: Theme.space8) {
                    ForEach(summary.availableMetrics, id: \.self) { metric in
                        let isSelected = selectedMetric == metric
                        Button {
                            selectedMetric = metric
                        } label: {
                            HStack(spacing: Theme.space4) {
                                if isSelected && differentiateWithoutColor {
                                    CheckIcon(color: Theme.accentDark, size: Theme.type11)
                                        .accessibilityHidden(true)
                                }
                                Text(metricTitle(metric))
                                    .font(Theme.fontMono(Theme.type12, isSelected ? .bold : .regular))
                                    .foregroundStyle(isSelected ? Theme.accentDark : Theme.text2)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .frame(maxWidth: .infinity, minHeight: Theme.touchSize)
                            .padding(.horizontal, Theme.space10)
                            .background(
                                isSelected ? Theme.accent : Theme.surface2,
                                in: .rect(cornerRadius: Theme.chipCornerRadius)
                            )
                        }
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .buttonStyle(PressableButtonStyle(animates: false))
                        .accessibilityIdentifier("exerciseHistory.metric.\(metric.rawValue)")
                    }
                }
            }

            Chart(summary.points) { point in
                let displayValue = chartValue(point)

                AreaMark(
                    x: .value("Date", point.date),
                    yStart: .value("Base", yDomain.lowerBound),
                    yEnd: .value("Value", displayValue)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.accent.opacity(0.22), Theme.accent.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Value", displayValue)
                )
                .interpolationMethod(.linear)
                .foregroundStyle(Theme.accent)
                .lineStyle(StrokeStyle(lineWidth: 2))

                PointMark(
                    x: .value("Date", point.date),
                    y: .value("Value", displayValue)
                )
                .foregroundStyle(Theme.accent)
                .symbolSize(36)
            }
            .chartYScale(domain: yDomain)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: Theme.dividerThickness))
                        .foregroundStyle(Theme.border)
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                        .font(Theme.fontMono(Theme.type11))
                        .foregroundStyle(Theme.text3)
                }
            }
            .chartYAxis {
                if selectedMetric.isWeightMetric {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: Theme.dividerThickness))
                            .foregroundStyle(Theme.border)
                        AxisValueLabel()
                            .font(Theme.fontMono(Theme.type11))
                            .foregroundStyle(Theme.text3)
                    }
                } else {
                    AxisMarks(position: .leading, values: integerYAxisValues) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: Theme.dividerThickness))
                            .foregroundStyle(Theme.border)
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(Int(number.rounded()), format: .number)
                                    .font(Theme.fontMono(Theme.type11))
                                    .foregroundStyle(Theme.text3)
                            }
                        }
                    }
                }
            }
            .frame(height: Theme.progressChartHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                locale.string(.uiProgressChartAccessibility(metricTitle(selectedMetric), summary.points.count))
            )
        }
        .padding(Theme.cardInset)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.border, lineWidth: Theme.dividerThickness)
        }
        .accessibilityIdentifier("exerciseHistory.chart")
    }

    private func metricTitle(_ metric: ExerciseProgressMetric) -> String {
        switch metric {
        case .maxWeight: locale.string(.uiCompletionRecordMaxWeight)
        case .estimatedOneRepMax: locale.string(.uiProgressEstimatedOneRepMax)
        case .maxSetReps: locale.string(.uiProgressBestSet)
        case .totalReps: locale.string(.uiProgressBestSession)
        }
    }
}
