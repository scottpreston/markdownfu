import Foundation

/// GitHub-style heading anchors: lowercase, punctuation removed, spaces to
/// hyphens, duplicates suffixed `-1`, `-2`, …
struct SlugGenerator {
    private var used: [String: Int] = [:]

    static func base(for text: String) -> String {
        var result = ""
        for scalar in text.lowercased().unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) || scalar == "-" || scalar == "_" {
                result.unicodeScalars.append(scalar)
            } else if scalar == " " {
                result.append("-")
            }
        }
        return result
    }

    mutating func slug(for text: String) -> String {
        let base = Self.base(for: text)
        guard let count = used[base] else {
            used[base] = 0
            return base
        }
        var next = count + 1
        while used["\(base)-\(next)"] != nil { next += 1 }
        used[base] = next
        used["\(base)-\(next)"] = 0
        return "\(base)-\(next)"
    }
}
