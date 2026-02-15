import SwiftUI

struct SetupView: View {
    @Bindable var viewModel: FamilyViewModel
    @State private var mode: SetupMode = .none

    enum SetupMode {
        case none, create, join
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(.red)

                Text("signalX")
                    .font(.largeTitle.bold())

                Text("Family Heart Rate Tracker")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                if mode == .none {
                    Button {
                        mode = .create
                    } label: {
                        Label("Create a Family Group", systemImage: "plus.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        mode = .join
                    } label: {
                        Label("Join with Invite Code", systemImage: "person.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                } else {
                    formFields
                }

                Spacer()
            }
            .padding()
            .navigationTitle("")
        }
    }

    @ViewBuilder
    private var formFields: some View {
        VStack(spacing: 16) {
            TextField("Your Name", text: $viewModel.displayName)
                .textFieldStyle(.roundedBorder)
                .textContentType(.name)

            if mode == .create {
                TextField("Family Group Name", text: $viewModel.groupName)
                    .textFieldStyle(.roundedBorder)
            } else {
                TextField("Invite Code", text: $viewModel.inviteCode)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Button {
                Task {
                    if mode == .create {
                        await viewModel.createGroup()
                    } else {
                        await viewModel.joinGroup()
                    }
                }
            } label: {
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Text(mode == .create ? "Create Group" : "Join Group")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isLoading)

            Button("Back") {
                mode = .none
                viewModel.errorMessage = nil
            }
            .foregroundStyle(.secondary)
        }
    }
}
