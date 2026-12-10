import Foundation
import NodeSeekCore

extension ThreadReplyTarget {
    var excerpt: String? {
        quote.map { source in
            let sample = String(source.prefix(512))
            let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
            let rendered = try? AttributedString(markdown: sample, options: options)
            let text = rendered.map { String($0.characters) } ?? sample
            return text.replacingOccurrences(of: "\u{fffc}", with: "图片")
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        }
    }
}

enum ThreadReplyRequest: Equatable {
    case write
    case respond(ThreadReplyTarget)
}
