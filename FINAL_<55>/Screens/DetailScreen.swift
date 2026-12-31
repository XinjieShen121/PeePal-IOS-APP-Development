import MapKit
import SwiftUI

extension Restroom {
    /// Walking directions in Apple Maps
    func walkThere() {
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = name
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

struct DetailScreen: View {
    @EnvironmentObject private var model: AppModel
    let restroom: Restroom
    let rate: () -> Void
    let report: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(restroom.name).font(.titleLarge).foregroundColor(.ink).accessibilityAddTraits(.isHeader)
                    HoursLine(restroom: restroom, distance: model.distanceText(to: restroom))
                    Text(restroom.address).font(.text).foregroundColor(.inkSoft).textSelection(.enabled)
                }

                if !restroom.reportReasons.isEmpty { Notice(text: warning, isProblem: true) }

                Button(action: restroom.walkThere) { Label("Walk there", systemImage: "figure.walk") }
                    .buttonStyle(MainButtonStyle())
                    .accessibilityHint("Opens walking directions in Apple Maps")

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Feature.allCases.filter(restroom.features.contains)) { feature in
                        FeatureLabel(feature: feature)
                    }
                }

                Rectangle().fill(Color.rule).frame(height: 1)

                VStack(alignment: .leading, spacing: 12) {
                    if restroom.ratingCount > 0 {
                        HStack(spacing: 8) {
                            RatingLabel(rating: restroom.rating)
                            Text("from ^[\(restroom.ratingCount) rating](inflect: true)").font(.small).foregroundColor(.inkSoft)
                        }
                    } else {
                        Text("No ratings yet").font(.text).foregroundColor(.inkSoft)
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 12) { contributions }
                        VStack(spacing: 12) { contributions }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.panel)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private var contributions: some View {
        Button("Rate it", action: rate).buttonStyle(SecondButtonStyle())
        Button("Report a problem", action: report).buttonStyle(SecondButtonStyle())
    }

    private var warning: String {
        let reasons = Array(Set(restroom.reportReasons.map(ReportReason.label))).sorted()
        return "Someone reported a problem here: \(reasons.joined(separator: ", ").lowercased()). Check before you go."
    }
}

struct FeatureLabel: View {
    let feature: Feature
    @ScaledMetric(relativeTo: .body) private var iconWidth = 26

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: feature.symbol).font(.text).frame(width: iconWidth).accessibilityHidden(true)
            Text(feature.label).font(.text)
        }
        .foregroundColor(.ink)
        .accessibilityElement(children: .combine)
    }
}

/// A short form that says it is saving, says what went wrong, and only says "saved" once it is
struct ContributionForm<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let subtitle: String
    let action: String
    let done: String
    let canSend: Bool
    let send: () async throws -> Void
    @ViewBuilder let content: Content

    private enum Phase: Equatable { case editing, sending, failed(String), sent }
    @State private var phase = Phase.editing

    var body: some View {
        NavigationStack {
            Group {
                if phase == .sent {
                    VStack(spacing: 16) {
                        Image("logo").resizable().scaledToFit().frame(width: 120).accessibilityHidden(true)
                        Text(done).font(.titleSmall).foregroundColor(.ink).multilineTextAlignment(.center)
                        Button("Done") { dismiss() }.buttonStyle(MainButtonStyle()).padding(.top, 8)
                    }
                    .padding(20)
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(subtitle).font(.text).foregroundColor(.inkSoft)
                            content
                            if case .failed(let message) = phase { Notice(text: message, isProblem: true) }
                        }
                        .padding(20)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .safeAreaInset(edge: .bottom) {
                        Button(action: submit) {
                            if phase == .sending { ProgressView().tint(.ink) } else { Text(action) }
                        }
                        .buttonStyle(MainButtonStyle())
                        .disabled(!canSend || phase == .sending)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.page)
                    }
                }
            }
            .background(Color.page)
            .navigationTitle(phase == .sent ? "" : title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if phase != .sent {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                }
            }
        }
    }

    private func submit() {
        phase = .sending
        Task {
            do {
                try await send()
                phase = .sent
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch {
                phase = .failed("That didn't save. \(error.localizedDescription)")
            }
        }
    }
}

struct RateScreen: View {
    @EnvironmentObject private var model: AppModel
    let restroom: Restroom
    @State private var choice: RatingChoice?

    var body: some View {
        ContributionForm(
            title: "Rate it", subtitle: restroom.name, action: "Save rating", done: "Thanks, your rating is saved.",
            canSend: choice != nil,
            send: {
                guard let choice else { return }
                try await model.service.rate(restroom, choice.rawValue)
                await model.load()
            }
        ) {
            ForEach(RatingChoice.allCases) { option in
                ChoiceRow(title: "\(option.rawValue)  \(option.label)", isChosen: choice == option) { choice = option }
            }
        }
    }
}

struct ReportScreen: View {
    @EnvironmentObject private var model: AppModel
    let restroom: Restroom
    @State private var reason: ReportReason?

    var body: some View {
        ContributionForm(
            title: "Report a problem", subtitle: restroom.name, action: "Send report",
            done: "Thanks. Others will see a warning on this restroom.",
            canSend: reason != nil,
            send: {
                guard let reason else { return }
                try await model.service.report(restroom, reason: reason.rawValue)
                await model.load()
            }
        ) {
            ForEach(ReportReason.allCases) { option in
                ChoiceRow(title: option.label, isChosen: reason == option) { reason = option }
            }
        }
    }
}
