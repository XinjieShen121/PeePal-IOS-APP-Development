import MapKit
import SwiftUI

final class RestroomPin: MKPointAnnotation {
    let restroomID: String
    let isOpen: Bool?

    init(_ restroom: Restroom) {
        restroomID = restroom.id
        isOpen = restroom.openingHours?.status().isOpen
        super.init()
        title = restroom.name
        subtitle = isOpen == false ? "Closed" : nil
        coordinate = restroom.coordinate
    }

    /// Everything that changes how the pin looks
    var key: String { "\(restroomID)|\(title ?? "")|\(coordinate.latitude)|\(coordinate.longitude)|\(String(describing: isOpen))" }
}

struct RestroomMap: UIViewRepresentable {
    static let boston = MKCoordinateRegion(
        center: .init(latitude: 42.3565, longitude: -71.0620), latitudinalMeters: 5500, longitudinalMeters: 5500
    )

    let restrooms: [Restroom]
    @Binding var selectedID: Restroom.ID?
    let location: CLLocation?
    /// False when someone is far from every restroom, so the map opens on Boston instead
    let startsAtLocation: Bool
    /// Goes up each time someone asks to be shown on the map
    let recenter: Int
    let showBoston: Int
    let panelHeight: CGFloat

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.mapType = .mutedStandard
        map.showsUserLocation = true
        map.pointOfInterestFilter = .init(including: [.publicTransport, .park, .library])
        map.register(MKMarkerAnnotationView.self, forAnnotationViewWithReuseIdentifier: "pin")
        map.setRegion(Self.boston, animated: false)
        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        // Keeps pins, the Apple Maps label and centring clear of the panel
        map.layoutMargins = UIEdgeInsets(top: 0, left: 0, bottom: panelHeight, right: 0)

        // Only swap the pins that look different, so a new rating doesn't disturb the selected one
        let latest = restrooms.map(RestroomPin.init)
        let old = map.annotations.compactMap { $0 as? RestroomPin }
        let latestKeys = Set(latest.map(\.key)), oldKeys = Set(old.map(\.key))
        if latestKeys != oldKeys {
            map.removeAnnotations(old.filter { !latestKeys.contains($0.key) })
            map.addAnnotations(latest.filter { !oldKeys.contains($0.key) })
        }

        let selectedPin = map.selectedAnnotations.first as? RestroomPin
        if selectedPin?.restroomID != selectedID {
            coordinator.isUpdating = true
            if let selectedPin { map.deselectAnnotation(selectedPin, animated: true) }
            if let pin = map.annotations.compactMap({ $0 as? RestroomPin }).first(where: { $0.restroomID == selectedID }) {
                map.selectAnnotation(pin, animated: true)
                move(map, to: pin.coordinate, meters: 700)
            }
            coordinator.isUpdating = false
        }

        if let location, (startsAtLocation && !coordinator.hasCentred) || coordinator.recenter != recenter {
            coordinator.hasCentred = true
            coordinator.recenter = recenter
            move(map, to: location.coordinate, meters: 1600)
        }
        if coordinator.showBoston != showBoston {
            coordinator.showBoston = showBoston
            move(map, to: Self.boston.center, meters: 5500)
        }
    }

    /// Centres in the part of the map the panel leaves visible
    private func move(_ map: MKMapView, to center: CLLocationCoordinate2D, meters: CLLocationDistance) {
        let region = MKCoordinateRegion(center: center, latitudinalMeters: meters, longitudinalMeters: meters)
        let a = MKMapPoint(.init(latitude: region.center.latitude + region.span.latitudeDelta / 2, longitude: region.center.longitude - region.span.longitudeDelta / 2))
        let b = MKMapPoint(.init(latitude: region.center.latitude - region.span.latitudeDelta / 2, longitude: region.center.longitude + region.span.longitudeDelta / 2))
        let rect = MKMapRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y)
        map.setVisibleMapRect(rect, edgePadding: .init(top: 70, left: 20, bottom: 20, right: 20), animated: true) // The layout margins already leave out the panel
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: RestroomMap
        var hasCentred = false
        var recenter = 0
        var showBoston = 0
        var isUpdating = false

        init(_ parent: RestroomMap) { self.parent = parent }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let pin = annotation as? RestroomPin,
                  let view = mapView.dequeueReusableAnnotationView(withIdentifier: "pin", for: pin) as? MKMarkerAnnotationView else { return nil }
            view.glyphImage = UIImage(systemName: "toilet.fill")
            view.markerTintColor = pin.isOpen == false ? .systemGray : UIColor(Color.brand)
            view.glyphTintColor = pin.isOpen == false ? .white : UIColor(Color.onBrand)
            view.canShowCallout = false
            view.displayPriority = .required
            view.titleVisibility = .adaptive
            view.subtitleVisibility = .adaptive
            return view
        }

        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            guard !isUpdating, let pin = view.annotation as? RestroomPin else { return }
            DispatchQueue.main.async { self.parent.selectedID = pin.restroomID }
        }

        func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView) {
            guard !isUpdating, let pin = view.annotation as? RestroomPin else { return }
            DispatchQueue.main.async {
                // Swapping a pin for a newer one also deselects it. That isn't the person closing the details.
                guard mapView.annotations.contains(where: { $0 === pin }) else { return }
                if self.parent.selectedID == pin.restroomID { self.parent.selectedID = nil }
            }
        }
    }
}
