import Foundation
import CoreLocation

@MainActor
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var isLocating = false
    @Published var errorMessage: String?

    private let manager = CLLocationManager()
    private var completion: ((DiaryLocation?) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestCurrentLocation(completion: @escaping (DiaryLocation?) -> Void) {
        self.completion = completion
        self.errorMessage = nil

        switch manager.authorizationStatus {
        case .notDetermined:
            isLocating = true
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            isLocating = true
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "请在系统设置中允许定位权限，或手动输入地点"
            completion(nil)
            self.completion = nil
        @unknown default:
            completion(nil)
            self.completion = nil
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard self.isLocating else { return }
            switch manager.authorizationStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                manager.requestLocation()
            case .denied, .restricted:
                self.isLocating = false
                self.errorMessage = "定位权限被拒绝，可手动输入地点"
                self.completion?(nil)
                self.completion = nil
            default:
                break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.first else {
            Task { @MainActor in
                self.isLocating = false
                self.completion?(nil)
                self.completion = nil
            }
            return
        }

        let geocoder = CLGeocoder()
        geocoder.reverseGeocodeLocation(loc, preferredLocale: Locale(identifier: "zh_Hans_CN")) { placemarks, _ in
            let pm = placemarks?.first
            var parts: [String] = []
            if let city = pm?.locality ?? pm?.administrativeArea { parts.append(city) }
            if let sub = pm?.subLocality ?? pm?.thoroughfare {
                if !parts.contains(sub) { parts.append(sub) }
            }
            let name = parts.isEmpty ? "当前位置" : parts.joined(separator: " · ")
            let result = DiaryLocation(name: name, latitude: loc.coordinate.latitude, longitude: loc.coordinate.longitude)
            Task { @MainActor in
                self.isLocating = false
                self.completion?(result)
                self.completion = nil
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.isLocating = false
            self.errorMessage = "获取位置失败，请稍后重试"
            self.completion?(nil)
            self.completion = nil
        }
    }
}
