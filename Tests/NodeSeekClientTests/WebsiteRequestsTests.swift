import Foundation
import NodeSeekCore
import Testing
@testable import NodeSeekClient

@Test func accountPagesKeepTheirAudienceAndRefreshInterval() {
    let cases: [(AccountResource, String, Bool, Double)] = [
        (.content(.topics, userID: 7, page: 2), "/api/content/list-discussions?uid=7&page=2", true, 30),
        (.content(.replies, userID: 7, page: 0), "/api/content/list-comments?uid=7&page=1", true, 30),
        (.content(.collections, userID: 7, page: 2), "/api/statistics/list-collection?page=2", false, 30),
        (.notices(.replies), "/api/notification/reply-to-me/list", false, 5),
        (.notices(.mentions), "/api/notification/at-me/list", false, 5),
        (.messages, "/api/notification/message/list", false, 5),
        (.conversation(7), "/api/notification/message/with/7", false, 5),
        (.credit(2), "/api/account/credit/page-2", false, 30),
        (.stardust(userID: 7, cursor: 80), "/api/stardust/list?member_id=7&count=10&before_id=80", false, 30),
        (.attendance(2), "/api/attendance/board?page=2", false, 15),
        (.profile(7), "/api/account/getInfo/7?readme=1", true, 120),
        (.editableProfile(7), "/api/account/getInfo/7?readme=1&signature=1", false, 120),
        (.security, "/api/account/otp-status", false, 120),
        (.blocks, "/api/block-list/list", false, 120),
        (.homepage, "/api/homepage", false, 120)
    ]
    for (resource, path, isPublic, seconds) in cases {
        #expect(resource.path == path)
        #expect(resource.isPublic == isPublic)
        #expect(resource.lifetime == seconds)
    }
}

@Test func websiteResourceEncodesSearchAndPreservesLedgerFilters() throws {
    let search = WebsiteResource.memberSearch("a/b?#%")
    #expect(search.path == "/api/account/find/a%2Fb%3F%23%25")
    let resource = WebsiteResource.stardust(memberID: 4, type: "transfer", reference: "002", peer: "7", beforeID: 80)
    let query = try #require(URLComponents(string: resource.path)?.queryItems)
    #expect(Dictionary(uniqueKeysWithValues: query.map { ($0.name, $0.value) }) == [
        "member_id": "4", "count": "10", "type": "transfer", "ref_id": "002", "peer_id": "7", "before_id": "80"
    ])
    #expect(resource.requiresLogin)
    let unfiltered = WebsiteResource.stardust(memberID: 4, filter: StardustFilter())
    #expect(unfiltered.path == "/api/stardust/list?member_id=4&count=10")
    let filteredFromSpaceLink = WebsiteResource.stardust(
        memberID: 4,
        filter: StardustFilter(type: "upvote", peer: "https://www.nodeseek.com/space/99", reference: " 108 "),
        beforeID: 42
    )
    let filteredQuery = try #require(URLComponents(string: filteredFromSpaceLink.path)?.queryItems)
    #expect(Dictionary(uniqueKeysWithValues: filteredQuery.map { ($0.name, $0.value) }) == [
        "member_id": "4", "count": "10", "type": "upvote", "ref_id": "108", "peer_id": "99", "before_id": "42"
    ])
    #expect(!WebsiteResource.vote(5).requiresLogin)
}

@Test func dailyProgressResourceTargetsTodayEndpointAndRequiresSignIn() {
    let resource = WebsiteResource.dailyProgress
    #expect(resource.path == "/api/progress/today")
    #expect(resource.requiresLogin)
}

