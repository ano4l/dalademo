import SwiftUI
import MapKit
import CoreLocation

// MARK: - Map Business Pin
struct MapBusiness: Identifiable {
    let id: Int
    let name: String
    let type: String
    let rating: Double
    let reviews: Int
    let price: String
    let initial: String
    let color: Color
    let coordinate: CLLocationCoordinate2D
}

// MARK: - Near You Map Section (replacing MapPlaceholder)
struct MapSectionView: View {
    @StateObject private var locationManager = LocationHelper()
    @State private var selectedBusiness: MapBusiness?
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: -26.1929, longitude: 28.0305), // Johannesburg
            span: MKCoordinateSpan(latitudeDelta: 0.06, longitudeDelta: 0.06)
        )
    )

    private let businesses: [MapBusiness] = [
        MapBusiness(id: 1, name: "Deep Clean Pro", type: "Cleaning", rating: 4.9, reviews: 127, price: "R49", initial: "D", color: .shGreen,
                    coordinate: CLLocationCoordinate2D(latitude: -26.1870, longitude: 28.0340)),
        MapBusiness(id: 2, name: "AquaFix Plumbing", type: "Plumbing", rating: 4.8, reviews: 89, price: "R65", initial: "A", color: .shBlue,
                    coordinate: CLLocationCoordinate2D(latitude: -26.1950, longitude: 28.0250)),
        MapBusiness(id: 3, name: "BrightSpark Elec.", type: "Electrical", rating: 5.0, reviews: 64, price: "R75", initial: "B", color: .shAmber,
                    coordinate: CLLocationCoordinate2D(latitude: -26.1990, longitude: 28.0380)),
        MapBusiness(id: 4, name: "CoolAir HVAC", type: "HVAC", rating: 4.7, reviews: 52, price: "R90", initial: "C", color: .shPurple,
                    coordinate: CLLocationCoordinate2D(latitude: -26.1830, longitude: 28.0200)),
        MapBusiness(id: 5, name: "GreenThumb Garden", type: "Landscaping", rating: 4.9, reviews: 103, price: "R55", initial: "G", color: .shTeal,
                    coordinate: CLLocationCoordinate2D(latitude: -26.2010, longitude: 28.0310)),
        MapBusiness(id: 6, name: "GlowUp Beauty", type: "Beauty", rating: 4.8, reviews: 156, price: "R40", initial: "G", color: .shRed,
                    coordinate: CLLocationCoordinate2D(latitude: -26.1900, longitude: 28.0420)),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Section header
            HStack {
                Text("Near You")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.shText)

                Spacer()

                // Location status
                Button {
                    locationManager.requestLocation()
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(locationStatusColor)
                            .frame(width: 6, height: 6)

                        Text(locationStatusText)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.shText2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.shSearchBg)
                    .clipShape(Capsule())
                }
            }

            // Map
            ZStack(alignment: .topTrailing) {
                Map(position: $cameraPosition) {
                    // Business pins
                    ForEach(businesses) { biz in
                        Annotation(biz.name, coordinate: biz.coordinate, anchor: .bottom) {
                            mapPin(for: biz)
                        }
                    }

                    // User location dot
                    if let userLoc = locationManager.userLocation {
                        Annotation("You", coordinate: userLoc) {
                            ZStack {
                                Circle()
                                    .fill(Color.shBlue.opacity(0.2))
                                    .frame(width: 32, height: 32)
                                Circle()
                                    .fill(Color.shBlue)
                                    .frame(width: 12, height: 12)
                                    .overlay(
                                        Circle().stroke(Color.white, lineWidth: 2)
                                    )
                            }
                        }
                    }
                }
                .mapStyle(.standard(pointsOfInterest: .excludingAll))
                .frame(height: 270)
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.shBorder, lineWidth: 1)
                )

                // Re-center button
                Button {
                    withAnimation {
                        if let userLoc = locationManager.userLocation {
                            cameraPosition = .region(MKCoordinateRegion(
                                center: userLoc,
                                span: MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                            ))
                        }
                    }
                } label: {
                    Image(systemName: "location.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.shGreen)
                        .frame(width: 36, height: 36)
                        .background(.regularMaterial)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                }
                .padding(12)
            }

            // Selected business card
            if let biz = selectedBusiness {
                selectedBusinessCard(biz)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: selectedBusiness?.id)
        .onAppear {
            locationManager.requestLocation()
        }
    }

    // MARK: - Map Pin
    private func mapPin(for biz: MapBusiness) -> some View {
        let isSelected = selectedBusiness?.id == biz.id

        return Button {
            withAnimation(.spring(response: 0.3)) {
                selectedBusiness = selectedBusiness?.id == biz.id ? nil : biz
            }
        } label: {
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(isSelected ? biz.color : .white)
                        .frame(width: isSelected ? 44 : 36, height: isSelected ? 44 : 36)
                        .shadow(color: biz.color.opacity(isSelected ? 0.4 : 0.2), radius: isSelected ? 8 : 4, y: 2)

                    Circle()
                        .stroke(isSelected ? Color.white.opacity(0.5) : biz.color, lineWidth: isSelected ? 2 : 1.5)
                        .frame(width: isSelected ? 44 : 36, height: isSelected ? 44 : 36)

                    Text(biz.initial)
                        .font(.system(size: isSelected ? 16 : 13, weight: .bold))
                        .foregroundColor(isSelected ? .white : biz.color)
                }

                // Pin tail
                Triangle()
                    .fill(isSelected ? biz.color : .white)
                    .frame(width: 12, height: 6)
                    .offset(y: -1)
            }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3), value: isSelected)
    }

    // MARK: - Selected Business Card
    private func selectedBusinessCard(_ biz: MapBusiness) -> some View {
        HStack(spacing: 14) {
            // Avatar
            ZStack {
                Circle()
                    .fill(biz.color.opacity(0.15))
                    .frame(width: 50, height: 50)

                Text(biz.initial)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(biz.color)
            }

            VStack(alignment: .leading, spacing: 4) {
                // Type badge
                Text(biz.type)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.shText2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.shLight)
                    .clipShape(Capsule())

                Text(biz.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.shText)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.shStar)
                    Text(String(format: "%.1f", biz.rating))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.shText)
                    Text("(\(biz.reviews))")
                        .font(.system(size: 11))
                        .foregroundColor(.shText3)
                    Text("·")
                        .foregroundColor(.shText3)
                    Text(biz.price)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(.shGreen)
                }
            }

            Spacer()

            // View button
            Button(action: {}) {
                HStack(spacing: 4) {
                    Text("View")
                        .font(.system(size: 13, weight: .bold))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.shGreen)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }

            // Close
            Button {
                selectedBusiness = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.shText3)
                    .frame(width: 24, height: 24)
                    .background(Color.shLight)
                    .clipShape(Circle())
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.shBorder, lineWidth: 1)
        )
    }

    // MARK: - Helpers
    private var locationStatusColor: Color {
        switch locationManager.status {
        case .located: return .shGreen
        case .locating: return .shAmber
        case .denied, .idle: return .shRed
        }
    }

    private var locationStatusText: String {
        switch locationManager.status {
        case .located: return "Located"
        case .locating: return "Locating..."
        case .denied: return "Denied"
        case .idle: return "Locate me"
        }
    }
}

// MARK: - Triangle Shape (pin tail)
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
            p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            p.closeSubpath()
        }
    }
}

// MARK: - Location Helper
class LocationHelper: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum Status { case idle, locating, located, denied }

    private let manager = CLLocationManager()
    @Published var userLocation: CLLocationCoordinate2D?
    @Published var status: Status = .idle

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func requestLocation() {
        status = .locating
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.first {
            userLocation = loc.coordinate
            status = .located
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Fall back to Johannesburg center
        userLocation = CLLocationCoordinate2D(latitude: -26.1929, longitude: 28.0305)
        status = .located
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied, .restricted:
            status = .denied
        case .authorizedWhenInUse, .authorizedAlways:
            requestLocation()
        default:
            break
        }
    }
}

#Preview {
    MapSectionView()
        .padding()
        .background(Color.shBg)
}
