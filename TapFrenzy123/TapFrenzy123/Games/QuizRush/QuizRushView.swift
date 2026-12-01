import SwiftUI

// MARK: - QUIZ RUSH VIEW

struct QuizRushView: View {

    @StateObject private var viewModel = QuizRushViewModel()

    var body: some View {

        ZStack {

            Color.black
                .ignoresSafeArea()

            ScrollView {

                VStack(spacing: 22) {

                    // GAME TITLE

                    Text("QUIZ RUSH")
                        .font(.largeTitle.bold())
                        .foregroundColor(.purple)

                    Text("10 QUESTIONS • 4 ANSWERS")
                        .font(.caption.bold())
                        .foregroundColor(.gray)

                    // LOADING STATE

                    if viewModel.isLoading {

                        loadingView

                    }

                    // ERROR STATE

                    else if let error = viewModel.errorMessage {

                        errorView(error)

                    }

                    // RESULT STATE

                    else if viewModel.isFinished {

                        resultView

                    }

                    // GAME STATE

                    else if viewModel.currentQuestion != nil {

                        quizGameView

                    }

                    // INITIAL STATE

                    else {

                        ProgressView("Preparing Quiz...")
                            .tint(.purple)
                            .foregroundColor(.white)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Quiz Rush")
        .navigationBarTitleDisplayMode(.inline)
        .task {

            if viewModel.questions.isEmpty &&
                viewModel.errorMessage == nil &&
                !viewModel.isLoading {

                await viewModel.loadQuestions()
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: LOADING VIEW

    private var loadingView: some View {

        VStack(spacing: 20) {

            Spacer(minLength: 80)

            ProgressView()
                .progressViewStyle(
                    CircularProgressViewStyle(tint: .purple)
                )
                .scaleEffect(2)

            Text("FETCHING LIVE QUESTIONS")
                .font(.headline.bold())
                .foregroundColor(.purple)

            Text("Connecting to Open Trivia DB...")
                .font(.subheadline)
                .foregroundColor(.gray)

            Spacer(minLength: 80)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: ERROR VIEW

    private func errorView(_ error: String) -> some View {

        VStack(spacing: 20) {

            Spacer(minLength: 45)

            Image(systemName: "wifi.slash")
                .font(.system(size: 65))
                .foregroundColor(.red)

            Text("CONNECTION FAILED")
                .font(.title2.bold())
                .foregroundColor(.red)

            Text(error)
                .font(.body)
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)

            Button {

                Task {
                    await viewModel.loadQuestions()
                }

            } label: {

                Label("RETRY", systemImage: "arrow.clockwise")
                    .font(.headline.bold())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.purple)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 15)
                    )
            }

            Spacer(minLength: 45)
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    // MARK: QUIZ GAME VIEW

    private var quizGameView: some View {

        VStack(spacing: 22) {

            // QUESTION PROGRESS

            VStack(spacing: 10) {

                HStack {

                    Text("QUESTION \(viewModel.questionNumber) OF \(viewModel.totalQuestions)")
                        .font(.caption.bold())
                        .foregroundColor(.purple)

                    Spacer()

                    Text("SCORE: \(viewModel.score)")
                        .font(.headline.bold())
                        .foregroundColor(.yellow)
                }

                ProgressView(
                    value: Double(viewModel.questionNumber),
                    total: Double(max(viewModel.totalQuestions, 1))
                )
                .tint(.purple)
            }

            // STREAK CARD

            HStack {

                Image(systemName: "flame.fill")
                    .foregroundColor(.orange)

                Text("STREAK")
                    .font(.caption.bold())
                    .foregroundColor(.gray)

                Spacer()

                Text("\(viewModel.streak)")
                    .font(.title2.bold())
                    .foregroundColor(.orange)
            }
            .padding()
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // CATEGORY

            Text(viewModel.currentCategory.uppercased())
                .font(.caption.bold())
                .foregroundColor(.cyan)
                .frame(maxWidth: .infinity, alignment: .leading)

            // QUESTION

            Text(viewModel.currentQuestionText)
                .font(.title3.bold())
                .foregroundColor(.white)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .fixedSize(horizontal: false, vertical: true)

            Text("SELECT THE CORRECT ANSWER")
                .font(.caption.bold())
                .foregroundColor(.gray)

            // FOUR ANSWER BUTTONS

            VStack(spacing: 13) {

                ForEach(
                    Array(viewModel.currentAnswers.enumerated()),
                    id: \.offset
                ) { index, answer in

                    answerButton(
                        answer,
                        index: index
                    )
                }
            }

            // ANSWER FEEDBACK

            if let feedback = viewModel.feedbackMessage {

                Text(feedback)
                    .font(.headline.bold())
                    .foregroundColor(
                        viewModel.isAnswerCorrect == true
                            ? .green
                            : .red
                    )
                    .padding(.top, 5)
            }

            Text("Correct answers earn points and build your streak!")
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: ANSWER BUTTON

    private func answerButton(
        _ answer: String,
        index: Int
    ) -> some View {

        let letters = ["A", "B", "C", "D"]

        let isSelected = viewModel.selectedAnswer == answer

        let isCorrectAnswer = answer == viewModel.currentCorrectAnswer

        let buttonColor = answerColor(
            answer,
            isSelected: isSelected,
            isCorrectAnswer: isCorrectAnswer
        )

        return Button {

            viewModel.submitAnswer(answer)

        } label: {

            HStack(spacing: 13) {

                Text(letters[index])
                    .font(.headline.bold())
                    .foregroundColor(.purple)
                    .frame(width: 32, height: 32)
                    .background(Color.purple.opacity(0.2))
                    .clipShape(Circle())

                Text(answer)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)

                Spacer()

                if viewModel.selectedAnswer != nil {

                    if isCorrectAnswer {

                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)

                    } else if isSelected {

                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(buttonColor)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay {

                RoundedRectangle(cornerRadius: 15)
                    .stroke(
                        buttonBorderColor(
                            answer,
                            isCorrectAnswer: isCorrectAnswer,
                            isSelected: isSelected
                        ),
                        lineWidth: 1.5
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(viewModel.selectedAnswer != nil)
    }

    // MARK: ANSWER COLOURS

    private func answerColor(
        _ answer: String,
        isSelected: Bool,
        isCorrectAnswer: Bool
    ) -> Color {

        if viewModel.selectedAnswer != nil {

            if isCorrectAnswer {
                return Color.green.opacity(0.20)
            }

            if isSelected {
                return Color.red.opacity(0.20)
            }
        }

        return Color.white.opacity(0.08)
    }

    private func buttonBorderColor(
        _ answer: String,
        isCorrectAnswer: Bool,
        isSelected: Bool
    ) -> Color {

        if viewModel.selectedAnswer != nil {

            if isCorrectAnswer {
                return .green
            }

            if isSelected {
                return .red
            }
        }

        return .white.opacity(0.15)
    }

    // MARK: RESULT VIEW

    private var resultView: some View {

        VStack(spacing: 22) {

            Spacer(minLength: 35)

            Text("🏆")
                .font(.system(size: 85))

            Text("QUIZ COMPLETED!")
                .font(.largeTitle.bold())
                .foregroundColor(.yellow)
                .multilineTextAlignment(.center)

            Text("You answered all 10 questions!")
                .foregroundColor(.gray)

            // FINAL SCORE

            VStack(spacing: 8) {

                Text("FINAL SCORE")
                    .font(.headline)
                    .foregroundColor(.gray)

                Text("\(viewModel.score)")
                    .font(.system(size: 60, weight: .heavy))
                    .foregroundColor(.white)

                Text("Final streak: \(viewModel.streak)")
                    .font(.headline)
                    .foregroundColor(.orange)
            }
            .frame(maxWidth: .infinity)
            .padding(25)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 20))

            // PLAY AGAIN

            Button {

                Task {
                    await viewModel.restartQuiz()
                }

            } label: {

                Label(
                    "PLAY AGAIN",
                    systemImage: "arrow.clockwise"
                )
                .font(.headline.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [.purple, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            Spacer(minLength: 35)
        }
        .padding()
    }
}

// MARK: - PREVIEW

#Preview {
    NavigationStack {
        QuizRushView()
    }
}
