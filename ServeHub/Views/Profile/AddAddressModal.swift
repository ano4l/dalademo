import SwiftUI

struct AddAddressModal: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var label = ""
    @State private var streetAddress = ""
    @State private var suburb = ""
    @State private var city = ""
    @State private var postalCode = ""
    @State private var note = ""
    @State private var isDefault = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let suggestedLabels = ["Home", "Work", "Gym", "Partner", "Parents"]

    var body: some View {
        ZStack {
            Color(hex: "0A0E0B").ignoresSafeArea()

            VStack(spacing: 0) {
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 36, height: 4)
                    .padding(.top, 12)

                HStack {
                    Text("Add Address")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)

                    Spacer()

                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("LABEL")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white.opacity(0.35))
                                .tracking(1.2)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(suggestedLabels, id: \.self) { suggested in
                                        Button {
                                            label = suggested
                                        } label: {
                                            Text(suggested)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundColor(label == suggested ? .white : .white.opacity(0.6))
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 8)
                                                .background(label == suggested ? Color.shGreen : Color.white.opacity(0.08))
                                                .clipShape(Capsule())
                                                .overlay(
                                                    Capsule()
                                                        .stroke(
                                                            label == suggested
                                                            ? Color.shGreenBright.opacity(0.3)
                                                            : Color.white.opacity(0.1),
                                                            lineWidth: 1
                                                        )
                                                )
                                        }
                                    }
                                }
                            }

                            glassField(label: "Or type a custom label", text: $label, icon: "tag")
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("ADDRESS")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white.opacity(0.35))
                                .tracking(1.2)

                            glassField(label: "Street Address", text: $streetAddress, icon: "mappin")
                            glassField(label: "Suburb", text: $suburb, icon: "building.2")

                            HStack(spacing: 12) {
                                glassField(label: "City", text: $city, icon: "map")
                                glassField(label: "Postal Code", text: $postalCode, icon: "number", keyboard: .numberPad)
                            }

                            glassField(label: "Notes (optional)", text: $note, icon: "doc.text")
                        }

                        HStack(spacing: 12) {
                            Image(systemName: "star")
                                .font(.system(size: 15))
                                .foregroundColor(.shAmber)
                                .frame(width: 28, height: 28)
                                .background(Color.shAmber.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            Text("Set as default address")
                                .font(.system(size: 15))
                                .foregroundColor(.white.opacity(0.85))

                            Spacer()

                            Toggle("", isOn: $isDefault)
                                .tint(.shGreen)
                                .labelsHidden()
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )

                        if let errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.shRed)
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.shRed.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        Button {
                            saveAddress()
                        } label: {
                            HStack(spacing: 8) {
                                if isSaving {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Image(systemName: "mappin.and.ellipse")
                                    .font(.system(size: 16, weight: .semibold))
                                Text("Save Address")
                                    .font(.system(size: 17, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(
                                    colors: [.shGreen, .shGreenBright.opacity(0.8)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .shadow(color: .shGreen.opacity(0.3), radius: 12, y: 4)
                        }
                        .disabled(isSaving || !formIsValid)
                        .opacity(isSaving || !formIsValid ? 0.5 : 1)

                        Spacer().frame(height: 30)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .presentationDetents([.large, .fraction(0.85)])
        .presentationDragIndicator(.hidden)
    }

    private var formIsValid: Bool {
        !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !streetAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func glassField(label: String, text: Binding<String>, icon: String, keyboard: UIKeyboardType = .default) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.35))
                .frame(width: 18)

            TextField("", text: text, prompt: Text(label).foregroundColor(.white.opacity(0.25)))
                .font(.system(size: 15))
                .foregroundColor(.white)
                .tint(.shGreenBright)
                .keyboardType(keyboard)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
    }

    private func saveAddress() {
        let components = [streetAddress, suburb, city, postalCode]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let composedAddress = components.joined(separator: ", ")

        errorMessage = nil
        isSaving = true

        Task { @MainActor in
            do {
                try await appState.addAddress(
                    label: label,
                    value: composedAddress,
                    note: note,
                    isDefault: isDefault || appState.addresses.isEmpty
                )
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSaving = false
        }
    }
}

#Preview {
    AddAddressModal()
        .environmentObject(AppState())
        .preferredColorScheme(.dark)
}
