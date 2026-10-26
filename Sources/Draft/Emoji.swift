import Foundation

// GitHub's :shortcode: names for emoji, from gemoji (Resources/Emoji/shortcodes.tsv: one "name<TAB>emoji" per line).
enum Emoji {
    static let shortcodes: [String: String] = {
        guard let url = Bundle.main.url(forResource: "shortcodes", withExtension: "tsv", subdirectory: "Emoji"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [:] }
        var map: [String: String] = [:]
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: "\t")
            if parts.count == 2 { map[String(parts[0])] = String(parts[1]) }
        }
        return map
    }()
}
