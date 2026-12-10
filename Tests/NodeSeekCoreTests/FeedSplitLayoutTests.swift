import Testing
@testable import NodeSeekCore

@Test func feedSplitActivatesOnlyOnWideSupportedContainers() {
    #expect(FeedSplitLayout.usesSplit(width: 744, supportsSplit: true, isCompact: false))
    #expect(FeedSplitLayout.usesSplit(width: 820, supportsSplit: true, isCompact: false))
    #expect(FeedSplitLayout.usesSplit(width: 1032, supportsSplit: true, isCompact: false))
    #expect(FeedSplitLayout.usesSplit(width: 1376, supportsSplit: true, isCompact: false))
    #expect(FeedSplitLayout.usesSplit(width: 720, supportsSplit: true, isCompact: false))

    #expect(!FeedSplitLayout.usesSplit(width: 719, supportsSplit: true, isCompact: false))
    #expect(!FeedSplitLayout.usesSplit(width: 678, supportsSplit: true, isCompact: false))
    #expect(!FeedSplitLayout.usesSplit(width: 375, supportsSplit: true, isCompact: false))
    #expect(!FeedSplitLayout.usesSplit(width: 1032, supportsSplit: true, isCompact: true))
    #expect(!FeedSplitLayout.usesSplit(width: 1376, supportsSplit: false, isCompact: false))
}

@Test func feedSplitPaneWidthsClampAndPartitionContainerCleanly() {
    #expect(FeedSplitLayout.feedPaneWidth(forTotalWidth: 744) == 336)
    #expect(FeedSplitLayout.detailPaneWidth(forTotalWidth: 744) == 407.5)
    #expect(FeedSplitLayout.feedPaneWidth(forTotalWidth: 820) == 336)
    #expect(FeedSplitLayout.detailPaneWidth(forTotalWidth: 820) == 483.5)

    #expect(FeedSplitLayout.feedPaneWidth(forTotalWidth: 1032) == 392)
    #expect(FeedSplitLayout.detailPaneWidth(forTotalWidth: 1032) == 639.5)

    #expect(FeedSplitLayout.feedPaneWidth(forTotalWidth: 1056) == 400)
    #expect(FeedSplitLayout.detailPaneWidth(forTotalWidth: 1056) == 655.5)
    #expect(FeedSplitLayout.feedPaneWidth(forTotalWidth: 1376) == 400)
    #expect(FeedSplitLayout.detailPaneWidth(forTotalWidth: 1376) == 975.5)

    for totalWidth in [720.0, 744.0, 820.0, 900.0, 1032.0, 1180.0, 1376.0] {
        let sum = FeedSplitLayout.feedPaneWidth(forTotalWidth: totalWidth)
            + FeedSplitLayout.dividerWidth
            + FeedSplitLayout.detailPaneWidth(forTotalWidth: totalWidth)
        #expect(sum == totalWidth)
    }
}
