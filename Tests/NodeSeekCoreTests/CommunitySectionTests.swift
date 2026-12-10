import Foundation
import Testing
@testable import NodeSeekCore

@Test func luckyDrawUsesTheSharedMillisecondForReadinessAndRound() throws {
    let boundary = Date(timeIntervalSince1970: 1_595_431_080)
    for offset in [-0.0006, -0.0004, 0, 0.0004, 0.0006] {
        let draw = LuckyDraw(postID: 7, revealTime: boundary.addingTimeInterval(offset), count: 1)
        let shared = try #require(LuckyDraw(url: draw.url))
        #expect(draw.milliseconds == shared.milliseconds)
        #expect(draw.round == shared.round)
        #expect(draw.round == (offset < -0.0005 ? 0 : 1))
        #expect(draw.isReadyToReveal(at: boundary) == shared.isReadyToReveal(at: boundary))
        #expect(draw.isReadyToReveal(at: boundary) == (offset < 0.0005))
    }
}

@Test func voteTotalRejectsUnrepresentableCounts() throws {
    func vote(secondCount: Int) throws -> ForumVote {
        let json = """
        {"id":1,"title":"投票","uid":1,"isPublic":true,"locked":true,"multiple":false,"items":[
            {"vote_item_id":1,"text":"A","count":\(Int.max)},
            {"vote_item_id":2,"text":"B","count":\(secondCount)}]}
        """
        return try JSONDecoder().decode(ForumVote.self, from: Data(json.utf8))
    }
    #expect(try vote(secondCount: 0).total == Int.max)
    #expect(try vote(secondCount: 1).total == nil)
    #expect(try vote(secondCount: -1).total == nil)
}

@Test func memberSearchQueryRecognizesDirectUIDsSpaceLinksAndUsernames() {
    #expect(MemberSearchQuery("   ").isEmpty)
    #expect(MemberSearchQuery("@alice_dev") == MemberSearchQuery("alice_dev"))
    #expect(MemberSearchQuery("@alice_dev").directMemberID == nil)
    #expect(MemberSearchQuery("@alice_dev").usernameQuery == "alice_dev")

    let numeric = MemberSearchQuery("9900101")
    #expect(numeric.directMemberID == 9_900_101)
    #expect(numeric.usernameQuery == "9900101")

    let prefixedUID = MemberSearchQuery("UID 9900101")
    #expect(prefixedUID.directMemberID == 9_900_101)
    #expect(prefixedUID.usernameQuery == nil)

    let hashUID = MemberSearchQuery("#9900101")
    #expect(hashUID.directMemberID == 9_900_101)
    #expect(hashUID.usernameQuery == nil)

    let spaceURL = MemberSearchQuery("https://www.nodeseek.com/space/9900101")
    #expect(spaceURL.directMemberID == 9_900_101)
    #expect(spaceURL.usernameQuery == nil)

    let externalURL = MemberSearchQuery("https://evil.test/space/9900101")
    #expect(externalURL.directMemberID == nil)
    #expect(externalURL.usernameQuery == nil)
}

@Test func searchedMemberComputesLevelAndPlainUIDMetadata() {
    let member = SearchedMember(
        member_id: 9_900_101,
        member_name: "alice_dev",
        bio: "  专注网络协议  ",
        coin: 1350
    )
    #expect(member.level == 3)
    #expect(member.trimmedBio == "专注网络协议")
    #expect(member.metadataText == "UID 9900101 · Lv 3")
    #expect(!member.metadataText.contains(","))
    #expect(member.spaceURL.absoluteString == "https://www.nodeseek.com/space/9900101")

    let unknownCoinMember = SearchedMember(member_id: 42, member_name: "guest", bio: "   ", coin: nil)
    #expect(unknownCoinMember.level == nil)
    #expect(unknownCoinMember.trimmedBio == nil)
    #expect(unknownCoinMember.metadataText == "UID 42")
}

