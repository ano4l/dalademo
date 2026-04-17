import SwiftUI

struct RegisterView: View {
    enum AuthMode: String, CaseIterable {
        case signUp = "Create Account"
        case signIn = "Sign In"
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var authMode: AuthMode = .signUp
    @State private var fullName = ""
    @State private var phoneNumber = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var showSuccess = false
    @State private var showResetSheet = false
    @State private var resetEmail = ""
    @State private var resetToken = ""
    @State private var resetNewPassword = ""
    @State private var resetStatusMessage: String?
    @State private var isSubmittingReset = false

    private var formIsValid: Bool {
        switch authMode {
        case .signUp:
            return !fullName.trimmed.isEmpty
                && phoneNumber.trimmed.count >= 10
                && email.contains("@")
                && password.count >= 8
                && password == confirmPassword
        case .signIn:
            return email.contains("@") && password.count >= 8
        }
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        titleSection
                        if appState.requiresReauthentication, let reason = appState.reauthenticationReason {
                            Text(reason)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.shAmber)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.shAmber.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        modePicker
                        formFields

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
                            submit()
                        } label: {
                            HStack(spacing: 8) {
                                if isSubmitting {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(primaryButtonTitle)
                                    .font(.system(size: 17, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(formIsValid ? Color.shGreen : Color.shGreen.opacity(0.4))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(!formIsValid || isSubmitting)

                        helperCopy

                        Spacer().frame(height: 40)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                }
            }

            if showSuccess {
                successOverlay
            }
        }
        .onChange(of: authMode) { _, _ in
            errorMessage = nil
        }
        .onAppear {
            if appState.requiresReauthentication {
                authMode = .signIn
            }
        }
        .sheet(isPresented: $showResetSheet) {
            resetPasswordSheet
        }
    }

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.shText)
                    .frame(width: 44, height: 44)
            }

            Spacer()

            Text("ServeHub")
                .font(.system(size: 18, weight: .heavy))
                .foregroundColor(.shGreen)

            Spacer()

            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(authMode == .signUp ? "Create your account" : "Welcome back")
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(.shText)

