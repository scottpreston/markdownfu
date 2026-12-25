import SwiftUI

struct ErrorView: View {
    let failure: LoadFailure
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text(failure.title)
                .font(.title2)
                .bold()
                .multilineTextAlignment(.center)
            if let detail = failure.detail {
                Text(detail)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 440)
                    .textSelection(.enabled)
            }
            Button("Try Again", action: retry)
                .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }
}
