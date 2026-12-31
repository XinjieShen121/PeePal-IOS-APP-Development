import CoreLocation
import SwiftUI

@MainActor
final class AppModel: NSObject, ObservableObject {
    enum Loading: Equatable { case loading, ready, failed(String) }

    /// The running app's model, for the Siri shortcut
    static weak var current: AppModel?

    let service: RestroomService

    @Published private(set) var restrooms: [Restroom] = []
    @Published private(set) var loading = Loading.loading
    @Published private(set) var account: Account?
    @Published private(set) var location: CLLocation?
    @Published private(set) var locationIsOff = false

    @Published var search = ""
    @Published var openNow = false
    @Published var accessible = false
    @Published var tampons = false
    @Published var noPasscode = false

    /// The restroom whose details are showing, on the map and in the panel
    @Published var selectedID: Restroom.ID?

    /// True while the logo is still in front of the map
    @Published private(set) var isWelcoming = true

    private var isWaitingToShowBest = false
    private let locationManager = CLLocationManager()

    init(service: RestroomService) {
        self.service = service
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        locationManager.distanceFilter = 25
        service.onAccountChange { [weak self] account in
            Task { @MainActor in
                self?.account = account
                await self?.load()
            }
        }
    }

    var selected: Restroom? { restrooms.first { $0.id == selectedID } }
    var isFiltering: Bool { !search.isEmpty || openNow || accessible || tampons || noPasscode }

    /// Matches the search and filters, nearest first once the location is known
    var shown: [Restroom] {
        let now = Date()
        let matches = restrooms.filter { place in
            (search.isEmpty || place.name.localizedCaseInsensitiveContains(search) || place.address.localizedCaseInsensitiveContains(search))
                && (!openNow || place.openingHours?.status(at: now).isOpen == true)
                && (!accessible || place.features.contains(.accessible))
                && (!tampons || place.features.contains(.tampons))
                && (!noPasscode || !place.features.contains(.passcode))
        }
        guard let location else { return matches.sorted { $0.name.localizedCompare($1.name) == .orderedAscending } }
        return matches.sorted { $0.distance(from: location) < $1.distance(from: location) }
    }

    /// The answer for someone in a hurry: the closest place that is open, takes no passcode
    /// and has no reported problem. Falls back to the closest open one.
    var bestNow: Restroom? {
        guard !isFiltering, let location, !isOutsideCoverage else { return nil }
        let open = restrooms.filter { $0.openingHours?.status().isOpen == true }
            .sorted { $0.distance(from: location) < $1.distance(from: location) }
        return open.first { !$0.features.contains(.passcode) && $0.reportReasons.isEmpty } ?? open.first
    }

    func endWelcome() {
        if isWelcoming { isWelcoming = false }
    }

    /// Opens the best pick now, or as soon as the location is known. Used by the Siri shortcut.
    func showBestNow() {
        endWelcome()
        clearFilters()
        selectedID = bestNow?.id
        isWaitingToShowBest = location == nil || restrooms.isEmpty
    }

    /// Finishes `showBestNow` once, unless someone has started looking for themselves meanwhile
    private func finishShowingBest() {
        guard isWaitingToShowBest, location != nil, !restrooms.isEmpty else { return }
        isWaitingToShowBest = false
        if !isFiltering, selectedID == nil { selectedID = bestNow?.id }
    }

    /// Opens a place from one of someone's own lists
    func show(_ restroom: Restroom) {
        clearFilters()
        selectedID = restroom.id
    }

    /// True when even the closest restroom is too far to be useful
    var isOutsideCoverage: Bool {
        guard let location, let nearest = restrooms.map({ $0.distance(from: location) }).min() else { return false }
        return nearest > 50_000
    }

    func distanceText(to restroom: Restroom) -> String? {
        guard let location else { return nil }
        let meters = restroom.distance(from: location)
        let usesMiles = Locale.current.measurementSystem != .metric
        if usesMiles {
            let miles = meters / 1609.344
            return miles < 0.1 ? "Under 0.1 mi away" : miles < 10 ? String(format: "%.1f mi away", miles) : "\(Int(miles).formatted()) mi away"
        }
        return meters < 950 ? "\(max(10, Int(meters / 10) * 10)) m away" : String(format: "%.1f km away", meters / 1000)
    }

    func clearFilters() {
        search = ""
        openNow = false
        accessible = false
        tampons = false
        noPasscode = false
    }

    func load() async {
        if restrooms.isEmpty { loading = .loading }
        do {
            let before = selected
            let latest = try await service.restrooms()
            restrooms = latest
            loading = .ready
            finishShowingBest()
            // Signing in swaps the starter list for the database, so find the same place again
            if let before, selected == nil {
                selectedID = before.samePlace(in: latest)?.id
            }
        } catch {
            if restrooms.isEmpty { restrooms = StarterRestrooms.all }
            loading = .failed("Couldn't get the latest restrooms. Showing the last ones we have.")
        }
    }

    func startLocation() {
        switch locationManager.authorizationStatus {
        case .notDetermined: if !isWelcoming { locationManager.requestWhenInUseAuthorization() } // Ask once the map is in view
        case .denied, .restricted: locationIsOff = true
        default:
            locationIsOff = false
            locationManager.startUpdatingLocation()
        }
    }
}

extension AppModel: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            if manager.authorizationStatus != .notDetermined { startLocation() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        Task { @MainActor in
            location = locations.last
            finishShowingBest()
        }
    }

    // Keeps the last known location; the list still works without one
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
