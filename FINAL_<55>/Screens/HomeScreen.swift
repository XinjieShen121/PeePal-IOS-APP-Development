import SwiftUI

/// The map, with the nearest restrooms always in the panel below it
struct HomeScreen: View {
    @EnvironmentObject private var model: AppModel

    enum Cover: String, Identifiable {
        case add, account, rate, report
        var id: String { rawValue }
    }

    static let small = PresentationDetent.height(150)
    static let half = PresentationDetent.fraction(0.5)

    @State private var detent = HomeScreen.half
    @State private var cover: Cover?
    @State private var recenter = 0
    @State private var showBoston = 0

    var body: some View {
        GeometryReader { screen in
            RestroomMap(
                restrooms: model.shown,
                selectedID: $model.selectedID,
                location: model.location,
                startsAtLocation: !model.isOutsideCoverage,
                recenter: recenter,
                showBoston: showBoston,
                panelHeight: detent == Self.small ? 150 : screen.size.height * 0.5
            )
            .ignoresSafeArea()
            .overlay(alignment: .top) { buttons }
        }
        .sheet(isPresented: .constant(true)) {
            panel
                .presentationDetents([Self.small, Self.half, .large], selection: $detent)
                .presentationBackgroundInteraction(.enabled(upThrough: Self.half))
                .presentationDragIndicator(.visible)
                .panelBackground()
                .interactiveDismissDisabled()
        }
        .task(id: model.isWelcoming) { model.startLocation() }
        .onChange(of: model.selectedID) { id in
            if id != nil, detent == Self.small { detent = Self.half }
        }
    }

    private var buttons: some View {
        HStack(alignment: .top) {
            MapButton(symbol: "person.fill", label: "Profile") { cover = .account }
            Spacer()
            VStack(spacing: 12) {
                MapButton(symbol: "location.fill", label: "Show my location") {
                    if model.location == nil { model.startLocation() }
                    model.selectedID = nil
                    recenter += 1
                }
                MapButton(symbol: "plus", label: "Add a restroom") { cover = .add }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var panel: some View {
        NavigationStack(path: path) {
            NearestList(showBoston: { showBoston += 1; detent = Self.half })
                .navigationDestination(for: String.self) { id in
                    if let place = model.restrooms.first(where: { $0.id == id }) {
                        DetailScreen(restroom: place, rate: { cover = .rate }, report: { cover = .report })
                    }
                }
        }
        .tint(.ink)
        .sheet(item: $cover) { cover in
            Group {
                switch cover {
                case .add: AddFlow()
                case .account: AccountScreen()
                // These live here, not on the details page, because signing in reloads that page
                case .rate:
                    SignedIn(reason: "Sign in to rate this restroom.") {
                        if let place = model.selected { RateScreen(restroom: place) } else { NotFoundScreen() }
                    }
                case .report:
                    SignedIn(reason: "Sign in to report a problem.") {
                        if let place = model.selected { ReportScreen(restroom: place) } else { NotFoundScreen() }
                    }
                }
            }
            .tint(.ink)
        }
    }

    /// Picking a pin and picking a row open the same details
    private var path: Binding<[String]> {
        Binding(
            get: { model.selectedID.map { [$0] } ?? [] },
            set: { model.selectedID = $0.last }
        )
    }
}

/// The starter list can hold a place that the database doesn't
private struct NotFoundScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if model.loading == .loading || model.restrooms.allSatisfy({ $0.documentID == nil }) {
                ProgressView().frame(maxWidth: .infinity)
            } else {
                Text("This restroom isn't in the database yet").font(.titleSmall).foregroundColor(.ink)
                Text("Add it first, then you can rate it or report a problem.").font(.text).foregroundColor(.inkSoft)
            }
            Button("Back to the map") { dismiss() }.buttonStyle(MainButtonStyle())
        }
        .padding(20)
        .frame(maxHeight: .infinity)
        .background(Color.page)
    }
}

private struct MapButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.ink)
                .frame(width: 48, height: 48)
                .floatingCircle()
        }
        .accessibilityLabel(label)
    }
}

