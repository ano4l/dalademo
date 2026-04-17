import SwiftUI

// MARK: - Onboarding View (Bento grid hero + Welcome)
struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @State private var showRegister = false
    @State private var animateCards = false

    // Bento grid images — service showcase
    private let bentoImages: [(url: String, width: CGFloat, height: CGFloat, rotation: Double)] = [
        (SHImages.cleaning,    140, 180, -12),
        (SHImages.electrical,  130, 160,   8),
        (SHImages.beauty,      150, 170, -6),
        (SHImages.plumbing,    135, 155,  10),
        (SHImages.landscaping, 145, 175, -8),
        (SHImages.hvac,        125, 165,  14),
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Bento image grid (top half)
            ZStack {
                Color(hex: "F5F5F5")

                // Scattered tilted cards
                bentoGrid
                    .opacity(animateCards ? 1 : 0)
                    .scaleEffect(animateCards ? 1 : 0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(height: UIScreen.main.bounds.height * 0.52)
            .clipped()

            // Bottom content
            VStack(spacing: 16) {
                Spacer().frame(height: 32)

                Text("Welcome to")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.shText)
                    .multilineTextAlignment(.center)

                Text("ServeHub")
                    .font(.system(size: 38, weight: .black))
                    .foregroundColor(.shGreen)
                    .multilineTextAlignment(.center)
                    .padding(.top, -12)

                Text("Your go-to destination for smart, fast,\nand hassle-free home services.")
                    .font(.system(size: 15))
                    .foregroundColor(.shText2)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.top, 4)

                Spacer()

                // Next button
                Button {
                    showRegister = true
                } label: {
                    Text("Next")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.shText)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 50)
            }
            .frame(maxWidth: .infinity)
            .background(Color.white)
        }
        .ignoresSafeArea(edges: .top)
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.75).delay(0.2)) {
                animateCards = true
            }
        }
        .fullScreenCover(isPresented: $showRegister) {
            RegisterView()
                .environmentObject(appState)
        }
    }

    // MARK: - Bento Grid Layout
    private var bentoGrid: some View {
        let screenW = UIScreen.main.bounds.width

        return ZStack {
            // Row 1 — top area
            bentoCard(bentoImages[0], x: screenW * 0.18, y: 60)
            bentoCard(bentoImages[1], x: screenW * 0.55, y: 40)
            bentoCard(bentoImages[2], x: screenW * 0.88, y: 70)

            // Row 2 — middle / lower
            bentoCard(bentoImages[3], x: screenW * 0.12, y: 220)
            bentoCard(bentoImages[4], x: screenW * 0.50, y: 200)
            bentoCard(bentoImages[5], x: screenW * 0.85, y: 235)
        }
    }

    private func bentoCard(_ item: (url: String, width: CGFloat, height: CGFloat, rotation: Double), x: CGFloat, y: CGFloat) -> some View {
        AsyncImageView(url: item.url)
            .frame(width: item.width, height: item.height)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(0.12), radius: 16, y: 8)
            .rotationEffect(.degrees(item.rotation))
            .position(x: x, y: y)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
}
