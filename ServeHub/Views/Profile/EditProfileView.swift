import SwiftUI

struct EditProfileView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var fullName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 15))
                        .foregroundColor(.white.opacity(0.6))

                    Spacer()

                    Text("Edit Profile")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)

                    Spacer()

                    Button("Save") {
                        save()
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.shGreenBright)
                    .disabled(isSaving || !formIsValid)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [.shGreenBright, .shGreen],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 86, height: 86)

                            Text(appState.customerInitials)
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.white)
                        }
                        .padding(.top, 8)

                        Text(appState.currentAccountModeDetail)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(appState.isUsingDemoExperience ? .shAmber : .shGreenBright)

                        VStack(spacing: 16) {
                            editField(label: "Full Name", text: $fullName)
                            editField(label: "Phone Number", text: $phone, keyboard: .phonePad)
                            editField(label: "Email Address", text: $email, keyboard: .emailAddress)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 12)

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.shRed)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.shRed.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .padding(.horizontal, 20)
                        }
                    }
                }
            }
        }
        .onAppear {
            fullName = appState.customerProfile?.fullName ?? appState.userName
            phone = appState.customerProfile?.phoneNumber ?? ""
            email = appState.customerProfile?.email ?? ""
        }
    }

    private var formIsValid: Bool {
        !fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && email.contains("@")
    }

    private func editField(label: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.45))

            TextField(label, text: text)
                .font(.system(size: 16))
                .foregroundColor(.white)
                .tint(.shGreenBright)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        }
    }

    private func save() {
        errorMessage = nil
        isSaving = true

        Task { @MainActor in
            do {
                try await appState.updateProfile(fullName: fullName, email: email, phoneNumber: phone)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }
}

#Preview {
    EditProfileView()
        .environmentObject(AppState())
}
