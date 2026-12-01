import Foundation

// MARK: - API RESPONSE MODEL

struct TriviaAPIResponse: Decodable {
    let responseCode: Int
    let results: [TriviaQuestion]

    enum CodingKeys: String, CodingKey {
        case responseCode = "response_code"
        case results
    }
}

// MARK: - TRIVIA QUESTION MODEL

struct TriviaQuestion: Decodable {

    let category: String
    let type: String
    let difficulty: String
    let question: String
    let correctAnswer: String
    let incorrectAnswers: [String]

    enum CodingKeys: String, CodingKey {
        case category
        case type
        case difficulty
        case question
        case correctAnswer = "correct_answer"
        case incorrectAnswers = "incorrect_answers"
    }

    var decodedCategory: String {
        category.decodedHTML
    }

    var decodedQuestion: String {
        question.decodedHTML
    }

    var decodedCorrectAnswer: String {
        correctAnswer.decodedHTML
    }

    var decodedIncorrectAnswers: [String] {
        incorrectAnswers.map { $0.decodedHTML }
    }
}

// MARK: - HTML ENTITY DECODING

extension String {

    var decodedHTML: String {

        var result = self

        let entities: [(String, String)] = [
            ("&quot;", "\""),
            ("&#039;", "'"),
            ("&apos;", "'"),
            ("&rsquo;", "’"),
            ("&lsquo;", "‘"),
            ("&ldquo;", "“"),
            ("&rdquo;", "”"),
            ("&ndash;", "–"),
            ("&mdash;", "—"),
            ("&hellip;", "…"),
            ("&nbsp;", " "),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&amp;", "&")
        ]

        for (entity, replacement) in entities {
            result = result.replacingOccurrences(
                of: entity,
                with: replacement
            )
        }

        // Decode numeric HTML entities such as &#169; and &#x27;

        guard let regex = try? NSRegularExpression(
            pattern: #"&#(x[0-9a-fA-F]+|[0-9]+);"#
        ) else {
            return result
        }

        let nsString = result as NSString

        let matches = regex.matches(
            in: result,
            range: NSRange(
                location: 0,
                length: nsString.length
            )
        )

        for match in matches.reversed() {

            let value = nsString.substring(
                with: match.range(at: 1)
            )

            let number: UInt32?

            if value.lowercased().hasPrefix("x") {
                number = UInt32(
                    value.dropFirst(),
                    radix: 16
                )
            } else {
                number = UInt32(value)
            }

            if let number,
               let scalar = UnicodeScalar(number) {

                result = (result as NSString).replacingCharacters(
                    in: match.range,
                    with: String(scalar)
                )
            }
        }

        return result
    }
}
