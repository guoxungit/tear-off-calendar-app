import Foundation

struct CommandTextNormalizer {
    func normalize(_ rawText: String) -> String {
        var text = rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? rawText

        text = text
            .replacingOccurrences(of: "礼拜", with: "星期")
            .replacingOccurrences(of: "周", with: "星期")
            .replacingOccurrences(of: "号", with: "日")

        text = normalizeChineseYears(in: text)
        text = normalizeChineseDateNumbers(in: text)
        text = collapseWhitespace(in: text)
        return text
    }

    private func normalizeChineseYears(in text: String) -> String {
        replaceMatches(
            pattern: "([零〇一二两三四五六七八九]{4})年",
            in: text
        ) { groups in
            guard let year = Self.chineseDigitsToNumber(groups[0]) else {
                return nil
            }
            return "\(year)年"
        }
    }

    private func normalizeChineseDateNumbers(in text: String) -> String {
        replaceMatches(
            pattern: "([零〇一二两三四五六七八九十]{1,4})(月|日)",
            in: text
        ) { groups in
            guard groups.count == 2,
                  let number = Self.chineseNumberToInt(groups[0]) else {
                return nil
            }
            return "\(number)\(groups[1])"
        }
    }

    private func collapseWhitespace(in text: String) -> String {
        replaceMatches(pattern: "\\s+", in: text) { _ in "" }
    }

    private func replaceMatches(
        pattern: String,
        in text: String,
        transform: ([String]) -> String?
    ) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return text
        }

        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length)).reversed()
        var result = text

        for match in matches {
            let groups = (1..<match.numberOfRanges).compactMap { index -> String? in
                let range = match.range(at: index)
                guard range.location != NSNotFound else {
                    return nil
                }
                return nsText.substring(with: range)
            }

            guard let replacement = transform(groups),
                  let range = Range(match.range, in: result) else {
                continue
            }
            result.replaceSubrange(range, with: replacement)
        }

        return result
    }

    static func chineseDigitsToNumber(_ text: String) -> Int? {
        var output = ""
        for character in text {
            guard let digit = chineseDigitMap[character] else {
                return nil
            }
            output.append(String(digit))
        }
        return Int(output)
    }

    static func chineseNumberToInt(_ text: String) -> Int? {
        if let value = Int(text) {
            return value
        }

        if let direct = chineseDigitsToNumber(text) {
            return direct
        }

        if text == "十" {
            return 10
        }

        let parts = text.split(separator: "十", omittingEmptySubsequences: false)
        guard parts.count == 2 else {
            return nil
        }

        let tens = parts[0].isEmpty ? 1 : chineseDigitsToNumber(String(parts[0]))
        let ones = parts[1].isEmpty ? 0 : chineseDigitsToNumber(String(parts[1]))

        guard let tens, let ones else {
            return nil
        }
        return tens * 10 + ones
    }

    private static let chineseDigitMap: [Character: Int] = [
        "零": 0,
        "〇": 0,
        "一": 1,
        "二": 2,
        "两": 2,
        "三": 3,
        "四": 4,
        "五": 5,
        "六": 6,
        "七": 7,
        "八": 8,
        "九": 9
    ]
}
