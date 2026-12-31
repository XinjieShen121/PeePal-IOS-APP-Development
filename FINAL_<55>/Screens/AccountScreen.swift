import SwiftUI

/// Shows its content once someone is signed in, and the sign-in form until then
struct SignedIn<Content: View>: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let reason: String
    @ViewBuilder let content: Content

    var body: some View {
        if model.account != nil {
            content
        } else {
            NavigationStack {
                SignInForm(reason: reason)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            }
        }
    }
}

struct SignInForm: View {
    @EnvironmentObject private var model: AppModel
    let reason: String

    @State private var isNew = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isBusy = false
    @State private var hasTried = false
    @State private var failure: String?
    @FocusState private var focus: Field?

    private enum Field { case name, email, password }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Image("logo").resizable().scaledToFit().frame(width: 72).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(isNew ? "Create your account" : "Sign in").font(.titleLarge).foregroundColor(.ink).accessibilityAddTraits(.isHeader)
                    Text("\(reason) You never need an account to find one.").font(.text).foregroundColor(.inkSoft)
                }

                if isNew {
                    LabelledField(label: "Name", problem: hasTried && name.trimmed.isEmpty ? "Enter your name." : nil) {
                        TextField("", text: $name).textContentType(.name)
                            .focused($focus, equals: .name).submitLabel(.next).onSubmit { focus = .email }
                    }
                }
                LabelledField(label: "Email", problem: hasTried && !isEmail ? "Enter an email like name@example.com." : nil) {
                    TextField("", text: $email)
                        .textContentType(DemoService.isOn ? .oneTimeCode : .username).keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .focused($focus, equals: .email).submitLabel(.next).onSubmit { focus = .password }
                }
                LabelledField(label: "Password", problem: hasTried && !isPassword ? (isNew ? "Use at least 6 characters." : "Enter your password.") : nil) {
                    SecureField("", text: $password).textContentType(DemoService.isOn ? .oneTimeCode : isNew ? .newPassword : .password) // No "Save Password?" in demos
                        .focused($focus, equals: .password).submitLabel(.go).onSubmit(submit)
                }
                if let failure { Notice(text: failure, isProblem: true) }

                Button(action: submit) {
                    if isBusy { ProgressView().tint(.ink) } else { Text(isNew ? "Create account" : "Sign in") }
                }
                .buttonStyle(MainButtonStyle())
                .disabled(isBusy)

                Button(isNew ? "I already have an account" : "Create an account") {
                    isNew.toggle()
                    hasTried = false
                    failure = nil
                }
                .buttonStyle(TextButtonStyle())
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.page)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var isEmail: Bool { email.trimmed.range(of: "^[^@\\s]+@[^@\\s]+\\.[A-Za-z]{2,}$", options: .regularExpression) != nil }
    private var isPassword: Bool { isNew ? password.count >= 6 : !password.isEmpty }

    private func submit() {
        hasTried = true
        failure = nil
        guard isEmail, isPassword, !isNew || !name.trimmed.isEmpty else { return }
        isBusy = true
        Task {
            do {
                if isNew {
                    try await model.service.createAccount(name: name.trimmed, email: email.trimmed, password: password)
                } else {
                    try await model.service.signIn(email: email.trimmed, password: password)
                }
            } catch {
                failure = isNew ? error.localizedDescription : "That email and password don't match, or you're offline. Try again."
            }
            isBusy = false
        }
    }
}

