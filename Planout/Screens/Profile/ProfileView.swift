//
//  ProfileView.swift
//  Planout
//

import RevenueCatUI
import SwiftData
import SwiftUI

struct ProfileView: View {
    @Environment(SessionStore.self) private var session
    @Environment(PlanLibrary.self) private var library
    @Environment(EntitlementStore.self) private var entitlements
    @State private var model = ProfileViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                if let user = session.user {
                    ProfileContent(user: user, model: model)
                        .padding(.horizontal, Theme.Metric.screenPadH)
                        .padding(.bottom, Theme.Metric.tabBarClearance)
                }
            }
            .scrollIndicators(.hidden)
            .eveningBackdrop()
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: PastEveningsRoute.self) { route in
                PastEveningsView(ownerID: route.ownerID)
            }
        }
        .overlay { dialogs }
        .overlay {
            if model.isDeleting { deletingOverlay }
        }
    }

    private var dialogs: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .sheet(isPresented: $model.isEditingName) {
                EditNameSheet(initialName: session.user?.displayName ?? "") { name in
                    session.updateDisplayName(name)
                }
            }
            .sheet(item: $model.feedbackKind) { kind in
                FeedbackSheet(
                    kind: kind,
                    senderName: session.user?.displayName,
                    accountEmail: session.user?.email
                )
            }
            .customerCenter(isPresented: $model.isManagingSubscription, isPro: entitlements.isPro) { info in
                entitlements.apply(info)
            }
            .confirmationDialog(
                "Sign out of Planout?",
                isPresented: $model.isConfirmingSignOut,
                titleVisibility: .visible
            ) {
                Button("Sign out", role: .destructive) { session.signOut() }
            } message: {
                Text("Your evenings stay saved on this device for when you're back.")
            }
            .alert("Delete your account?", isPresented: $model.isConfirmingDelete) {
                Button("Delete account", role: .destructive) {
                    Task { await model.deleteAccount(session: session, library: library) }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(deleteMessage)
            }
            .alert(
                model.notice.map { Text($0.title) } ?? Text(verbatim: ""),
                isPresented: Binding(
                    get: { model.notice != nil },
                    set: { if !$0 { model.notice = nil } }
                ),
                presenting: model.notice
            ) { _ in
                Button("OK", role: .cancel) {}
            } message: { notice in
                Text(notice.message)
            }
    }

    private var deleteMessage: LocalizedStringResource {
        entitlements.isPro
            ? "Your profile, preferences and saved evenings will be permanently removed. This doesn't cancel Planout Pro — cancel it in Manage subscription first, or you'll keep being billed."
            : "Your profile, preferences and saved evenings will be permanently removed. This can't be undone."
    }

    private var deletingOverlay: some View {
        ZStack {
            Theme.Palette.ink.opacity(0.72).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView().tint(.white)
                Text("Deleting your account…")
                    .font(Typo.subhead)
                    .foregroundStyle(Theme.Ink.secondary)
            }
        }
        .transition(.opacity)
    }
}

private struct ProfileContent: View {
    @Environment(AppRouter.self) private var router
    @Environment(SessionStore.self) private var session
    @Environment(PlanLibrary.self) private var library
    @Environment(EntitlementStore.self) private var entitlements

    let user: AuthenticatedUser
    let model: ProfileViewModel

    @Query private var plans: [SavedPlan]
    @Query private var profiles: [UserProfile]
    private static let historyPreviewCount = 3

