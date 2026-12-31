import CoreLocation
import MapKit
import SwiftUI

struct AddFlow: View {
    var body: some View {
        SignedIn(reason: "Sign in to add a restroom.") { AddScreen() }
    }
}

struct AddScreen: View {
    @EnvironmentObject private var model: AppModel

    enum Hours: String, CaseIterable, Identifiable {
        case unknown = "Not sure", allDay = "24 hours", set = "Set hours"
        var id: String { rawValue }
    }

    @State private var name = ""
    @State private var address = ""
    @State private var hasEditedAddress = false
    @State private var center: CLLocationCoordinate2D?
    @State private var hours = Hours.unknown
    @State private var opens = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var closes = Calendar.current.date(bySettingHour: 17, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var features: Set<Feature> = [.open]

    private var start: CLLocationCoordinate2D { model.location?.coordinate ?? RestroomMap.boston.center }

    var body: some View {
        ContributionForm(
            title: "Add a restroom", subtitle: "Move the map until the pin is on the entrance.", action: "Add restroom",
            done: "Thanks, it's on the map.",
            canSend: !name.trimmed.isEmpty && !address.trimmed.isEmpty && (hours != .set || opens != closes),
            send: save
        ) {
            PinPicker(start: start) { center in
                self.center = center
                lookUp(center)
            }
            .frame(height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.rule, lineWidth: 1))

            LabelledField(label: "Address") {
                TextField("Address", text: Binding(get: { address }, set: { address = $0; hasEditedAddress = !$0.isEmpty }), prompt: Text("Street and city").foregroundColor(.inkSoft))
                    .textContentType(.fullStreetAddress)
            }
            LabelledField(label: "Name") {
                TextField("Name", text: $name, prompt: Text("Like \u{201C}Copley Place, level 2\u{201D}").foregroundColor(.inkSoft))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Hours").font(.smallBold).foregroundColor(.ink)
                Picker("Hours", selection: $hours) { ForEach(Hours.allCases) { Text($0.rawValue).tag($0) } }
                    .pickerStyle(.segmented)
                if hours == .set {
                    DatePicker("Opens", selection: $opens, displayedComponents: .hourAndMinute).font(.text).foregroundColor(.ink)
                    DatePicker("Closes", selection: $closes, displayedComponents: .hourAndMinute).font(.text).foregroundColor(.ink)
                }
            }
            .padding(.top, 4)

            VStack(alignment: .leading, spacing: 4) {
                Text("What should people know?").font(.smallBold).foregroundColor(.ink)
                ForEach(Feature.allCases) { feature in
                    Toggle(isOn: Binding(
                        get: { features.contains(feature) },
                        set: { if $0 { features.insert(feature) } else { features.remove(feature) } }
                    )) {
                        FeatureLabel(feature: feature)
                    }
                    .tint(.openGreen)
                    .frame(minHeight: 48)
                }
            }
            .padding(.top, 4)
        }
    }

    /// Fills in the address under the pin, unless someone has typed their own
    private func lookUp(_ center: CLLocationCoordinate2D) {
        guard !hasEditedAddress else { return }
        Task {
            let place = try? await CLGeocoder().reverseGeocodeLocation(CLLocation(latitude: center.latitude, longitude: center.longitude)).first
            guard let place, !hasEditedAddress, self.center?.latitude == center.latitude else { return }
            let street = [place.subThoroughfare, place.thoroughfare].compactMap { $0 }.joined(separator: " ")
            let region = [place.administrativeArea, place.postalCode].compactMap { $0 }.joined(separator: " ")
            address = [street, place.locality ?? "", region].filter { !$0.isEmpty }.joined(separator: ", ")
        }
    }

    private func save() async throws {
        let spot = center ?? start
        let text: String
        switch hours {
        case .unknown: text = OpeningHours.unknown
        case .allDay: text = OpeningHours.allDay
        case .set: text = OpeningHours.stored(opens: opens, closes: closes)
        }
        try await model.service.add(RestroomDraft(
            name: name.trimmed, address: address.trimmed, latitude: spot.latitude, longitude: spot.longitude,
            hours: text, features: Feature.allCases.filter(features.contains)
        ))
        await model.load()
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

/// A map that moves under a fixed pin, so nobody has to know a latitude
private struct PinPicker: View {
    let start: CLLocationCoordinate2D
    let moved: (CLLocationCoordinate2D) -> Void

    var body: some View {
        ZStack {
            PickerMap(start: start, moved: moved)
            Image(systemName: "mappin")
                .font(.system(size: 38, weight: .bold))
                .foregroundColor(.alert)
                .offset(y: -19) // The tip marks the spot
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Map. The pin marks the middle.")
    }

    private struct PickerMap: UIViewRepresentable {
        let start: CLLocationCoordinate2D
        let moved: (CLLocationCoordinate2D) -> Void

        func makeUIView(context: Context) -> MKMapView {
            let map = MKMapView()
            map.delegate = context.coordinator
            map.showsUserLocation = true
            map.isPitchEnabled = false
            map.isRotateEnabled = false
            map.setRegion(.init(center: start, latitudinalMeters: 250, longitudinalMeters: 250), animated: false)
            return map
        }

        func updateUIView(_ map: MKMapView, context: Context) { context.coordinator.moved = moved }
        func makeCoordinator() -> Coordinator { Coordinator(moved) }

        final class Coordinator: NSObject, MKMapViewDelegate {
            var moved: (CLLocationCoordinate2D) -> Void
            init(_ moved: @escaping (CLLocationCoordinate2D) -> Void) { self.moved = moved }

            func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
                let center = mapView.centerCoordinate
                DispatchQueue.main.async { self.moved(center) }
            }
        }
    }
}
