import Foundation

/// Runs PeePal with no network: launch with `-PeePalDemo` (the "PeePal Demo" scheme does).
/// Any email and password sign in, and everything is forgotten when the app closes.
final class DemoService: RestroomService {
    static var isOn: Bool { ProcessInfo.processInfo.arguments.contains("-PeePalDemo") }

    private(set) var account: Account? { didSet { handler?(account) } }
    private var handler: ((Account?) -> Void)?
    private var places: [Restroom]
    private var scores: [String: [Int]] = [:]
    private var mineRated: [String: Int] = [:]
    private var mineAdded: [String] = []
    private var mineReported: [ReportedRestroom] = []

    init() {
        places = StarterRestrooms.all.enumerated().map { index, place in
            var place = place
            place.documentID = "demo-\(index)"
            return place
        }
        places[1].name = "Copley Place Mall" // The real database also has a few names the starter list has since tidied
        // Invented ratings and one invented report, so every state can be seen
        for (index, given) in [0: [4, 5, 4], 2: [5, 5, 4, 4], 3: [2, 3], 4: [3, 4], 7: [3], 12: [5, 4]] where index < places.count {
            scores[places[index].id] = given
        }
        if let station = places.firstIndex(where: { $0.name == "South Station" }) {
            places[station].reportReasons = [ReportReason.hours.rawValue]
        }
        places.indices.forEach { refresh($0) }
    }

    private func refresh(_ index: Int) {
        let given = scores[places[index].id] ?? []
        places[index].ratingCount = given.count
        places[index].rating = given.isEmpty ? 0 : Double(given.reduce(0, +)) / Double(given.count)
    }

    private func index(of restroom: Restroom) throws -> Int {
        guard account != nil else { throw ServiceError.signedOut }
        guard let index = places.firstIndex(where: { $0.id == restroom.id }) else { throw ServiceError.notInDatabase }
        return index
    }

    func onAccountChange(_ handler: @escaping (Account?) -> Void) {
        self.handler = handler
        handler(account)
    }

    func signIn(email: String, password: String) async throws {
        account = Account(id: "demo", name: "Demo user", email: email)
    }

    func createAccount(name: String, email: String, password: String) async throws {
        account = Account(id: "demo", name: name, email: email)
    }

    func signOut() throws { account = nil }

    /// Like the real service, places only have a database id once someone is signed in
    func restrooms() async throws -> [Restroom] {
        guard account == nil else { return places }
        return places.enumerated().map { index, place in
            var place = place
            place.documentID = nil
            if index < StarterRestrooms.all.count { place.name = StarterRestrooms.all[index].name }
            return place
        }
    }

    func rate(_ restroom: Restroom, _ rating: Int) async throws {
        let index = try index(of: restroom)
        var given = scores[restroom.id] ?? []
        if let before = mineRated[restroom.id], let old = given.firstIndex(of: before) { given.remove(at: old) }
        given.append(rating)
        scores[restroom.id] = given
        mineRated[restroom.id] = rating
        refresh(index)
    }

    func report(_ restroom: Restroom, reason: String) async throws {
        places[try index(of: restroom)].reportReasons.append(reason)
        mineReported.removeAll { $0.id == restroom.id }
        mineReported.append(ReportedRestroom(id: restroom.id, name: restroom.name, reason: reason, status: .underReview))
    }

    func add(_ draft: RestroomDraft) async throws {
        guard account != nil else { throw ServiceError.signedOut }
        let id = "demo-\(places.count)"
        places.append(Restroom(
            documentID: id, name: draft.name, address: draft.address,
            latitude: draft.latitude, longitude: draft.longitude, hours: draft.hours, features: draft.features
        ))
        mineAdded.append(id)
    }

    func myRatings() async throws -> [RatedRestroom] {
        places.compactMap { place in mineRated[place.id].map { RatedRestroom(restroom: place, myRating: $0) } }
    }

    func myAdded() async throws -> [Restroom] { places.filter { mineAdded.contains($0.id) } }
    func myReports() async throws -> [ReportedRestroom] { mineReported }
}
