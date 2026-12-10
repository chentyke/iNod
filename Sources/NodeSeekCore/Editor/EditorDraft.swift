import Foundation

public struct EditorDraft: Codable, Equatable, Sendable {
    public var title: String
    public var content: String
    public var category: String
    public var rank: Int
    public var target: ThreadReplyTarget?
    private var attachments: [URL]?

    public var images: [URL] {
        get { attachments ?? [] }
        set { attachments = newValue.isEmpty ? nil : newValue }
    }

    public init(title: String = "", content: String = "", category: String = "daily", rank: Int = 0) {
        self.title = title; self.content = content; self.category = category; self.rank = rank
    }
    public mutating func appendHostedImage(_ url: URL) {
        content += "\n\(HostedImageLinkFormat.markdown.text(for: url))\n"
    }

    public func validation(for mode: EditorMode) -> String? {
        if mode.editsTitle && title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "请填写帖子标题。" }
        if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            guard case .reply = mode, !images.isEmpty else { return "请填写正文。" }
        }
        if mode == .newPost && category.isEmpty { return "请选择版块。" }
        if mode.editsTitle && !(0...6).contains(rank) && rank != 255 { return "请选择有效的阅读限制。" }
        return nil
    }
    public func body(for mode: EditorMode) -> [String: Any] {
        var body: [String: Any] = ["mode": mode.rawValue, "content": content]
        switch mode {
        case .newPost: body["title"] = title; body["category"] = category; body["rank"] = rank
        case .reply(let id):
            // Keep user-written Markdown separate from the reply controls until submission.
            var markdown = (target?.reference(postID: id) ?? "") + content
            for url in images { markdown += "\n\(HostedImageLinkFormat.markdown.text(for: url))\n" }
            body["postId"] = id
            body["content"] = markdown
        case .editPost(let id, _): body["postId"] = id; body["title"] = title; body["rank"] = rank
        case .editComment(let id): body["commentId"] = id
        }
        return body
    }
    public static func key(ownerID: Int, mode: EditorMode) -> String { "editor-draft-\(ownerID)-\(mode.rawValue)-\(mode.targetID)" }
    public static func replyReference(postID: Int, floor: Int, name: String, quote: String? = nil) -> String {
        let url = PostAddress.floorURL(postID: postID, floor: floor)
        let reference = "@\(name) [#\(floor)](\(url.absoluteString)) "
        guard let quote else { return reference }
        return reference + "\n\n" + quote.components(separatedBy: .newlines).map { "> " + $0 }.joined(separator: "\n") + "\n\n"
    }
}

public struct ThreadReplyTarget: Codable, Equatable, Sendable {
    public let name: String
    public let floor: Int
    public let quote: String?

    public init(name: String, floor: Int, quote: String? = nil) {
        self.name = name
        self.floor = floor
        self.quote = quote
    }

    public func reference(postID: Int) -> String {
        EditorDraft.replyReference(postID: postID, floor: floor, name: name, quote: quote)
    }
}
