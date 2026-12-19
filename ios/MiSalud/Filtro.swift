import Foundation
import CoreLocation

/// Filtro de Kalman para el GPS (lo que usan las apps de navegación):
/// junta cada lectura nueva con lo que ya sabía según qué tan precisa es, quita el temblor del GPS
/// y descarta saltos imposibles. Lo que queda es tu posición más probable y su margen real.
final class FiltroGPS {
    private var lat = 0.0, lon = 0.0, varianza = -1.0, t: TimeInterval = 0
    private var ultima: CLLocation?

    func filtrar(_ l: CLLocation) -> CLLocation? {
        let acc = max(l.horizontalAccuracy, 1), ts = l.timestamp.timeIntervalSince1970
        /* salto imposible (más de 70 m/s, unos 250 km/h): lectura mala */
        if let u = ultima, ts > u.timestamp.timeIntervalSince1970 {
            let dt = ts - u.timestamp.timeIntervalSince1970
            if l.distance(from: u) / dt > 70 && acc > 10 { return nil }
        }
        if varianza < 0 || ts - t > 60 {
            lat = l.coordinate.latitude; lon = l.coordinate.longitude; varianza = acc * acc; t = ts
        } else {
            let dt = max(0, ts - t)
            /* qué tanto pudiste moverte desde la lectura anterior: caminando ~1.5 m/s, en auto lo que diga la velocidad */
            let q = max(1.5, l.speed > 0 ? l.speed : 0)
            varianza += dt * q * q
            t = ts
            let k = varianza / (varianza + acc * acc)
            lat += k * (l.coordinate.latitude - lat)
            lon += k * (l.coordinate.longitude - lon)
            varianza = (1 - k) * varianza
        }
        ultima = l
        return CLLocation(coordinate: CLLocationCoordinate2D(latitude: lat, longitude: lon), altitude: l.altitude,
                          horizontalAccuracy: max(1, sqrt(varianza)), verticalAccuracy: l.verticalAccuracy,
                          course: l.course, speed: l.speed, timestamp: l.timestamp)
    }
}