struct NearestList: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.openURL) private var openURL
    let showBoston: () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if let best = model.bestNow {
                    BestNowCard(restroom: best).padding(.horizontal, 16).padding(.bottom, 20)
                }
                Text(title).font(.titleSmall).foregroundColor(.ink)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.horizontal, 20)
                searchField.padding(.horizontal, 20).padding(.top, 10)
                filters.padding(.top, 6)
                notices.padding(.horizontal, 20)

                if model.loading == .loading && model.restrooms.isEmpty {
                    ProgressView("Finding restrooms").frame(maxWidth: .infinity).padding(.top, 32)
                } else if rows.isEmpty {
                    empty
                } else {
                    ForEach(rows) { place in
                        Button { model.selectedID = place.id } label: { RestroomRow(restroom: place) }
                            .buttonStyle(.plain)
                        Rectangle().fill(Color.rule).frame(height: 1).padding(.leading, 20)
                    }
                }
            }
            .padding(.top, 24)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        .background(Color.panel)
        .toolbar(.hidden, for: .navigationBar)
    }

    /// The card at the top already shows the best pick
    private var rows: [Restroom] {
        let best = model.bestNow?.id
        return model.shown.filter { $0.id != best }
    }

    private var title: String {
        model.location == nil || model.isOutsideCoverage ? "Boston restrooms" : model.bestNow == nil ? "Nearest restrooms" : "More nearby"
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(.inkSoft)
            TextField("Name or street", text: $model.search, prompt: Text("Name or street").foregroundColor(.inkSoft))
                .font(.text).foregroundColor(.ink)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !model.search.isEmpty {
                Button { model.search = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundColor(.inkSoft).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14)
        .frame(minHeight: 46)
        .background(Color.tint, in: RoundedRectangle(cornerRadius: 12))
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "Open now", isOn: $model.openNow)
                FilterChip(title: "Accessible", isOn: $model.accessible)
                FilterChip(title: "No passcode", isOn: $model.noPasscode)
                FilterChip(title: "Tampons", isOn: $model.tampons)
            }
            .padding(.horizontal, 20)
        }
    }

    @ViewBuilder private var notices: some View {
        if case .failed(let message) = model.loading {
            VStack(alignment: .leading, spacing: 4) {
                Notice(text: message, isProblem: true)
                Button("Try again") { Task { await model.load() } }.buttonStyle(TextButtonStyle())
            }
            .padding(.top, 8)
        }
        if model.locationIsOff {
            VStack(alignment: .leading, spacing: 4) {
                Notice(text: "Location is off, so these are in A to Z order. Turn it on to see the nearest first.")
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(TextButtonStyle())
            }
            .padding(.top, 8)
        } else if model.isOutsideCoverage {
            VStack(alignment: .leading, spacing: 4) {
                Notice(text: "PeePal only covers Boston for now, and you're a long way from it.")
                Button("Show Boston on the map", action: showBoston).buttonStyle(TextButtonStyle())
            }
            .padding(.top, 8)
        }
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(model.isFiltering ? "No restrooms match" : "No restrooms here yet").font(.rowTitle).foregroundColor(.ink)
            if model.isFiltering {
                Button("Clear search and filters") { model.clearFilters() }.buttonStyle(SecondButtonStyle())
            }
        }
        .padding(20)
    }
}

/// The nearest open restroom, one tap from walking directions
private struct BestNowCard: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dynamicTypeSize) private var textSize
    let restroom: Restroom

    var body: some View {
        // At the largest text sizes the button goes underneath, so neither has to squeeze
        let isLarge = textSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Button { model.selectedID = restroom.id } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Best pick right now").font(.small)
                    Text(restroom.name).font(.rowTitle).lineLimit(isLarge ? nil : 2)
                    Text([model.distanceText(to: restroom), restroom.openingHours?.status().text].compactMap { $0 }.joined(separator: "\n")).font(.small)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows details")

            Button(action: restroom.walkThere) {
                Label("Walk", systemImage: "figure.walk")
                    .font(.rowTitle)
                    .foregroundColor(.brand)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 8)
                    .frame(maxWidth: isLarge ? .infinity : nil, minHeight: 50)
                    .fixedSize(horizontal: !isLarge, vertical: false)
                    .background(Color.onBrand, in: Capsule())
            }
            .accessibilityHint("Opens walking directions in Apple Maps")
        }
        .foregroundColor(.onBrand)
        .padding(16)
        .background(Color.brand, in: RoundedRectangle(cornerRadius: 22))
    }
}

struct RestroomRow: View {
    @EnvironmentObject private var model: AppModel
    let restroom: Restroom

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(restroom.name).font(.rowTitle).foregroundColor(.ink).frame(maxWidth: .infinity, alignment: .leading)
                if restroom.ratingCount > 0 { RatingLabel(rating: restroom.rating) }
            }
            HoursLine(restroom: restroom, distance: model.distanceText(to: restroom))
            if !details.isEmpty {
                Text(details).font(.small).foregroundColor(.inkSoft)
            }
            if !restroom.reportReasons.isEmpty {
                Label("Problem reported", systemImage: "exclamationmark.triangle.fill").font(.smallBold).foregroundColor(.alert)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private var details: String { restroom.features.compactMap(\.shortLabel).joined(separator: ", ") }
}

struct RatingLabel: View {
    let rating: Double

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill").font(.caption)
            Text(String(format: "%.1f", rating)).font(.smallBold)
        }
        .foregroundColor(.ink)
        .accessibilityElement()
        .accessibilityLabel(String(format: "Rated %.1f out of 5", rating))
    }
}

/// "0.3 mi away   Open until 9 PM"
struct HoursLine: View {
    let restroom: Restroom
    let distance: String?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { parts }
            VStack(alignment: .leading, spacing: 2) { parts }
        }
        .font(.small)
    }

    @ViewBuilder private var parts: some View {
        if let distance { Text(distance).foregroundColor(.ink) }
        if let status = restroom.openingHours?.status() {
            Text(status.text).foregroundColor(status.isOpen ? .openGreen : .alert)
        } else {
            Text(restroom.hours == OpeningHours.unknown ? "Hours not known" : restroom.hours).foregroundColor(.inkSoft)
        }
    }
}
