import Foundation

enum ServiceError: LocalizedError {
    case signedOut
    case notInDatabase
    case offline

    var errorDescription: String? {
        switch self {
        case .signedOut: return "Sign in first, then try again."
        case .notInDatabase: return "This restroom can't take ratings or reports yet."
        case .offline: return "You're offline."
        }
    }
}

/// Everything PeePal reads and writes. `FirebaseService` is the real one;
/// `DemoService` keeps it all on the device so the app can be tried and tested safely.
protocol RestroomService: AnyObject {
    var account: Account? { get }
    func onAccountChange(_ handler: @escaping (Account?) -> Void)

    func signIn(email: String, password: String) async throws
    func createAccount(name: String, email: String, password: String) async throws
    func signOut() throws

    func restrooms() async throws -> [Restroom]
    func rate(_ restroom: Restroom, _ rating: Int) async throws
    func report(_ restroom: Restroom, reason: String) async throws
    func add(_ draft: RestroomDraft) async throws

    func myRatings() async throws -> [RatedRestroom]
    func myAdded() async throws -> [Restroom]
    func myReports() async throws -> [ReportedRestroom]
}