    init(user: AuthenticatedUser, model: ProfileViewModel) {
        self.user = user
        self.model = model
        let ownerID = user.id
        _plans = Query(
            filter: #Predicate<SavedPlan> { $0.ownerID == ownerID },
            sort: \SavedPlan.createdAt,
            order: .reverse
        )
        _profiles = Query(filter: #Predicate<UserProfile> { $0.id == ownerID })
    }

    var body: some View {
        let stats = ProfileStats(plans: plans)

        VStack(spacing: 20) {
            header(streak: stats.streak)
            statsRow(stats)
            membershipCard(stats)
            history(stats.evenings)
            preferences(profiles.first)
            if FeedbackConfig.isConfigured {
                feedbackCard
            }
            account
            signOutActions
            footer
        }
    }

    private func header(streak: Int) -> some View {
        HStack(spacing: 15) {
            Button { model.isEditingName = true } label: {
                Text(verbatim: user.initials)
                    .font(Typo.serif(23))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                    .frame(width: 68, height: 68)
                    .background(Theme.Grad.mark, in: .circle)
            }
            .buttonStyle(LiftButtonStyle(pressedScale: 0.92))
            .accessibilityLabel("Edit name")

            VStack(alignment: .leading, spacing: 6) {
                Button { model.isEditingName = true } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        nameText
                            .font(Typo.serif(25))
                            .tracking(-0.2)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                            .multilineTextAlignment(.leading)

                        Image(systemName: "pencil")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Theme.Ink.quaternary)
                    }
                }
                .buttonStyle(LiftButtonStyle())

                streakLine(streak)
            }

            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var nameText: some View {
        if let name = user.displayName {
            Text(verbatim: name).foregroundStyle(.white)
        } else {
            Text("Add your name").foregroundStyle(Theme.Palette.accent)
        }
    }

    @ViewBuilder
    private func streakLine(_ streak: Int) -> some View {
        HStack(spacing: 7) {
            IconView(icon: Icons.moon, size: 13, color: Theme.Palette.accent, lineWidth: 1.5)
            if streak > 0 {
                Text("\(streak) evening streak")
                    .foregroundStyle(Theme.Palette.accent)
            } else {
                Text("Keep a plan tonight to start a streak")
                    .foregroundStyle(Theme.Ink.tertiary)
            }
        }
        .font(Typo.footnote)
    }

    private func statsRow(_ stats: ProfileStats) -> some View {
        HStack(spacing: 10) {
            StatTile(value: Text(verbatim: "\(stats.plansThisMonth)"), label: "Plans this month")
            StatTile(value: stats.favoriteMood.map { Text($0.label) } ?? Text(verbatim: "—"), label: "Favorite mood")
            StatTile(value: stats.topActivity.map { Text($0.label) } ?? Text(verbatim: "—"), label: "Top activity")
        }
    }

