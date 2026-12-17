import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void

    private struct Page: Identifiable {
        let id: Int
        let symbol: String?
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
    }

    private let pages = [
        Page(id: 0, symbol: nil, title: "Meet your plant doctor", detail: "Scan a leaf to see what may be wrong, with clear steps to help your plant recover."),
        Page(id: 1, symbol: "camera.viewfinder", title: "Take a good photo", detail: "Use one leaf, fill the frame, and shoot in bright, even light. A plain background works best."),
        Page(id: 2, symbol: "lock.shield", title: "Private by design", detail: "Every photo is analyzed on your iPhone. Nothing is uploaded, and no internet is needed."),
    ]

    /// Optional because `scrollPosition` reports `nil` while it is settling.
    @State private var current: Int? = 0
    private var page: Int { current ?? 0 }
    private var isLastPage: Bool { page == pages.count - 1 }

    var body: some View {
        VStack(spacing: 24) {
            Button("Skip", action: onFinish)
                .frame(minWidth: 44, minHeight: 44)
                .opacity(isLastPage ? 0 : 1)
                .disabled(isLastPage)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, 20)
                .accessibilityIdentifier("skipOnboarding")

            // A paging scroll view mirrors correctly in Urdu, which a page-style TabView does not.
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(pages) { page in
                        pageView(page).containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $current)
            .scrollIndicators(.hidden)

            dots

            Button {
                if isLastPage { onFinish() } else { withAnimation { current = page + 1 } }
            } label: {
                Text(isLastPage ? "Get Started" : "Continue").font(.headline).frame(maxWidth: .infinity, minHeight: 34)
            }
            .primaryButton()
            .padding(.horizontal, 20)
            .accessibilityIdentifier("continueOnboarding")
        }
        .padding(.vertical, 16)
        .appBackground()
        .interactiveDismissDisabled()
    }

    private func pageView(_ page: Page) -> some View {
        // Scrolls only when very large text needs more room than the screen has.
        ViewThatFits(in: .vertical) {
            pageContent(page)
            ScrollView { pageContent(page) }
        }
        .frame(maxHeight: .infinity)
    }

    private func pageContent(_ page: Page) -> some View {
        VStack(spacing: 18) {
            Group {
                if let symbol = page.symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 76, weight: .medium))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 180, height: 180)
                        .glassControl(in: RoundedRectangle(cornerRadius: 48, style: .continuous))
                } else {
                    Image("LaunchPlant").resizable().scaledToFit().frame(height: 240)
                }
            }
            .accessibilityHidden(true)
            .padding(.bottom, 12)
            Text(page.title).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
            Text(page.detail).font(.title3).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 28)
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(pages) { item in
                Capsule()
                    .fill(Theme.accent.opacity(item.id == page ? 1 : 0.25))
                    .frame(width: item.id == page ? 24 : 8, height: 8)
            }
        }
        .animation(.snappy, value: page)
        .accessibilityElement()
        .accessibilityLabel(Text("Page \(page + 1) of \(pages.count)"))
    }
}
