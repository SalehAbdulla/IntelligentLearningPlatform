import Foundation
import Testing
@testable import StudyForge

@Suite("Summary material limits (F03 · size checks)")
@MainActor
struct SummaryMaterialLimitsTests {

    private func words(_ count: Int) -> String {
        Array(repeating: "tree", count: count).joined(separator: " ")
    }

    private func model(text: String, pages: Int? = nil) -> SummaryScreensViewModel {
        SummaryScreensViewModel(
            material: Material(title: "Lecture 4, Trees", source: .pdf, text: text, pageCount: pages),
            router: AIRouter(
                providers: [.firebaseAI: MockProvider(tier: .firebaseAI, latency: .zero)],
                governor: AICostGovernor()
            ),
            store: InMemorySummaryStore(),
            cache: SummaryResponseCache()
        )
    }

    @Test("A material over the word limit is refused before generating")
    func tooManyWordsIsRefused() {
        let viewModel = model(text: words(SummaryLimits.maximumSourceWords + 1))

        #expect(viewModel.materialError == SummaryCopy.materialLong(
            maximum: SummaryLimits.maximumSourceWords,
            actual: SummaryLimits.maximumSourceWords + 1
        ))
        #expect(viewModel.canGenerate == false)
        #expect(viewModel.generate() == nil)
    }

    @Test("A material exactly at the word limit is accepted but flagged as near it")
    func atTheLimitIsAccepted() {
        let viewModel = model(text: words(SummaryLimits.maximumSourceWords))

        #expect(viewModel.materialError == nil)
        #expect(viewModel.canGenerate)
        #expect(viewModel.isMaterialNearLimit)
    }

    @Test("A PDF with too many pages is refused even when its words fit")
    func tooManyPagesIsRefused() {
        let viewModel = model(text: words(500), pages: SummaryLimits.maximumSourcePages + 1)

        #expect(viewModel.materialError == SummaryCopy.materialTooManyPages(
            maximum: SummaryLimits.maximumSourcePages,
            actual: SummaryLimits.maximumSourcePages + 1
        ))
        #expect(viewModel.canGenerate == false)
    }

    @Test("A normal material passes and is not flagged")
    func normalMaterialPasses() {
        let viewModel = model(text: words(1_200), pages: 12)

        #expect(viewModel.materialError == nil)
        #expect(viewModel.isMaterialNearLimit == false)
        #expect(viewModel.materialSizeLine == SummaryCopy.materialSize(words: 1_200, pages: 12))
    }

    @Test("The size line leaves out pages when the material has none")
    func sizeLineWithoutPages() {
        let viewModel = model(text: words(300))

        #expect(viewModel.materialSizeLine == SummaryCopy.materialSize(words: 300, pages: nil))
        #expect(viewModel.materialSizeLine.contains("pages") == false)
    }
}
