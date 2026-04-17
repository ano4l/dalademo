import SwiftUI

// MARK: - Category View (Home Services grid + Popular Companies)
struct CategoryView: View {
    @Environment(\.dismiss) var dismiss
    var onCardClick: (Int) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                // Header
                ZStack {
                    Text("Home Services")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.shText)

                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.shText)
                        }
                        Spacer()
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 16)

                // Category grid (2 columns)
                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 12
                ) {
                    ForEach(SHData.gridCategories) { cat in
                        Button(action: { onCardClick(0) }) {
                            ZStack(alignment: .topLeading) {
                                // Background
                                RoundedRectangle(cornerRadius: 18)
                                    .fill(Color.shLight)
                                    .frame(height: 110)

                                // Label
                                Text(cat.label)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.shText)
                                    .padding(.top, 12)
                                    .padding(.leading, 16)

                                // Image (bottom-right 60% width, 75% height)
                                HStack {
                                    Spacer()
                                    VStack {
                                        Spacer()
                                        AsyncImageView(url: cat.imageURL)
                                            .frame(height: 82)
                                            .clipShape(
                                                UnevenRoundedRectangle(
                                                    topLeadingRadius: 12,
                                                    bottomLeadingRadius: 0,
                                                    bottomTrailingRadius: 18,
                                                    topTrailingRadius: 0
                                                )
                                            )
                                    }
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .frame(height: 110)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)

                // Popular companies
                VStack(alignment: .leading, spacing: 12) {
                    Text("Popular companies")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.shText)
                        .padding(.top, 24)

                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                        spacing: 12
                    ) {
                        popularCompanyCard(
                            name: "CleanCo",
                            imageURL: "https://images.unsplash.com/photo-1614555199894-d1df9b97d301?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600"
                        )
                        popularCompanyCard(
                            name: "FixItFast",
                            imageURL: "https://images.unsplash.com/photo-1505798577917-a65157d3320a?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&w=600"
                        )
                    }
                }
                .padding(.horizontal, 16)

                Spacer().frame(height: 140)
            }
        }
        .background(Color.white)
    }

    private func popularCompanyCard(name: String, imageURL: String) -> some View {
        ZStack(alignment: .bottomLeading) {
            AsyncImageView(url: imageURL)
                .frame(height: 130)
                .clipShape(RoundedRectangle(cornerRadius: 18))

            // Gradient overlay
            LinearGradient(
                colors: [.black.opacity(0.65), .clear],
                startPoint: .bottom,
                endPoint: .center
            )
            .clipShape(RoundedRectangle(cornerRadius: 18))

            Text(name)
                .font(.system(size: 15, weight: .heavy))
                .foregroundColor(.white)
                .padding(.bottom, 12)
                .padding(.leading, 16)
        }
        .frame(height: 130)
    }
}

#Preview {
    CategoryView(onCardClick: { _ in })
}
