import Foundation
import Testing
@testable import Aidoku

@Suite struct PageTrackerQueueTests {
    private func update(chapter: String, page: Int, failures: Int = 0) -> PageTrackUpdate {
        PageTrackUpdate(
            trackerId: "komga",
            trackId: "series",
            chapterId: .init(sourceKey: "source", mangaKey: "manga", chapterKey: chapter),
            progress: .init(completed: false, page: page),
            failCount: failures
        )
    }

    @Test func acknowledgesOnlyTheProgressActuallySent() {
        let sent = update(chapter: "1", page: 2)
        let other = update(chapter: "2", page: 1)
        let newer = update(chapter: "1", page: 3)

        let afterUnexpectedReply = PageTrackUpdate.reconcile(
            pending: [other, newer],
            sent: [sent],
            failed: []
        )
        #expect(afterUnexpectedReply == [other, newer])

        let afterSent = PageTrackUpdate.reconcile(
            pending: afterUnexpectedReply,
            sent: [other, newer],
            failed: []
        )
        #expect(afterSent.isEmpty)
    }

    @Test func retriesOnlyFailuresThatHaveNotBeenReplaced() throws {
        let sent = update(chapter: "1", page: 2)
        let newer = update(chapter: "1", page: 3)
        let failed = update(chapter: "2", page: 7)
        let staleRetry = update(chapter: "1", page: 2, failures: 1)
        let retry = update(chapter: "2", page: 7, failures: 1)

        let reconciled = PageTrackUpdate.reconcile(
            pending: [failed, newer],
            sent: [sent, failed],
            failed: [staleRetry, retry]
        )
        #expect(reconciled == [retry, newer])

        let persisted = try JSONEncoder().encode(reconciled)
        let restored = try JSONDecoder().decode([PageTrackUpdate].self, from: persisted)
        #expect(restored == [retry, newer])
    }

    @Test func reconcileDropsUpdateWhenFailureIsRetired() {
        let exhausted = update(chapter: "1", page: 2, failures: 2)

        let reconciled = PageTrackUpdate.reconcile(
            pending: [exhausted],
            sent: [exhausted],
            failed: []
        )
        #expect(reconciled.isEmpty)
    }

    @Test func mergingReplacesPendingProgressByKeyInLatestArrivalOrder() {
        let first = update(chapter: "1", page: 1)
        let second = update(chapter: "2", page: 1)
        let newer = update(chapter: "1", page: 2)

        let merged = PageTrackUpdate.merging(pending: [first, second], updates: [newer])
        #expect(merged == [second, newer])
    }
}
