import FirebaseAuth
import FirebaseFirestore
import Foundation

/// The team's Firebase project. Collections and field names are unchanged from the first version.
final class FirebaseService: RestroomService {
    private let db = Firestore.firestore()
    private var accountHandler: ((Account?) -> Void)?
    private var toilets: CollectionReference { db.collection("toilets") }

    // MARK: Account

    var account: Account? { Auth.auth().currentUser.map(Self.account) }

    func onAccountChange(_ handler: @escaping (Account?) -> Void) {
        accountHandler = handler
        _ = Auth.auth().addStateDidChangeListener { _, user in handler(user.map(Self.account)) }
    }

    private static func account(_ user: User) -> Account {
        Account(id: user.uid, name: user.displayName ?? "", email: user.email ?? "")
    }

    func signIn(email: String, password: String) async throws {
        _ = try await Auth.auth().signIn(withEmail: email, password: password)
    }

    func createAccount(name: String, email: String, password: String) async throws {
        let user = try await Auth.auth().createUser(withEmail: email, password: password).user
        let change = user.createProfileChangeRequest()
        change.displayName = name
        try await change.commitChanges()
        accountHandler?(account) // Firebase announced the account before it had a name
        try await db.collection("users").document(user.uid).setData(["name": name, "email": email])
    }

    func signOut() throws { try Auth.auth().signOut() }

    private func mine(_ collection: String) throws -> CollectionReference {
        guard let user = Auth.auth().currentUser else { throw ServiceError.signedOut }
        return db.collection("users").document(user.uid).collection(collection)
    }

    // MARK: Restrooms

    func restrooms() async throws -> [Restroom] {
        // The database only answers signed-in people; everyone else gets the starter list
        guard account != nil else { return StarterRestrooms.all }
        let found = try await toilets.getDocuments()
        // With no connection and nothing saved, Firestore answers with an empty list instead of an error
        if found.isEmpty, found.metadata.isFromCache { throw ServiceError.offline }
        return found.documents.compactMap { Self.restroom($0.documentID, $0.data()) }
    }

    private static func restroom(_ id: String, _ data: [String: Any]) -> Restroom? {
        guard let name = data["name"] as? String, let point = data["location"] as? GeoPoint else { return nil }
        let reports = data["reports"] as? [[String: Any]] ?? []
        return Restroom(
            documentID: id,
            name: name,
            address: data["address"] as? String ?? "",
            latitude: point.latitude,
            longitude: point.longitude,
            hours: data["openingHours"] as? String ?? OpeningHours.unknown,
            features: (data["type"] as? [String] ?? []).compactMap(Feature.init),
            rating: (data["rating"] as? NSNumber)?.doubleValue ?? 0,
            ratingCount: (data["reviews"] as? [[String: Any]])?.count ?? 0,
            reportReasons: reports.compactMap { $0["reportReason"] as? String }
        )
    }

    /// Saves the rating and the new average together, so two people rating at once can't undo each other.
    func rate(_ restroom: Restroom, _ rating: Int) async throws {
        guard let user = Auth.auth().currentUser else { throw ServiceError.signedOut }
        guard let id = restroom.documentID else { throw ServiceError.notInDatabase }
        let place = toilets.document(id)
        let mine = try mine("reviewedToilets").document(id)
        let author = user.displayName ?? "Anonymous"

        _ = try await db.runTransaction { transaction, errorPointer in
            do {
                let saved = try transaction.getDocument(place)
                let before = try transaction.getDocument(mine).data()?["rating"] as? Int
                var reviews = saved.data()?["reviews"] as? [[String: Any]] ?? []
                if let before,
                   let old = reviews.firstIndex(where: { $0["name"] as? String == author && $0["rating"] as? Int == before }) {
                    reviews.remove(at: old)
                }
                reviews.append(["name": author, "rating": rating])
                let scores = reviews.compactMap { ($0["rating"] as? NSNumber)?.doubleValue }
                transaction.updateData(["reviews": reviews, "rating": scores.reduce(0, +) / Double(scores.count)], forDocument: place)
                transaction.setData([
                    "toiletName": restroom.name,
                    "rating": rating,
                    "address": restroom.address,
                    "latitude": restroom.latitude,
                    "longitude": restroom.longitude,
                    "type": restroom.features.map(\.rawValue)
                ], forDocument: mine)
            } catch {
                errorPointer?.pointee = error as NSError
            }
            return nil
        }
    }

    func report(_ restroom: Restroom, reason: String) async throws {
        guard let user = Auth.auth().currentUser else { throw ServiceError.signedOut }
        guard let id = restroom.documentID else { throw ServiceError.notInDatabase }
        let now = Timestamp(date: Date())
        let batch = db.batch()
        batch.setData([
            "toiletID": id, "toiletName": restroom.name, "reportReason": reason,
            "reportedBy": user.uid, "timestamp": now
        ], forDocument: db.collection("reports").document())
        batch.setData([
            "toiletName": restroom.name, "reportReason": reason, "timestamp": now
        ], forDocument: try mine("reportedToilets").document(id))
        batch.updateData([
            "reports": FieldValue.arrayUnion([["reportedBy": user.uid, "reportReason": reason, "timestamp": now] as [String: Any]])
        ], forDocument: toilets.document(id))
        try await batch.commit()
    }

    func add(_ draft: RestroomDraft) async throws {
        let place = toilets.document()
        var data: [String: Any] = [
            "name": draft.name,
            "address": draft.address,
            "location": GeoPoint(latitude: draft.latitude, longitude: draft.longitude),
            "openingHours": draft.hours,
            "type": draft.features.map(\.rawValue),
            "rating": 0.0
        ]
        let batch = db.batch()
        batch.setData(data, forDocument: try mine("addedToilets").document(place.documentID))
        data["reviews"] = [[String: Any]]()
        batch.setData(data, forDocument: place)
        try await batch.commit()
    }

    // MARK: Contributions

    func myRatings() async throws -> [RatedRestroom] {
        var rated: [RatedRestroom] = []
        for document in try await mine("reviewedToilets").getDocuments().documents {
            guard let rating = (document.data()["rating"] as? NSNumber)?.intValue,
                  let data = try await toilets.document(document.documentID).getDocument().data(),
                  let restroom = Self.restroom(document.documentID, data) else { continue }
            rated.append(RatedRestroom(restroom: restroom, myRating: rating))
        }
        return rated
    }

    func myAdded() async throws -> [Restroom] {
        try await mine("addedToilets").getDocuments().documents.compactMap { Self.restroom($0.documentID, $0.data()) }
    }

    func myReports() async throws -> [ReportedRestroom] {
        var reports: [ReportedRestroom] = []
        for document in try await mine("reportedToilets").getDocuments().documents {
            let exists = try await toilets.document(document.documentID).getDocument().exists
            reports.append(ReportedRestroom(
                id: document.documentID,
                name: document.data()["toiletName"] as? String ?? "Restroom",
                reason: document.data()["reportReason"] as? String ?? "",
                status: exists ? .underReview : .removed
            ))
        }
        return reports
    }
}
