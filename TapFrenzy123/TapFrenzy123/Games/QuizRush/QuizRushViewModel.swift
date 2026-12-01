import Foundation
import Combine

// MARK: - QUIZ RUSH VIEW MODEL

@MainActor
final class QuizRushViewModel: ObservableObject {

    // MARK: QUESTION DATA

    @Published private(set) var questions: [TriviaQuestion] = []

    @Published private(set) var currentQuestionIndex = 0

    @Published private(set) var currentAnswers: [String] = []

    // MARK: GAME STATE

    @Published private(set) var score = 0

    @Published private(set) var streak = 0

    @Published private(set) var isFinished = false

    // MARK: NETWORK STATES

    @Published private(set) var isLoading = false

    @Published private(set) var errorMessage: String?

    // MARK: ANSWER STATE

    @Published private(set) var selectedAnswer: String?

    @Published private(set) var isAnswerCorrect: Bool?

    @Published private(set) var feedbackMessage: String?

    // MARK: SERVICE

    private let triviaService = TriviaService()

    // MARK: COMPUTED PROPERTIES

    var currentQuestion: TriviaQuestion? {

        guard questions.indices.contains(currentQuestionIndex) else {
            return nil
        }

        return questions[currentQuestionIndex]
    }

    var totalQuestions: Int {
        questions.count
    }

    var questionNumber: Int {
        currentQuestionIndex + 1
    }

    var currentCorrectAnswer: String {
        currentQuestion?.decodedCorrectAnswer ?? ""
    }

    var currentQuestionText: String {
        currentQuestion?.decodedQuestion ?? ""
    }

    var currentCategory: String {
        currentQuestion?.decodedCategory ?? ""
    }

    // MARK: LOAD QUESTIONS

    func loadQuestions() async {

        guard !isLoading else {
            return
        }

        isLoading = true

        errorMessage = nil

        questions = []
        currentAnswers = []

        currentQuestionIndex = 0

        score = 0
        streak = 0

        selectedAnswer = nil
        isAnswerCorrect = nil
        feedbackMessage = nil

        isFinished = false

        defer {
            isLoading = false
        }

        do {

            let fetchedQuestions = try await triviaService.fetchQuestions()

            questions = fetchedQuestions

            prepareAnswers()

        } catch {

            errorMessage = error.localizedDescription
        }
    }

    // MARK: PREPARE ANSWERS

    private func prepareAnswers() {

        guard let question = currentQuestion else {
            return
        }

        let correct = question.decodedCorrectAnswer

        let incorrect = question.decodedIncorrectAnswers

        currentAnswers = (
            [correct] + incorrect
        ).shuffled()

        selectedAnswer = nil
        isAnswerCorrect = nil
        feedbackMessage = nil
    }

    // MARK: SUBMIT ANSWER

    func submitAnswer(_ answer: String) {

        guard selectedAnswer == nil,
              !isFinished,
              currentQuestion != nil else {
            return
        }

        selectedAnswer = answer

        // CORRECT ANSWER

        if answer == currentCorrectAnswer {

            streak += 1

            let bonusPoints = (streak - 1) * 2

            let pointsEarned = 10 + bonusPoints

            score += pointsEarned

            isAnswerCorrect = true

            feedbackMessage = "Correct! +\(pointsEarned) points"

        } else {

            // WRONG ANSWER

            streak = 0

            score = max(0, score - 2)

            isAnswerCorrect = false

            feedbackMessage = "Wrong answer! -2 points"
        }

        // AUTOMATICALLY MOVE TO NEXT QUESTION

        Task { [weak self] in

            try? await Task.sleep(
                nanoseconds: 900_000_000
            )

            guard let self else {
                return
            }

            self.moveToNextQuestion()
        }
    }

    // MARK: NEXT QUESTION

    private func moveToNextQuestion() {

        guard !isFinished else {
            return
        }

        let nextIndex = currentQuestionIndex + 1

        if nextIndex >= questions.count {

            finishQuiz()

        } else {

            currentQuestionIndex = nextIndex

            prepareAnswers()
        }
    }

    // MARK: FINISH QUIZ

    private func finishQuiz() {

        isFinished = true

        selectedAnswer = nil
        isAnswerCorrect = nil
    }

    // MARK: RESTART QUIZ

    func restartQuiz() async {

        await loadQuestions()
    }
}
