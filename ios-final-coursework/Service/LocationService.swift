//
//  LocationService.swift
//  ios-final-coursework
//
//  CoreLocation GPS + CLGeocoder service (LO4 Hardware Sensor) for detecting
//  the household's Sri Lankan town/city for live Open-Meteo weather context.
//

import Foundation
import CoreLocation
import Combine

@MainActor
public final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate, LocationServiceProtocol {
    public static let shared = LocationService()

    @Published public var detectedTown: String?
    @Published public var detectedDistrict: String?
    @Published public var isLocating: Bool = false
    @Published public var locationError: String?

    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var continuation: CheckedContinuation<String?, Never>?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    public func requestCurrentTown() async -> String? {
        if isLocating { return detectedTown }
        isLocating = true
        locationError = nil

        let status = manager.authorizationStatus
        if status == .denied || status == .restricted {
            isLocating = false
            locationError = "Location permission is disabled in Settings."
            return nil
        }

        return await withCheckedContinuation { cont in
            self.continuation = cont
            if status == .notDetermined {
                manager.requestWhenInUseAuthorization()
            } else {
                manager.requestLocation()
            }
        }
    }

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.continuation != nil else { return }
            let status = manager.authorizationStatus
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                manager.requestLocation()
            } else if status == .denied || status == .restricted {
                self.isLocating = false
                self.locationError = "Location access denied."
                self.continuation?.resume(returning: nil)
                self.continuation = nil
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else {
            Task { @MainActor in
                self.isLocating = false
                self.continuation?.resume(returning: nil)
                self.continuation = nil
            }
            return
        }

        Task { @MainActor in
            do {
                let placemarks = try await self.geocoder.reverseGeocodeLocation(location)
                let place = placemarks.first
                let town = place?.locality ?? place?.subAdministrativeArea ?? place?.administrativeArea
                self.detectedTown = town
                self.detectedDistrict = place?.subAdministrativeArea
                self.isLocating = false
                self.continuation?.resume(returning: town)
                self.continuation = nil
            } catch {
                self.isLocating = false
                self.locationError = error.localizedDescription
                self.continuation?.resume(returning: nil)
                self.continuation = nil
            }
        }
    }

    nonisolated public func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.isLocating = false
            self.locationError = error.localizedDescription
            self.continuation?.resume(returning: nil)
            self.continuation = nil
        }
    }
}
