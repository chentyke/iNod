import Foundation

public struct VoteResponse: Decodable, Sendable { public let success: Bool; public let vote: ForumVote }
public struct ForumVote: Decodable, Sendable, Identifiable {
    public let id: Int
    public let title: String
    public let uid: Int
    @WebsiteBool public var isPublic: Bool
    @WebsiteBool public var locked: Bool
    @WebsiteBool public var multiple: Bool
    public let items: [VoteItem]
    public var hasVoted: Bool { items.contains { $0.voted == true } }
    public var total: Int? {
        var total = 0
        for item in items {
            guard let count = item.count, count >= 0 else { return nil }
            let (sum, overflow) = total.addingReportingOverflow(count)
            guard !overflow else { return nil }
            total = sum
        }
        return total
    }
}
public struct VoteItem: Decodable, Sendable, Identifiable {
    public let vote_item_id: Int
    public let text: String
    public let count: Int?
    @WebsiteFlag public var voted: Bool?
    public let voters: [Int]?
    public var id: Int { vote_item_id }
}
public struct VotersResponse: Decodable, Sendable { public let success: Bool; public let voters: [Int] }