            Text(authMode == .signUp
                 ? "Sign up with your real ServeHub backend account so the app can load your bookings and profile."
                 : "Sign in with the same account you use on the ServeHub backend.")
                .font(.system(size: 15))
                .foregroundColor(.shText2)
                .lineSpacing(3)
        }
    }

    private var modePicker: some View {
        HStack(spacing: 8) {
            ForEach(AuthMode.allCases, id: \.self) { mode in
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        authMode = mode
                    }
                } label: {
                    Text(mode.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(authMode == mode ? .white : .shText2)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(authMode == mode ? Color.shText : Color.shSearchBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var formFields: some View {
        VStack(spacing: 16) {
            if authMode == .signUp {
                inputField(label: "Full Name", placeholder: "e.g. Thabo Nkosi", icon: "person", text: $fullName)
                inputField(label: "Phone Number", placeholder: "+27 81 234 5678", icon: "phone", text: $phoneNumber, keyboard: .phonePad)
            }

            inputField(label: "Email Address", placeholder: "thabo@email.com", icon: "envelope", text: $email, keyboard: .emailAddress)
            secureField(label: "Password", placeholder: "Minimum 8 characters", icon: "lock", text: $password)

            if authMode == .signUp {
                secureField(label: "Confirm Password", placeholder: "Re-enter your password", icon: "lock.rotation", text: $confirmPassword)
            }
        }
    }

    private var helperCopy: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(authMode == .signUp
                 ? "Your account is created through the live `/auth/register` API, and the backend will send the welcome and email verification messages automatically."
                 : "Sign in uses the live `/auth/login` API and stores your session locally so the app can reload your data on launch.")
                .font(.system(size: 12))
                .foregroundColor(.shText3)
                .lineSpacing(3)

            if authMode == .signUp && !password.isEmpty && password != confirmPassword {
                Text("Passwords need to match before we can create the account.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.shRed)
            }

            if authMode == .signIn {
                Button {
                    resetEmail = email
                    resetStatusMessage = nil
                    showResetSheet = true
                } label: {
                    Text("Forgot password?")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.shGreen)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var resetPasswordSheet: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 16) {
                HStack {
                    Text("Reset Password")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.shText)
                    Spacer()
                    Button {
                        showResetSheet = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.shText3)
                            .frame(width: 32, height: 32)
                            .background(Color.shSearchBg)
                            .clipShape(Circle())
                    }
                }

                Text("Request a reset token, then submit the token with your new password.")
                    .font(.system(size: 13))
                    .foregroundColor(.shText2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                inputField(
                    label: "Email Address",
                    placeholder: "name@email.com",
                    icon: "envelope",
                    text: $resetEmail,
                    keyboard: .emailAddress
                )
                inputField(
                    label: "Reset Token",
                    placeholder: "Paste token from email",
                    icon: "key",
                    text: $resetToken
                )
                secureField(
                    label: "New Password",
                    placeholder: "Minimum 8 characters",
                    icon: "lock",
                    text: $resetNewPassword
                )

                if let resetStatusMessage {
                    Text(resetStatusMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.shText2)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.shSearchBg)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                HStack(spacing: 10) {
                    Button {
                        requestPasswordReset()
                    } label: {
                        Text("Request Token")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.shText)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isSubmittingReset || resetEmail.trimmed.isEmpty)

                    Button {
                        submitPasswordReset()
                    } label: {
                        if isSubmittingReset {
                            ProgressView().tint(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.shGreen.opacity(0.4))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        } else {
                            Text("Reset Password")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.shGreen)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .disabled(isSubmittingReset || resetToken.trimmed.isEmpty || resetNewPassword.count < 8)
                }

                Spacer()
            }
            .padding(20)
        }
        .presentationDetents([.large])
    }

    private var primaryButtonTitle: String {
        switch authMode {
        case .signUp:
            return "Create Account"
        case .signIn:
            return "Sign In"
        }
    }

    private var successOverlay: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 18) {
                Circle()
                    .fill(Color.shGreen)
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: "checkmark")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundColor(.white)
                    )

                Text("You're all set")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.shText)

                Text("Loading your live ServeHub data now.")
                    .font(.system(size: 15))
                    .foregroundColor(.shText2)
            }
        }
        .transition(.opacity)
    }

    private func inputField(
        label: String,
        placeholder: String,
        icon: String,
        text: Binding<String>,
        keyboard: UIKeyboardType = .default
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.shText2)

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.shText3)
                    .frame(width: 20)

                TextField(placeholder, text: text)
                    .font(.system(size: 16))
                    .foregroundColor(.shText)
                    .keyboardType(keyboard)
                    .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                    .autocorrectionDisabled(keyboard == .emailAddress)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.shSearchBg)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.shBorder, lineWidth: 1)
            )
        }
    }

    private func secureField(label: String, placeholder: String, icon: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.shText2)

            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.shText3)
                    .frame(width: 20)

                SecureField(placeholder, text: text)
                    .font(.system(size: 16))
                    .foregroundColor(.shText)
                    .textInputAutocapitalization(.never)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.shSearchBg)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.shBorder, lineWidth: 1)
            )
        }
    }

    private func submit() {
        errorMessage = nil
        isSubmitting = true

        Task { @MainActor in
            do {
                switch authMode {
                case .signUp:
                    try await appState.signUp(
                        fullName: fullName,
                        email: email,
                        phoneNumber: phoneNumber,
                        password: password
                    )
                case .signIn:
                    try await appState.signIn(email: email, password: password)
                }

                withAnimation(.easeInOut(duration: 0.2)) {
                    showSuccess = true
                }
                try await Task.sleep(nanoseconds: 900_000_000)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSubmitting = false
        }
    }

    private func requestPasswordReset() {
        resetStatusMessage = nil
        isSubmittingReset = true
        Task { @MainActor in
            do {
                let message = try await appState.requestPasswordReset(email: resetEmail)
                resetStatusMessage = message
            } catch {
                resetStatusMessage = error.localizedDescription
            }
            isSubmittingReset = false
        }
    }

    private func submitPasswordReset() {
        resetStatusMessage = nil
        isSubmittingReset = true
        Task { @MainActor in
            do {
                let message = try await appState.resetPassword(
                    token: resetToken,
                    newPassword: resetNewPassword
                )
                resetStatusMessage = message
            } catch {
                resetStatusMessage = error.localizedDescription
            }
            isSubmittingReset = false
        }
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

#Preview {
    RegisterView()
        .environmentObject(AppState())
}
