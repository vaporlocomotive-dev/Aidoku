import AidokuRunner
import Testing
import UIKit
@testable import Aidoku

@Suite(.serialized) @MainActor
struct ReaderWebtoonLifecycleTests {
    @Test func malformedChapterNumbersDoNotCrashTransitionLabels() {
        let view = ReaderInfoPageView(type: .next)
        #expect(view.chapterDifference(higherChapterNumber: 12.5, lowerChapterNumber: 9.2) == 3)
        for number in [Float.infinity, -.infinity, .nan, .greatestFiniteMagnitude] {
            #expect(view.chapterDifference(higherChapterNumber: number, lowerChapterNumber: 1) == 0)
            #expect(view.chapterDifference(higherChapterNumber: 1, lowerChapterNumber: number) == 0)
        }
    }

    @Test func navigationBeforeChapterHasLoadedIsSafe() {
        let controller = ReaderPagedViewController(source: nil,
            manga: AidokuRunner.Manga(sourceKey: "test", key: "manga", title: "Test"),
            temporaryPageStore: ReaderTemporaryPageStore())
        controller.move(toPage: 1, animated: false)
    }

    @Test func autoScrollClaimsAndRestoresIdleTimer() {
        let app = UIApplication.shared
        let original = app.isIdleTimerDisabled
        defer { app.isIdleTimerDisabled = original }
        app.isIdleTimerDisabled = false
        let controller = makeWebtoonController()
        defer { controller.stopAutoScroll() }

        controller.toggleAutoScroll()
        #expect(controller.isAutoScrolling)
        #expect(app.isIdleTimerDisabled)

        controller.stopAutoScroll()
        #expect(!controller.isAutoScrolling)
        #expect(!app.isIdleTimerDisabled)
    }

    @Test func autoScrollPreservesExistingIdleTimerDisable() {
        let app = UIApplication.shared
        let original = app.isIdleTimerDisabled
        defer { app.isIdleTimerDisabled = original }
        app.isIdleTimerDisabled = true
        let controller = makeWebtoonController()
        defer { controller.stopAutoScroll() }

        controller.toggleAutoScroll()
        #expect(controller.isAutoScrolling)
        #expect(app.isIdleTimerDisabled)

        controller.stopAutoScroll()
        #expect(app.isIdleTimerDisabled)
    }

    @Test func lifecycleTriggersStopAutoScrollAndRestoreIdleTimer() {
        let app = UIApplication.shared
        let original = app.isIdleTimerDisabled
        defer { app.isIdleTimerDisabled = original }
        app.isIdleTimerDisabled = false

        let disappearing = makeWebtoonController()
        disappearing.toggleAutoScroll()
        disappearing.viewWillDisappear(false)
        #expect(!disappearing.isAutoScrolling)
        #expect(!app.isIdleTimerDisabled)

        let hidden = makeWebtoonController()
        hidden.toggleAutoScroll()
        hidden.viewDidDisappear(false)
        #expect(!hidden.isAutoScrolling)
        #expect(!app.isIdleTimerDisabled)

        let cancelled = makeWebtoonController()
        cancelled.toggleAutoScroll()
        cancelled.cancelPendingChapterLoads()
        #expect(!cancelled.isAutoScrolling)
        #expect(!app.isIdleTimerDisabled)
    }

    @Test func deinitWhileAutoScrollingRestoresIdleTimer() {
        let app = UIApplication.shared
        let original = app.isIdleTimerDisabled
        defer { app.isIdleTimerDisabled = original }
        app.isIdleTimerDisabled = false

        var controller: ReaderWebtoonViewController? = makeWebtoonController()
        controller?.toggleAutoScroll()
        #expect(app.isIdleTimerDisabled)
        controller = nil
        #expect(!app.isIdleTimerDisabled)
    }

    private func makeWebtoonController() -> ReaderWebtoonViewController {
        ReaderWebtoonViewController(
            source: nil,
            manga: AidokuRunner.Manga(sourceKey: "test", key: "manga", title: "Test"),
            temporaryPageStore: ReaderTemporaryPageStore()
        )
    }
}