@Test func luckyDrawParsesMarkdownLinksPostAddressesAndValidatesInputs() {
    let draw = LuckyDraw(
        postID: 301,
        revealTime: Date(timeIntervalSince1970: 1_700_000_000),
        count: 2,
        firstFloor: 3,
        removeDuplicates: true
    )
    #expect(LuckyDraw.parseInput(draw.url.absoluteString) == .draw(draw))
    #expect(LuckyDraw.parseInput(draw.markdownLink) == .draw(draw))
    #expect(LuckyDraw.parseInput("https://www.nodeseek.com/post-301-2#12") == .post(PostAddress("https://www.nodeseek.com/post-301-2#12")!))
    #expect(LuckyDraw.parseInput("301") == .post(PostAddress("301")!))
    #expect(LuckyDraw.parseInput("https://evil.test/post-301-1") == nil)

    #expect(LuckyDraw.validationMessage(postInput: "", countInput: "1", firstFloorInput: "1") == nil)
    #expect(LuckyDraw.validationMessage(postInput: "not-a-post", countInput: "1", firstFloorInput: "1") != nil)
    #expect(LuckyDraw.validationMessage(postInput: "301", countInput: "0", firstFloorInput: "1") != nil)
    #expect(LuckyDraw.validationMessage(postInput: "301", countInput: "2", firstFloorInput: "0") != nil)
    #expect(LuckyDraw.validationMessage(postInput: "301", countInput: "2", firstFloorInput: "1") == nil)

    let winners = [LuckyFloor(floor_id: 3, member_id: 101, member_name: "林风")]
    #expect(draw.winnersAnnouncement(winners).contains("post-301-1#3"))
    #expect(draw.winnersAnnouncement(winners).contains("@林风"))
    #expect(draw.winnersAnnouncement([]).isEmpty)
}

@Test func rulingRecordExtractsStructuredActionsFloorLocationsAndRecordIDs() throws {
    let json = #"""
    {
      "id": 801,
      "target_member_id": 9900201,
      "target_member_name": "推广小号",
      "admin_member_id": 9900001,
      "admin_member_name": "版务甲",
      "post_id": 301,
      "floor_index": 23,
      "request": "{\"coin\":{\"coin_diff\":-10,\"reason\":\"发布无关推广链接\"},\"hideComment\":{\"status\":true},\"suspend\":{\"status\":true,\"value\":7}}",
      "created_at": "2026-11-17T08:30:00.000Z"
    }
    """#
    let record = try JSONDecoder().decode(RulingRecord.self, from: Data(json.utf8))
    #expect(record.actionItems.map(\.kind) == [.coin, .hideComment, .suspend])
    #expect(record.description == "鸡腿 -10 · 发布无关推广链接\n隐藏内容\n禁言 7 天")

    let location = try #require(record.associatedPostLocation)
    #expect(location.post.id == 301)
    #expect(location.page == 3)
    #expect(location.floor == 23)
    #expect(record.associatedShortLabel == "帖子 #301 · #23")

    #expect(RulingRecord.parseRecordID("#801") == 801)
    #expect(RulingRecord.parseRecordID("id-801") == 801)
    #expect(RulingRecord.parseRecordID("https://www.nodeseek.com/ruling#/id-801") == 801)
    #expect(RulingRecord.parseRecordID("801") == nil)
    #expect(RulingRecord.parseRecordID("alice") == nil)
}

@Test func rulingPageDecodesDetailsWithoutPaginationAndKeepsListTotal() throws {
    let record = #"""
    {
      "id": 801,
      "target_member_id": 9900201,
      "target_member_name": "测试用户",
      "admin_member_id": 9900001,
      "admin_member_name": "测试版务",
      "post_id": -1,
      "floor_index": 0,
      "request": "{}",
      "created_at": "2026-11-17T08:30:00.000Z"
    }
    """#
    let decoder = JSONDecoder()

    let detail = try decoder.decode(RulingPage.self, from: Data(#"{"success":true,"data":[\#(record)]}"#.utf8))
    #expect(detail.data.map(\.id) == [801])
    #expect(detail.total == 1)

    let emptyDetail = try decoder.decode(RulingPage.self, from: Data(#"{"success":true,"data":[]}"#.utf8))
    #expect(emptyDetail.data.isEmpty)
    #expect(emptyDetail.total == 0)

    let list = try decoder.decode(RulingPage.self, from: Data(#"{"success":true,"data":[\#(record)],"total":45}"#.utf8))
    #expect(list.total == 45)
}

@Test func invitationOptionComputesAffordabilityAndShortfall() throws {
    let config = try JSONDecoder().decode(
        InvitationConfig.self,
        from: Data(#"{"payment":{"coin":{"enabled":true,"cost":1000},"stardust":{"enabled":false,"cost":100}}}"#.utf8)
    )
    #expect(config.payment.coin.canAfford(with: 1200))
    #expect(!config.payment.coin.canAfford(with: 650))
    #expect(!config.payment.coin.canAfford(with: nil))
    #expect(config.payment.coin.shortfall(for: 650) == 350)
    #expect(config.payment.coin.shortfall(for: 1000) == nil)
    #expect(!config.payment.stardust.canAfford(with: 500))

    let page = try JSONDecoder().decode(
        InvitationPage.self,
        from: Data(#"{"total":2,"data":[{"code":"A","applied":false,"created_at":""},{"code":"B","applied":true,"created_at":""}]}"#.utf8)
    )
    #expect(page.availableCount == 1)
}
