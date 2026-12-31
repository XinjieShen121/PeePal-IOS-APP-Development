import CoreLocation
import Foundation

/// Something a person needs to know before walking over. Raw values are what Firestore stores.
enum Feature: String, CaseIterable, Identifiable {
    case open = "Public"
    case accessible = "Accessible"
    case tampons = "Tampon"
    case passcode = "Password"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .open: return "Open to the public"
        case .accessible: return "Wheelchair accessible"
        case .tampons: return "Tampons available"
        case .passcode: return "Needs a passcode"
        }
    }

    /// Short enough for a list row. `nil` where the row would only state the obvious.
    var shortLabel: String? {
        switch self {
        case .open: return nil
        case .accessible: return "Accessible"
        case .tampons: return "Tampons"
        case .passcode: return "Passcode"
        }
    }

    var symbol: String {
        switch self {
        case .open: return "person.2.fill"
        case .accessible: return "figure.roll"
        case .tampons: return "cross.case.fill"
        case .passcode: return "key.fill"
        }
    }
}

struct Restroom: Identifiable, Equatable {
    /// The Firestore document id, or `nil` for the built-in starter list.
    var documentID: String?
    var name: String
    var address: String
    var latitude: Double
    var longitude: Double
    var hours: String
    var features: [Feature]
    var rating: Double = 0
    var ratingCount: Int = 0
    var reportReasons: [String] = []

    var id: String { documentID ?? "\(name)|\(address)" }
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
    var openingHours: OpeningHours? { OpeningHours(hours) }

    func distance(from location: CLLocation) -> CLLocationDistance {
        location.distance(from: CLLocation(latitude: latitude, longitude: longitude))
    }

    /// Finds this place in another list. The starter list tidied some names and corrected one position,
    /// so the street address decides when the name differs.
    func samePlace(in others: [Restroom]) -> Restroom? {
        let spot = CLLocation(latitude: latitude, longitude: longitude)
        func nearest(_ matches: [Restroom]) -> Restroom? { matches.min { $0.distance(from: spot) < $1.distance(from: spot) } }
        return nearest(others.filter { $0.name == name }) ?? nearest(others.filter { !street.isEmpty && $0.street == street })
    }

    /// "700 boylston st"
    private var street: String { address.prefix { $0 != "," }.trimmingCharacters(in: .whitespaces).lowercased() }
}

/// A restroom someone has not saved yet.
struct RestroomDraft {
    var name: String
    var address: String
    var latitude: Double
    var longitude: Double
    var hours: String
    var features: [Feature]
}

struct RatedRestroom: Identifiable {
    var restroom: Restroom
    var myRating: Int
    var id: String { restroom.id }
}

struct ReportedRestroom: Identifiable {
    enum Status: String {
        case underReview = "Under review"
        case removed = "Removed from PeePal"
    }

    var id: String
    var name: String
    var reason: String
    var status: Status
}

struct Account: Equatable {
    var id: String
    var name: String
    var email: String
}

enum RatingChoice: Int, CaseIterable, Identifiable {
    case great = 5, good = 4, acceptable = 3, poor = 2, unacceptable = 1

    var id: Int { rawValue }
    var label: String {
        switch self {
        case .great: return "Great facilities"
        case .good: return "Good"
        case .acceptable: return "Acceptable"
        case .poor: return "Unclean or poor facilities"
        case .unacceptable: return "Unacceptable"
        }
    }
}

enum ReportReason: String, CaseIterable, Identifiable {
    // Raw values match the reports already in Firestore
    case closed = "permanently closed"
    case notPublic = "not a public toilet"
    case hours = "opening hours incorrect"
    case other = "other info is incorrect"

    var id: String { rawValue }
    var label: String {
        switch self {
        case .closed: return "Permanently closed"
        case .notPublic: return "Not open to the public"
        case .hours: return "Opening hours are wrong"
        case .other: return "Something else is wrong"
        }
    }

    static func label(for stored: String) -> String {
        ReportReason(rawValue: stored)?.label ?? stored
    }
}
