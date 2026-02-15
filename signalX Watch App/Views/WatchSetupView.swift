import SwiftUI

struct WatchSetupView: View {
    @Bindable var viewModel: WatchViewModel
    @State private var name = ""
    @State private var inviteCode = ""
    @State private var isJoining = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Image(systemName: "heart.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.red)

                Text("signalX")
                    .font(.headline)

                TextField("Your Name", text: $name)
                    .textContentType(.name)

                TextField("Invite Code", text: $inviteCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.red)
                }

                Button {
                    isJoining = true
                    Task {
                        _ = await viewModel.joinGroup(name: name, inviteCode: inviteCode)
                        isJoining = false
                    }
                } label: {
                    if isJoining {
                        ProgressView()
                    } else {
                        Text("Join Group")
                    }
                }
                .disabled(isJoining || name.isEmpty || inviteCode.isEmpty)
            }
            .padding()
        }
        .navigationTitle("Setup")
    }
}