@Test func websiteActionsKeepTheExistingWriteFormats() throws {
    let categories = try JSONDecoder().decode([HomepageCategory].self, from: Data(#"[{"id":"tech","title":"技术","enabled":true}]"#.utf8))
    let homepage = WebsiteAction.saveHomepage(categories).request
    #expect(homepage.path == "/api/homepage")
    let entries = try #require(homepage.body["data"] as? [[String: Any]])
    #expect(entries.first?["category"] as? String == "tech")
    #expect(entries.first?["showInIndex"] as? Bool == true)
    #expect(!WebsiteAction.prepareTransfer(recipientID: 5).request.changesData)
    #expect(WebsiteAction.attend(random: false).request.path == "/api/attendance?random=false")
    #expect(WebsiteAction.attend(random: true).request.path == "/api/attendance?random=true")
    #expect(AccountResource.attendance(0).path == "/api/attendance/board?page=1")
    #expect(WebsiteResource.otpStatus.path == "/api/account/otp-status")

    let profileUpdate = WebsiteAction.updateProfile(bio: "简介", signature: "签名", readme: "# 介绍").request
    #expect(profileUpdate.path == "/api/account/introduction")
    #expect(profileUpdate.body["bio"] as? String == "简介")
    #expect(profileUpdate.body["signature"] as? String == "签名")
    #expect(profileUpdate.body["readme"] as? String == "# 介绍")
    #expect(profileUpdate.changesData)

    let block = WebsiteAction.block(name: "spammer").request
    #expect(block.path == "/api/block-list/add")
    #expect(block.body["block_member_name"] as? String == "spammer")
    let unblock = WebsiteAction.unblock(memberID: 88).request
    #expect(unblock.path == "/api/block-list/del")
    #expect(unblock.body["block_member_id"] as? Int == 88)

    let passwordChange = WebsiteAction.changePassword(old: "old_pass1", new: "new_pass2").request
    #expect(passwordChange.path == "/api/account/changePassword")
    #expect(passwordChange.body["oldPassword"] as? String == "old_pass1")
    #expect(passwordChange.body["password"] as? String == "new_pass2")

    let otpEnable = WebsiteAction.otp(enable: true, password: "secret").request
    #expect(otpEnable.path == "/api/account/otp")
    #expect(otpEnable.body["action"] as? String == "create")
    let otpDisable = WebsiteAction.otp(enable: false, password: "secret").request
    #expect(otpDisable.body["action"] as? String == "remove")

    #expect(WebsiteAction.unbindTelegram.request.path == "/api/account/unbind-telegram")
    #expect(!WebsiteAction.readWebsitePreferences.request.changesData)
    #expect(WebsiteAction.saveFestiveStyle(true).request.body["enable_festivous_style"] as? Bool == true)
    #expect(WebsiteAction.saveWebsiteStyle("body {}").request.body["style"] as? String == "body {}")
}

@Test func missingThreadUsesTheListedRankAndConfirmedAccount() throws {
    let decoder = JSONDecoder()
    var post = try decoder.decode(PostSummary.self, from: Data(#"""
    {"id":123,"title":"有阅读限制的帖子","author":"楼主","authorID":1,"avatar":"",
     "category":"日常","categoryKey":"daily","views":1,"replies":0,"activityDate":"","pinned":false,"rank":1}
    """#.utf8))
    func authentication(_ json: String) throws -> AuthenticationSnapshot {
        try decoder.decode(AuthenticationSnapshot.self, from: Data(json.utf8))
    }

    let guest = try authentication(#"{"ready":true,"user":null}"#)
    let lowLevel = try authentication(#"{"ready":true,"user":{"id":2,"name":"读者","coins":0}}"#)
    let eligible = try authentication(#"{"ready":true,"user":{"id":2,"name":"读者","coins":100}}"#)
    let author = try authentication(#"{"ready":true,"user":{"id":1,"name":"楼主","coins":0}}"#)
    let unknownLevel = try authentication(#"{"ready":true,"user":{"id":2,"name":"读者"}}"#)
    let unconfirmed = try authentication(#"{"ready":false,"user":null}"#)
    #expect(PostAccessError.forMissingPost(post, authentication: guest) == .signInRequired)
    #expect(PostAccessError.forMissingPost(post, authentication: lowLevel) == .levelRequired(1))
    #expect(PostAccessError.forMissingPost(post, authentication: eligible) == nil)
    #expect(PostAccessError.forMissingPost(post, authentication: author) == nil)
    #expect(PostAccessError.forMissingPost(post, authentication: unknownLevel) == nil)
    #expect(PostAccessError.forMissingPost(post, authentication: unconfirmed) == nil)

    post.rank = 255
    #expect(PostAccessError.forMissingPost(post, authentication: lowLevel) == nil)
    post.rank = nil
    #expect(PostAccessError.forMissingPost(post, authentication: guest) == nil)
}