    @ViewBuilder
    private func membershipCard(_ stats: ProfileStats) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    if entitlements.isPro {
                        IconView(icon: Icons.crown, size: 12, color: Theme.Palette.accentBright, lineWidth: 1.6)
                    }
                    Text(model.membershipKicker(entitlements: entitlements))
                        .font(Typo.sans(10))
                        .tracking(1.8)
                        .textCase(.uppercase)
                        .foregroundStyle(Color.white.opacity(0.45))
                }

                Text(model.membershipTitle(stats, entitlements: entitlements))
                    .font(Typo.sans(16, .semibold))

                if let detail = model.membershipDetail(stats, entitlements: entitlements) {
                    Text(detail)
                        .font(Typo.caption)
                        .foregroundStyle(Theme.Ink.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if entitlements.isPro {
                CompactButton(title: "Manage") { model.isManagingSubscription = true }
            } else {
                CompactButton(title: "Upgrade") { router.go(.paywall) }
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Theme.Palette.clay.opacity(0.16), Theme.Palette.plumDeep.opacity(0.16)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ),
            in: .rect(cornerRadius: Theme.R.card)
        )
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(Color.white.opacity(0.09), lineWidth: 1)
        }
        .redacted(reason: entitlements.status == .unknown ? .placeholder : [])
        .animation(Theme.Motion.standard, value: entitlements.status)
    }

    @ViewBuilder
    private func history(_ evenings: [SavedPlan]) -> some View {
        ProfileSection(title: "Your past evenings") {
            if evenings.isEmpty {
                emptyHistory
            } else {
                let visible = Array(evenings.prefix(Self.historyPreviewCount))

                ProfileListCard {
                    ForEach(Array(visible.enumerated()), id: \.element.id) { index, plan in
                        if index > 0 { ProfileRowDivider() }
                        HistoryRow(plan: plan)
                            .contextMenu {
                                Button("Remove from history", systemImage: "trash", role: .destructive) {
                                    withAnimation(Theme.Motion.standard) { library.removeFromHistory(plan) }
                                }
                            }
                    }

                    if evenings.count > Self.historyPreviewCount {
                        ProfileRowDivider()
                        NavigationLink(value: PastEveningsRoute(ownerID: user.id)) {
                            HStack(spacing: 6) {
                                Text("See all \(evenings.count)")
                                IconView(icon: Icons.chevronRight, size: 11, color: Theme.Palette.accent, lineWidth: 1.8)
                            }
                            .font(Typo.sans(14, .medium))
                            .foregroundStyle(Theme.Palette.accent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .contentShape(.rect)
                        }
                        .buttonStyle(RowButtonStyle())
                    }
                }
            }
        }
    }

    private var emptyHistory: some View {
        ProfileListCard {
            VStack(alignment: .leading, spacing: 12) {
                IconView(icon: Icons.moon, size: 19, color: Theme.Palette.accent, lineWidth: 1.4)

                VStack(alignment: .leading, spacing: 4) {
                    Text("No evenings yet")
                        .font(Typo.sans(15, .semibold))
                        .tracking(Typo.Track.body)
                    Text("The plans you keep will show up here.")
                        .font(Typo.caption)
                        .foregroundStyle(Color.white.opacity(0.42))
                }

                Button { router.startPlan() } label: {
                    HStack(spacing: 6) {
                        Text("Plan tonight")
                        IconView(icon: Icons.arrowRight, size: 13, color: Theme.Palette.accent, lineWidth: 1.7)
                    }
                    .font(Typo.sans(14, .semibold))
                    .foregroundStyle(Theme.Palette.accent)
                }
                .buttonStyle(LiftButtonStyle())
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
        }
    }

    private func preferences(_ profile: UserProfile?) -> some View {
        ProfileSection(title: "Preferences") {
            ProfileListCard {
                if let profile {
                    defaults(profile)
                    ProfileRowDivider()
                }
                currencyRow
            }
        }
    }

    private var currencyRow: some View {
        Menu {
            Picker("Currency", selection: Binding(
                get: { model.currency },
                set: { model.currency = $0 }
            )) {
                Text("Automatic, by area").tag(String?.none)
                ForEach(CurrencyPreference.choices(including: model.currency), id: \.self) { code in
                    Text(verbatim: CurrencyPreference.label(for: code)).tag(String?.some(code))
                }
            }
        } label: {
            ProfileRowLabel(title: "Currency", value: model.currency.map { Text(verbatim: $0) } ?? Text("Automatic"))
        }
    }

    @ViewBuilder
    private func defaults(_ profile: UserProfile) -> some View {
        Menu {
            Picker("Usually with", selection: Binding(
                get: { profile.defaultCompany },
                set: { value in model.setDefaults({ $0.defaultCompany = value }, session: session, router: router) }
            )) {
                Text("No preference").tag(CompanyType?.none)
                ForEach(CompanyType.allCases) { Text($0.label).tag(CompanyType?.some($0)) }
            }
        } label: {
            ProfileRowLabel(title: "Usually with", value: profile.defaultCompany.map { Text($0.label) } ?? Text("No preference"))
        }

        ProfileRowDivider()

        Menu {
            Picker("Default mood", selection: Binding(
                get: { profile.defaultMood },
                set: { value in model.setDefaults({ $0.defaultMood = value }, session: session, router: router) }
            )) {
                Text("No preference").tag(MoodType?.none)
                ForEach(MoodType.allCases) { Text($0.label).tag(MoodType?.some($0)) }
            }
        } label: {
            ProfileRowLabel(title: "Default mood", value: profile.defaultMood.map { Text($0.label) } ?? Text("No preference"))
        }

        ProfileRowDivider()

        Menu {
            Picker("Default budget", selection: Binding(
                get: { profile.defaultBudget },
                set: { value in model.setDefaults({ $0.defaultBudget = value }, session: session, router: router) }
            )) {
                Text("No preference").tag(BudgetType?.none)
                ForEach(BudgetType.allCases) { Text($0.label).tag(BudgetType?.some($0)) }
            }
        } label: {
            ProfileRowLabel(title: "Default budget", value: profile.defaultBudget.map { Text($0.label) } ?? Text("No preference"))
        }

        ProfileRowDivider()

        Menu {
            Picker("How far you'll go", selection: Binding(
                get: { profile.defaultRange },
                set: { value in model.setDefaults({ $0.defaultRange = value }, session: session, router: router) }
            )) {
                Text("No preference").tag(PlanRange?.none)
                ForEach(PlanRange.allCases) { Text($0.label).tag(PlanRange?.some($0)) }
            }
        } label: {
            ProfileRowLabel(title: "How far you'll go", value: profile.defaultRange.map { Text($0.label) } ?? Text("No preference"))
        }
    }

    private var feedbackCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                KickerText(text: "Help shape Planout")
                Text("What should Planout do next?")
                    .font(Typo.title4)
                    .tracking(Typo.Track.title)
                    .prettyWrap()
                Text("Ideas, missing features, anything that felt off — it all comes straight to us, and we read every one.")
                    .font(Typo.caption)
                    .foregroundStyle(Theme.Ink.secondary)
                    .lineSpacing(3)
                    .prettyWrap()
            }

            HStack(spacing: 10) {
                SecondaryButton(title: "Suggest an idea", icon: Icons.sparkle) {
                    model.feedbackKind = .idea
                }
                SecondaryButton(title: "Report a problem") {
                    model.feedbackKind = .problem
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(alignment: .topTrailing) {
            RadialGlow(color: Theme.Palette.lilac, opacity: 0.22, diameter: 220, blur: 0, falloff: 0.72)
                .offset(x: 70, y: -80)
        }
        .background(Theme.Grad.glass)
        .clipShape(.rect(cornerRadius: Theme.R.card))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.R.card)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        }
    }

    private var account: some View {
        ProfileSection(title: "Account") {
            ProfileListCard {
                ProfileRowLabel(title: model.providerTitle(for: user), value: model.emailText(for: user), showsChevron: false)


                if entitlements.isPro {
                    ProfileRowDivider()
                    Button { model.isManagingSubscription = true } label: {
                        ProfileRowLabel(title: "Manage subscription")
                    }
                    .buttonStyle(RowButtonStyle())
                }

                if let url = URL(string: Legal.termsURL) {
                    ProfileRowDivider()
                    Link(destination: url) { ProfileRowLabel(title: "Terms of Use") }
                        .buttonStyle(RowButtonStyle())
                }

                if let url = URL(string: Legal.privacyURL) {
                    ProfileRowDivider()
                    Link(destination: url) { ProfileRowLabel(title: "Privacy Policy") }
                        .buttonStyle(RowButtonStyle())
                }

                if FeedbackConfig.isConfigured {
                    ProfileRowDivider()
                    Button { model.feedbackKind = .other } label: {
                        ProfileRowLabel(title: "Contact support")
                    }
                    .buttonStyle(RowButtonStyle())
                }
            }
        }
    }

    private var signOutActions: some View {
        VStack(spacing: 6) {
            SecondaryButton(title: "Sign out") { model.isConfirmingSignOut = true }
            PlainTextButton(title: "Delete account", font: Typo.subhead, color: Theme.Palette.danger) {
                model.isConfirmingDelete = true
            }
        }
        .padding(.top, 4)
    }

    private var footer: some View {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"

        return Text(verbatim: "Planout \(version) (\(build))")
            .font(Typo.caption)
            .foregroundStyle(Theme.Ink.faint)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Profile") {
    let container = try! ModelContainer(
        for: UserProfile.self, SavedPlan.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let user = AuthenticatedUser(
        id: "preview", provider: .google, email: "natavan@example.com", displayName: "Natavan Gurbanova"
    )
    container.mainContext.insert(UserProfile(user: user))
    for (offset, activity) in [PlanActivity.cinema, .walk, .nightIn, .cinema].enumerated() {
        let date = Calendar.current.date(byAdding: .day, value: -offset, to: .now) ?? .now
        let plan = SavedPlan(
            ownerID: user.id, title: "Cozy Cinema Night", activity: activity,
            company: .partner, mood: .relaxed, budget: .light, createdAt: date
        )
        plan.acceptedAt = date
        container.mainContext.insert(plan)
    }

    let session = SessionStore()
    session.attach(container.mainContext)
    session.previewSignIn(user)

    return ZStack {
        Theme.Grad.app.ignoresSafeArea()
        ProfileView()
    }
    .environment(AppRouter())
    .environment(session)
    .environment(PlanLibrary())
    .environment(EntitlementStore())
    .modelContainer(container)
    .preferredColorScheme(.dark)
}
#endif
