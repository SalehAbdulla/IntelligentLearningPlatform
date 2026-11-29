import Foundation

enum CompanionCopy {

    static let offlineTier = "offline"

    static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: "Companion")
    }

    static func format(_ key: String, _ arguments: any CVarArg...) -> String {
        String(format: text(key), locale: .current, arguments: arguments)
    }

    static var homeTitle: String { text("companion.home.title") }
    static var homeSubtitle: String { text("companion.home.subtitle") }
    static var seeOptions: String { text("companion.home.seeOptions") }
    static var tryAsking: String { text("companion.home.tryAsking") }
    static var askPlaceholder: String { text("companion.home.askPlaceholder") }
    static var ask: String { text("companion.home.ask") }
    static var emptyLibrary: String { text("companion.home.emptyLibrary") }
    static var offlineBanner: String { text("companion.home.offline") }
    static var recentTitle: String { text("companion.home.recent") }
    static var savedTitle: String { text("companion.home.saved") }
    static var allMaterials: String { text("companion.home.allMaterials") }
    static var scopeTitle: String { text("companion.home.scopeTitle") }
    static var delete: String { text("companion.home.delete") }
    static var suggestFormulas: String { text("companion.suggest.formulas") }
    static var thinking: String { text("companion.chat.thinking") }
    static var grounded: String { text("companion.chat.grounded") }
    static var notGrounded: String { text("companion.chat.notGrounded") }
    static var noSource: String { text("companion.chat.noSource") }
    static var noSourceHint: String { text("companion.chat.noSourceHint") }
    static var answerFailed: String { text("companion.chat.failed") }
    static var sameAnswerAnyDepth: String { text("companion.chat.anyDepth") }
    static var helpful: String { text("companion.chat.helpful") }
    static var notHelpful: String { text("companion.chat.notHelpful") }
    static var copy: String { text("companion.chat.copy") }
    static var saveNote: String { text("companion.chat.saveNote") }
    static var followUpPlaceholder: String { text("companion.chat.followUp") }
    static var disclaimer: String { text("companion.chat.disclaimer") }
    static var levelLabel: String { text("companion.chat.level") }
    static var source: String { text("companion.source.title") }
    static var openInViewer: String { text("companion.source.open") }
    static var materialMissing: String { text("companion.source.missing") }
    static var confidenceHigh: String { text("companion.source.high") }
    static var confidenceMedium: String { text("companion.source.medium") }
    static var confidenceLow: String { text("companion.source.low") }
    static var ratingTitle: String { text("companion.rating.title") }
    static var ratingIntro: String { text("companion.rating.intro") }
    static var ratingQuestion: String { text("companion.rating.question") }
    static var whatWentWrong: String { text("companion.rating.wrong") }
    static var commentLabel: String { text("companion.rating.comment") }
    static var commentPlaceholder: String { text("companion.rating.commentPlaceholder") }
    static var submitFeedback: String { text("companion.rating.submit") }
    static var fallbackTitle: String { text("companion.fallback.title") }
    static var fallbackHeadline: String { text("companion.fallback.headline") }
    static var fallbackBody: String { text("companion.fallback.body") }
    static var useCloud: String { text("companion.fallback.cloud") }
    static var useCloudDetail: String { text("companion.fallback.cloudDetail") }
    static var recommended: String { text("companion.fallback.recommended") }
    static var continueOffline: String { text("companion.fallback.offline") }
    static var continueOfflineDetail: String { text("companion.fallback.offlineDetail") }
    static var fallbackFooter: String { text("companion.fallback.footer") }
    static var engineMenu: String { text("companion.engine.menu") }
    static var citationHint: String { text("companion.chat.citeHint") }
    static var copied: String { text("companion.chat.copied") }
    static var scopeHint: String { text("companion.home.scopeHint") }
    static var pathTitle: String { text("companion.path.title") }
    static var pathSubtitle: String { text("companion.path.subtitle") }
    static var pathNoWeakTopics: String { text("companion.path.noWeak") }
    static var pathEmpty: String { text("companion.path.empty") }
    static var pathAddAll: String { text("companion.path.addAll") }
    static var pathAdded: String { text("companion.path.added") }
    static var weakTopicsTitle: String { text("companion.path.weakTitle") }
    static var voiceTitle: String { text("companion.voice.title") }
    static var voiceSubtitle: String { text("companion.voice.subtitle") }
    static var voiceEmpty: String { text("companion.voice.empty") }
    static var voiceStart: String { text("companion.voice.start") }
    static var voiceAgain: String { text("companion.voice.again") }
    static var voiceDone: String { text("companion.voice.done") }
    static var voiceAnswerPlaceholder: String { text("companion.voice.answerPlaceholder") }
    static var voiceCommandPlaceholder: String { text("companion.voice.commandPlaceholder") }
    static var voiceHint: String { text("companion.voice.hint") }
    static var voiceRepeat: String { text("companion.voice.repeat") }
    static var voiceNext: String { text("companion.voice.next") }
    static var voiceStop: String { text("companion.voice.stop") }
    static var voiceCorrect: String { text("companion.voice.correct") }

    static func scopeLabel(_ materials: Int, _ pages: Int) -> String { format("companion.home.scope", materials, pages) }
    static func suggestExplain(_ title: String) -> String { format("companion.suggest.explain", title) }
    static func suggestQuiz(_ title: String) -> String { format("companion.suggest.quiz", title) }
    static func suggestCompare(_ first: String, _ second: String) -> String { format("companion.suggest.compare", first, second) }
    static func weakTopics(_ count: Int) -> String { format("companion.home.weakTopics", count) }
    static func citeChip(_ label: String) -> String { format("companion.chat.cite", label) }
    static func citationAccessibility(_ title: String, _ page: String) -> String { format("companion.chat.citeA11y", title, page) }
    static func sourceLine(_ title: String, _ page: String) -> String { format("companion.source.line", title, page) }
    static func relevance(_ score: Double, _ confidence: String) -> String { format("companion.source.relevance", score, confidence) }
    static func pageLabel(_ page: Int) -> String { format("companion.source.page", page) }
    static func stars(_ count: Int) -> String { format("companion.rating.stars", count) }
    static func ratingValue(_ value: Int) -> String { format("companion.rating.value", value) }
    static func pathTotal(_ minutes: Int) -> String { format("companion.path.total", minutes) }
    static func minutes(_ minutes: Int) -> String { format("companion.path.minutes", minutes) }
    static func percent(_ value: Int) -> String { format("companion.percent", value) }
    static func voiceProgress(_ current: Int, _ total: Int) -> String { format("companion.voice.progress", current, total) }
    static func voicePartial(_ answer: String) -> String { format("companion.voice.partial", answer) }
    static func voiceWrong(_ answer: String) -> String { format("companion.voice.wrong", answer) }
    static func voiceFinished(_ score: String) -> String { format("companion.voice.finished", score) }

    static func levelTitle(_ level: AnswerLevel) -> String { text("companion.level.\(level.rawValue)") }
    static func reasonTitle(_ reason: FeedbackReason) -> String { text("companion.reason.\(reason.rawValue)") }
    static func engineChoiceTitle(_ choice: CompanionEngineChoice) -> String { text("companion.engineChoice.\(choice.rawValue)") }
    static func stepTitle(_ step: StudyStep) -> String { format("companion.step.\(step.activity.rawValue)", step.topic) }

    static func engineLabel(_ tier: String) -> String {
        switch tier {
        case offlineTier: text("companion.engine.offline")
        case AITier.onDevice.rawValue: text("companion.engine.onDevice")
        default: text("companion.engine.cloud")
        }
    }
}
