import SwiftUI

struct HomeView: View {
    @State private var viewModel = FamilyViewModel()

    var body: some View {
        Group {
            if viewModel.isSetUp {
                FamilyDashboardView(viewModel: viewModel)
            } else {
                SetupView(viewModel: viewModel)
            }
        }
    }
}
