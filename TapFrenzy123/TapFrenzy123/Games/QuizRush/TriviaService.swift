import Foundation

// MARK: - TRIVIA SERVICE

struct TriviaService {

    private let apiURL =
        "https://opentdb.com/api.php?amount=10&type=multiple"

    // MARK: FETCH QUESTIONS

    func fetchQuestions() async throws -> [TriviaQuestion] {

        guard let url = URL(string: apiURL) else {
            throw TriviaServiceError.invalidURL
        }

        var request = URLRequest(url: url)

        request.httpMethod = "GET"
        request.timeoutInterval = 15

        let data: Data
        let response: URLResponse

        do {

            (data, response) = try await URLSession.shared.data(
                for: request
            )

        } catch let error as URLError {

            switch error.code {

            case .notConnectedToInternet,
                 .networkConnectionLost,
                 .cannotFindHost,
                 .cannotConnectToHost,
                 .timedOut:

                throw TriviaServiceError.networkUnavailable

            default:

                throw TriviaServiceError.requestFailed(
                    error.localizedDescription
                )
            }
        }

        // CHECK HTTP RESPONSE

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TriviaServiceError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw TriviaServiceError.serverError(
                httpResponse.statusCode
            )
        }

        // DECODE JSON

        let decodedResponse = try JSONDecoder().decode(
            TriviaAPIResponse.self,
            from: data
        )

        // CHECK OPEN TRIVIA DB RESPONSE CODE

        guard decodedResponse.responseCode == 0 else {
            throw TriviaServiceError.apiError(
                decodedResponse.responseCode
            )
        }

        guard !decodedResponse.results.isEmpty else {
            throw TriviaServiceError.noQuestions
        }

        return decodedResponse.results
    }
}

// MARK: - ERROR HANDLING

enum TriviaServiceError: LocalizedError {

    case invalidURL
    case invalidResponse
    case networkUnavailable
    case serverError(Int)
    case apiError(Int)
    case noQuestions
    case requestFailed(String)

    var errorDescription: String? {

        switch self {

        case .invalidURL:
            return "The API address is invalid."

        case .invalidResponse:
            return "The server returned an invalid response."

        case .networkUnavailable:
            return "No internet connection. Please check your connection and try again."

        case .serverError(let code):
            return "Server error (\(code)). Please try again."

        case .apiError(let code):

            switch code {

            case 1:
                return "No questions were available. Please retry."

            case 2:
                return "The API request contains invalid parameters."

            case 3:
                return "The API session was not found."

            case 4:
                return "The API question limit was reached."

            case 5:
                return "Too many requests. Please wait at least 5 seconds and retry."

            default:
                return "Unable to retrieve trivia questions."
            }

        case .noQuestions:
            return "No questions were received. Please retry."

        case .requestFailed(let message):
            return "Network request failed: \(message)"
        }
    }
}
