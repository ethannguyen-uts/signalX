import SwiftUI

struct FamilyDashboardView: View {
    @Bindable var viewModel: FamilyViewModel
    @State private var showLeaveConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                if let group = viewModel.currentGroup {
                    Section("Invite Code") {
                        HStack {
                            Text(group.inviteCode)
                                .font(.title2.monospaced().bold())
                                .foregroundStyle(.accentColor)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = group.inviteCode
                            } label: {
                                Image(systemName: "doc.on.doc")
                            }
                        }
                        Text("Share this code with family members so they can join on their Apple Watch or iPhone.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Members (\(viewModel.members.count))") {
                    if viewModel.members.isEmpty {
                        Text("No members yet")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.members) { member in
                            HStack {
                                Image(systemName: "person.circle.fill")
                                    .foregroundStyle(.accentColor)
                                Text(member.displayName)
                                if member.id.recordName == UserDefaultsManager.shared.memberRecordName {
                                    Text("(You)")
                                        .foregroundStyle(.secondary)
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showLeaveConfirmation = true
                    } label: {
                        Label("Leave Group", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle(viewModel.currentGroup?.name ?? "Family")
            .refreshable {
                await viewModel.refreshMembers()
            }
            .task {
                await viewModel.loadExistingGroup()
            }
            .confirmationDialog("Leave Group?", isPresented: $showLeaveConfirmation) {
                Button("Leave", role: .destructive) {
                    Task { await viewModel.leaveGroup() }
                }
            } message: {
                Text("You'll stop sharing your heart rate with this group.")
            }
        }
    }
}