struct AccountScreen: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var failure: String?
    @State private var isLeaving = false

    var body: some View {
        NavigationStack {
            Group {
                if let account = model.account { signedIn(account) } else { SignInForm(reason: "Sign in to rate, report and add restrooms.") }
            }
            .background(Color.page)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }

    private func signedIn(_ account: Account) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 16) {
                    Image("logo").resizable().scaledToFit().frame(width: 76).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(account.name.isEmpty ? "Your account" : account.name).font(.titleSmall).foregroundColor(.ink)
                        Text(account.email).font(.small).foregroundColor(.inkSoft)
                    }
                }
                .padding(.bottom, 20)

                link("My ratings") { MyRatings(open: open) }
                link("Restrooms I added") { MyAdded(open: open) }
                link("My reports") { MyReports() }

                if let failure { Notice(text: failure, isProblem: true).padding(.top, 16) }
                Button("Sign out") { isLeaving = true }
                    .buttonStyle(SecondButtonStyle())
                    .padding(.top, 28)
                    .alert("Sign out of PeePal?", isPresented: $isLeaving) {
                        Button("Cancel", role: .cancel) {}
                        Button("Sign out", role: .destructive) {
                            do { try model.service.signOut() } catch { failure = "Couldn't sign you out. Try again." }
                        }
                    }
            }
            .padding(20)
        }
    }

    private func open(_ restroom: Restroom) {
        model.show(restroom)
        dismiss()
    }

    private func link<Page: View>(_ title: String, @ViewBuilder page: @escaping () -> Page) -> some View {
        NavigationLink(destination: page) {
            HStack {
                Text(title).font(.text)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundColor(.inkSoft)
            }
            .foregroundColor(.ink)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) { Rectangle().fill(Color.rule).frame(height: 1) }
        }
        .buttonStyle(.plain)
    }
}

/// Loads a list of someone's own contributions, with its loading, empty and error states
private struct ContributionList<Item: Identifiable, Row: View>: View {
    let title: String
    let empty: String
    let load: () async throws -> [Item]
    @ViewBuilder let row: (Item) -> Row

    @State private var items: [Item]?
    @State private var hasFailed = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if hasFailed {
                    Notice(text: "Couldn't load this list.", isProblem: true)
                    Button("Try again") { Task { await refresh() } }.buttonStyle(TextButtonStyle())
                } else if let items {
                    if items.isEmpty { Text(empty).font(.text).foregroundColor(.inkSoft) }
                    ForEach(items) { item in
                        row(item).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 14)
                            .accessibilityElement(children: .combine)
                        Rectangle().fill(Color.rule).frame(height: 1)
                    }
                } else {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 32)
                }
            }
            .padding(20)
        }
        .background(Color.page)
        .navigationTitle(title)
        .task { await refresh() }
    }

    private func refresh() async {
        hasFailed = false
        do { items = try await load() } catch { hasFailed = true }
    }
}

private struct PlaceText: View {
    let name: String
    let detail: String
    var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.rowTitle).foregroundColor(.ink)
            Text(detail).font(.small).foregroundColor(.inkSoft)
            if let note { Text(note).font(.smallBold).foregroundColor(.ink) }
        }
    }
}

/// A row that opens the place on the map, as long as it is still there
private struct PlaceLink: View {
    @EnvironmentObject private var model: AppModel
    let restroom: Restroom
    var note: String?
    let open: (Restroom) -> Void

    var body: some View {
        if model.restrooms.contains(where: { $0.id == restroom.id }) {
            Button { open(restroom) } label: {
                HStack(spacing: 12) {
                    PlaceText(name: restroom.name, detail: restroom.address, note: note)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.bold()).foregroundColor(.inkSoft).accessibilityHidden(true)
                }
                .multilineTextAlignment(.leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows it on the map")
        } else {
            PlaceText(name: restroom.name, detail: restroom.address, note: note ?? "No longer on the map")
        }
    }
}

private struct MyRatings: View {
    @EnvironmentObject private var model: AppModel
    let open: (Restroom) -> Void
    var body: some View {
        ContributionList(title: "My ratings", empty: "You haven't rated a restroom yet.", load: model.service.myRatings) { item in
            PlaceLink(restroom: item.restroom, note: "You: \(item.myRating) of 5. Everyone: \(String(format: "%.1f", item.restroom.rating)).", open: open)
        }
    }
}

private struct MyAdded: View {
    @EnvironmentObject private var model: AppModel
    let open: (Restroom) -> Void
    var body: some View {
        ContributionList(title: "Restrooms I added", empty: "You haven't added a restroom yet.", load: model.service.myAdded) { item in
            PlaceLink(restroom: item, open: open)
        }
    }
}

private struct MyReports: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        ContributionList(title: "My reports", empty: "You haven't reported a problem yet.", load: model.service.myReports) { item in
            PlaceText(name: item.name, detail: ReportReason.label(for: item.reason), note: item.status.rawValue)
        }
    }
}
