//
//  AreaCurrency.swift
//  Planout
//

import CoreLocation
import Foundation
import MapKit

nonisolated enum AreaCurrency {

    static func code(at coordinate: CLLocationCoordinate2D) async -> String? {
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard let request = MKReverseGeocodingRequest(location: location),
              let region = try? await request.mapItems.first?.addressRepresentations?.region
        else { return nil }
        return Locale(identifier: "und_\(region.identifier)").currency?.identifier
    }
}
