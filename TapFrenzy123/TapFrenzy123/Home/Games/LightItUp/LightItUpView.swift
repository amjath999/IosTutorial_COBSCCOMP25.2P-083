
import SwiftUI
import Combine

// MARK: - GAME COLOURS

private enum GameColor: String, CaseIterable, Identifiable, Equatable {
    case red = "RED"
    case blue = "BLUE"
    case green = "GREEN"
    case yellow = "YELLOW"
    case purple = "PURPLE"
    case orange = "ORANGE"
    case cyan = "CYAN"
    case pink = "PINK"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .red:
            return Color(red: 0.95, green: 0.16, blue: 0.20)
        case .blue:
            return Color(red: 0.12, green: 0.42, blue: 0.98)
        case .green:
            return Color(red: 0.08, green: 0.72, blue: 0.34)
        case .yellow:
            return Color(red: 1.00, green: 0.78, blue: 0.08)
        case .purple:
            return Color(red: 0.61, green: 0.25, blue: 0.92)
        case .orange:
            return Color(red: 1.00, green: 0.43, blue: 0.08)
        case .cyan:
            return Color(red: 0.05, green: 0.78, blue: 0.88)
        case .pink:
            return Color(red: 0.98, green: 0.28, blue: 0.66)
        }
    }
}

// MARK: - TARGET AND CARD MODELS

private struct CardPattern: Equatable {
    let firstColor: GameColor
    let secondColor: GameColor
    let symbol: String
}

private struct MatchCard: Identifiable {
    let id = UUID()
    let firstColor: GameColor
    let secondColor: GameColor
    let symbol: String

    init(pattern: CardPattern) {
        firstColor = pattern.firstColor
        secondColor = pattern.secondColor
        symbol = pattern.symbol
    }

    init(firstColor: GameColor, secondColor: GameColor, symbol: String) {
        self.firstColor = firstColor
        self.secondColor = secondColor
        self.symbol = symbol
    }

    func matches(_ pattern: CardPattern) -> Bool {
        firstColor == pattern.firstColor &&
        secondColor == pattern.secondColor &&
        symbol == pattern.symbol
    }
}

private enum FakeCardType {
    case correctSymbolWrongColours
    case correctColoursWrongSymbol
    case bothWrong
}

// MARK: - LIGHT IT UP GAME

struct LightItUpView: View {

    private let roundDuration = 60

    private let gameTimer = Timer.publish(
        every: 0.05,
        on: .main,
        in: .common
    ).autoconnect()

    private let symbolOptions = [
        "star.fill",
        "bolt.fill",
        "heart.fill",
        "moon.fill",
        "flame.fill",
        "leaf.fill",
        "sun.max.fill",
        "drop.fill",
        "cloud.fill",
        "pawprint.fill"
    ]

    // SAVE BEST SCORE

    @AppStorage("lightItUpBestScore")
    private var bestScore = 0

    // GAME STATE

    @State private var score = 0
    @State private var timeLeft = 60
    @State private var lives = 3
    @State private var activeLevel = 1

    @State private var isPlaying = false
    @State private var gameOver = false
    @State private var didWin = false

    // CHALLENGE STATE

    @State private var cards: [MatchCard] = []
    @State private var targetPattern: CardPattern?

    @State private var roundStartTime: Date?
    @State private var nextTargetTime: Date?
    @State private var targetDeadline: Date?

    // TAP FEEDBACK

    @State private var feedbackCardID: UUID?
    @State private var feedbackIsCorrect = false

    // MARK: LEVEL SETTINGS

    private var numberOfCards: Int {

        switch activeLevel {

        case 1:
            return 3

        case 2:
            return 4

        case 3:
            return 6

        default:
            return 9
        }
    }

    private var numberOfColumns: Int {
        activeLevel == 2 ? 2 : 3
    }

    private var gridColumns: [GridItem] {

        Array(
            repeating: GridItem(
                .flexible(),
                spacing: 11
            ),
            count: numberOfColumns
        )
    }

    // RESPONSE TIME

    private var responseWindow: TimeInterval {

        switch activeLevel {

        case 1:
            return 2.20

        case 2:
            return 1.70

        case 3:
            return 1.25

        default:
            return 0.95
        }
    }

    // LEVEL COLOUR

    private var levelColor: Color {

        switch activeLevel {

        case 1:
            return .cyan

        case 2:
            return .green

        case 3:
            return .orange

        default:
            return .pink
        }
    }

    // MARK: MAIN SCREEN

    var body: some View {

        ZStack {

            Color.black.ignoresSafeArea()

            // WINNING CELEBRATION

            if gameOver && didWin {

                BalloonCelebrationView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            VStack(spacing: 17) {

                Text("LIGHT IT UP")
                    .font(.largeTitle.bold())
                    .foregroundColor(.orange)

                Text("DOUBLE COLOUR • SYMBOL • FAKE CARDS")
                    .font(.caption.bold())
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)

                // SCORE, LEVEL AND LIVES

                HStack(spacing: 10) {

                    statCard(
                        title: "SCORE",
                        value: "\(score)",
                        tint: .white
                    )

                    statCard(
                        title: "LEVEL",
                        value: "\(activeLevel)",
                        tint: levelColor
                    )

                    statCard(
                        title: "LIVES",
                        value: "\(lives)",
                        tint: .red
                    )
                }

                // TIMER

                Text("TIME LEFT: \(timeLeft)s")
                    .font(.title2.bold())
                    .foregroundColor(.cyan)
                    .monospacedDigit()

                // GAME SCREENS

                if gameOver {

                    resultPanel

                } else if !isPlaying {

                    startPanel

                } else {

                    gamePanel
                }

                Spacer(minLength: 4)

                Text("BEST SCORE: \(bestScore)")
                    .font(.headline)
                    .foregroundColor(.yellow)
            }
            .padding()
        }

        // GAME TIMER

        .onReceive(gameTimer) { now in
            updateGame(at: now)
        }

        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: START PANEL

    private var startPanel: some View {

        VStack(spacing: 18) {

            Spacer(minLength: 10)

            Text("🧠")
                .font(.system(size: 65))

            Text("READY FOR HARD MODE?")
                .font(.title2.bold())
                .foregroundColor(.yellow)
                .multilineTextAlignment(.center)

            Text(
                "Find the ONE card that matches BOTH colours in the correct order AND the exact symbol. Some fake cards match only the colours or only the symbol."
            )
            .font(.subheadline)
            .foregroundColor(.white.opacity(0.8))
            .multilineTextAlignment(.center)
            .lineSpacing(4)

            Text("3 LIVES  •  60 SECONDS  •  4 LEVELS")
                .font(.caption.bold())
                .foregroundColor(.cyan)

            Button {

                startRound()

            } label: {

                HStack {

                    Image(systemName: "play.fill")

                    Text("START GAME")
                        .fontWeight(.heavy)
                }
                .font(.title2)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: [.green, .cyan],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 17))
            }
            .buttonStyle(.plain)

            Spacer(minLength: 10)
        }
        .padding(.horizontal, 5)
    }

    // MARK: GAME PANEL

    private var gamePanel: some View {

        VStack(spacing: 13) {

            targetPanel

            Text("TAP THE CARD WITH BOTH COLOURS AND THE EXACT SYMBOL")
                .font(.caption.bold())
                .foregroundColor(.white.opacity(0.8))
                .multilineTextAlignment(.center)

            if cards.isEmpty {

                Text("GET READY... NEXT CHALLENGE INCOMING!")
                    .font(.headline.bold())
                    .foregroundColor(.yellow)
                    .frame(maxWidth: .infinity, minHeight: 170)

            } else {

                LazyVGrid(
                    columns: gridColumns,
                    spacing: 13
                ) {

                    ForEach(cards.indices, id: \.self) { index in

                        let card = cards[index]

                        Button {

                            handleCardTap(card.id)

                        } label: {

                            ChallengeCardView(
                                card: card,
                                index: index,
                                feedback: feedbackCardID == card.id
                                    ? (feedbackIsCorrect ? .green : .red)
                                    : nil
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(targetPattern == nil)
                    }
                }
            }

            Text("Wrong card or timeout = lose one life")
                .font(.caption)
                .foregroundColor(.red.opacity(0.9))
        }
    }

    // MARK: TARGET PANEL

    private var targetPanel: some View {

        VStack(spacing: 10) {

            Text("MATCH THIS EXACT COMBINATION")
                .font(.caption.bold())
                .foregroundColor(.yellow)

            if let target = targetPattern {

                HStack(spacing: 10) {

                    targetColourChip(target.firstColor)

                    Text("+")
                        .font(.title2.bold())
                        .foregroundColor(.white)

                    targetColourChip(target.secondColor)

                    Image(systemName: target.symbol)
                        .font(.system(size: 29, weight: .black))
                        .foregroundColor(.white)
                        .frame(width: 48, height: 48)
                        .background(
                            Color.black.opacity(0.45),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                }

                Text(
                    "\(target.firstColor.rawValue) + \(target.secondColor.rawValue) + \(symbolTitle(target.symbol))"
                )
                .font(.caption2.bold())
                .foregroundColor(.white.opacity(0.85))

            } else {

                Text("NEW TARGET LOADING...")
                    .font(.headline.bold())
                    .foregroundColor(.white)
                    .frame(minHeight: 48)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .padding(.horizontal, 8)
        .background(Color.white.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 15)
                .stroke(levelColor.opacity(0.8), lineWidth: 1.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    // MARK: TARGET COLOUR CHIP

    private func targetColourChip(_ gameColor: GameColor) -> some View {

        VStack(spacing: 4) {

            Circle()
                .fill(gameColor.color)
                .frame(width: 27, height: 27)
                .overlay(
                    Circle().stroke(Color.white, lineWidth: 1.5)
                )

            Text(gameColor.rawValue)
                .font(.system(size: 8, weight: .heavy))
                .foregroundColor(.white)
        }
        .frame(minWidth: 55)
    }

    // MARK: RESULT PANEL

    private var resultPanel: some View {

        VStack(spacing: 16) {

            Spacer(minLength: 8)

            if didWin {

                Text("🏆")
                    .font(.system(size: 76))

                Text("🎉 YOU WON! 🎉")
                    .font(.system(size: 31, weight: .heavy))
                    .foregroundColor(.yellow)
                    .multilineTextAlignment(.center)

                Text("Amazing! You survived all 60 seconds!")
                    .font(.headline)
                    .foregroundColor(.green)
                    .multilineTextAlignment(.center)

            } else {

                Text("💔")
                    .font(.system(size: 65))

                Text("GAME OVER")
                    .font(.largeTitle.bold())
                    .foregroundColor(.red)

                Text("You lost all your lives. Try again!")
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }

            Text("FINAL SCORE")
                .font(.headline)
                .foregroundColor(.gray)

            Text("\(score)")
                .font(.system(size: 55, weight: .bold))
                .foregroundColor(.white)

            Text("🏆 BEST SCORE: \(bestScore)")
                .foregroundColor(.yellow)

            // PLAY AGAIN BUTTON

            Button {

                resetRound()

            } label: {

                HStack {

                    Image(systemName: "arrow.clockwise")

                    Text("PLAY AGAIN")
                        .fontWeight(.bold)
                }
                .font(.title2)
                .padding()
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [.green, .cyan],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .padding(.top, 4)

            Spacer(minLength: 8)
        }
        .padding(.horizontal, 5)
    }

    // MARK: STATUS CARD

    private func statCard(
        title: String,
        value: String,
        tint: Color
    ) -> some View {

        VStack(spacing: 8) {

            Text(title)
                .font(.caption.bold())
                .foregroundColor(.gray)

            Text(value)
                .font(.title.bold())
                .foregroundColor(tint)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(Color.white.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: START ROUND

    private func startRound() {

        score = 0
        lives = 3
        timeLeft = roundDuration
        activeLevel = 1

        cards.removeAll()
        targetPattern = nil
        targetDeadline = nil

        nextTargetTime = Date().addingTimeInterval(0.30)
        roundStartTime = Date()

        feedbackCardID = nil
        feedbackIsCorrect = false

        didWin = false
        gameOver = false
        isPlaying = true
    }

    // MARK: HANDLE CARD TAP

    private func handleCardTap(_ cardID: UUID) {

        guard isPlaying,
              let target = targetPattern,
              let selectedCard = cards.first(
                where: { $0.id == cardID }
              ) else {
            return
        }

        // CORRECT CARD

        if selectedCard.matches(target) {

            score += 1

            showFeedback(
                for: cardID,
                correct: true
            )

            // Disable the old target immediately.

            targetPattern = nil
            targetDeadline = nil

            nextTargetTime = Date().addingTimeInterval(0.25)

        } else {

            // WRONG CARD

            showFeedback(
                for: cardID,
                correct: false
            )

            loseLife(at: Date())
        }
    }

    // MARK: TAP FEEDBACK

    private func showFeedback(
        for cardID: UUID,
        correct: Bool
    ) {

        feedbackCardID = cardID
        feedbackIsCorrect = correct

        DispatchQueue.main.asyncAfter(
            deadline: .now() + 0.30
        ) {

            if feedbackCardID == cardID {
                feedbackCardID = nil
            }
        }
    }

    // MARK: GAME TIMER AND LEVELS

    private func updateGame(at now: Date) {

        guard isPlaying,
              let startTime = roundStartTime else {
            return
        }

        let elapsed = now.timeIntervalSince(startTime)

        // SURVIVE 60 SECONDS TO WIN

        if elapsed >= Double(roundDuration) {

            timeLeft = 0

            finishRound(won: true)

            return
        }

        timeLeft = max(
            0,
            roundDuration - Int(elapsed)
        )

        // AUTOMATIC LEVEL PROGRESSION

        let newLevel = levelForElapsed(elapsed)

        if newLevel != activeLevel {

            activeLevel = newLevel

            cards.removeAll()
            targetPattern = nil
            targetDeadline = nil
            feedbackCardID = nil

            nextTargetTime = now.addingTimeInterval(0.30)
        }

        // CHECK MISSED TARGET

        if let deadline = targetDeadline,
           now >= deadline {

            loseLife(at: now)

            return
        }

        // GENERATE NEXT CHALLENGE

        if targetPattern == nil,
           let nextTime = nextTargetTime,
           now >= nextTime {

            createNewChallenge(at: now)
        }
    }

    // MARK: LEVEL PROGRESSION

    private func levelForElapsed(_ elapsed: TimeInterval) -> Int {

        if elapsed < 15 {

            return 1

        } else if elapsed < 30 {

            return 2

        } else if elapsed < 45 {

            return 3

        } else {

            return 4
        }
    }

    // MARK: CREATE A CHALLENGE

    private func createNewChallenge(at now: Date) {

        let target = randomPattern()

        let correctCardIndex = Int.random(
            in: 0..<numberOfCards
        )

        var newCards: [MatchCard] = []

        var fakeIndex = 0

        for index in 0..<numberOfCards {

            if index == correctCardIndex {

                newCards.append(
                    MatchCard(pattern: target)
                )

            } else {

                newCards.append(
                    makeFakeCard(
                        for: target,
                        fakeIndex: fakeIndex
                    )
                )

                fakeIndex += 1
            }
        }

        // EXACTLY ONE CORRECT CARD

        cards = newCards

        targetPattern = target

        targetDeadline = now.addingTimeInterval(
            responseWindow
        )

        nextTargetTime = nil

        feedbackCardID = nil
    }

    // MARK: RANDOM TARGET

    private func randomPattern() -> CardPattern {

        let shuffledColours = GameColor.allCases.shuffled()

        return CardPattern(
            firstColor: shuffledColours[0],
            secondColor: shuffledColours[1],
            symbol: symbolOptions.randomElement() ?? "star.fill"
        )
    }

    // MARK: FAKE CARDS

    private func makeFakeCard(
        for target: CardPattern,
        fakeIndex: Int
    ) -> MatchCard {

        let fakeType: FakeCardType

        // GUARANTEED FIRST TWO FAKE TYPES

        if fakeIndex == 0 {

            // Correct symbol, wrong colours.

            fakeType = .correctSymbolWrongColours

        } else if fakeIndex == 1 {

            // Correct colours, wrong symbol.

            fakeType = .correctColoursWrongSymbol

        } else {

            let roll = Int.random(in: 0..<100)

            switch activeLevel {

            case 1:

                fakeType = roll < 50
                    ? .correctSymbolWrongColours
                    : .correctColoursWrongSymbol

            case 2:

                if roll < 42 {

                    fakeType = .correctSymbolWrongColours

                } else if roll < 84 {

                    fakeType = .correctColoursWrongSymbol

                } else {

                    fakeType = .bothWrong
                }

            case 3:

                if roll < 35 {

                    fakeType = .correctSymbolWrongColours

                } else if roll < 70 {

                    fakeType = .correctColoursWrongSymbol

                } else {

                    fakeType = .bothWrong
                }

            default:

                if roll < 40 {

                    fakeType = .correctSymbolWrongColours

                } else if roll < 75 {

                    fakeType = .correctColoursWrongSymbol

                } else {

                    fakeType = .bothWrong
                }
            }
        }

        // CREATE FAKE CARD

        switch fakeType {

        case .correctSymbolWrongColours:

            let wrongPair = randomColourPair(
                differentFrom: target
            )

            return MatchCard(
                firstColor: wrongPair.0,
                secondColor: wrongPair.1,
                symbol: target.symbol
            )

        case .correctColoursWrongSymbol:

            return MatchCard(
                firstColor: target.firstColor,
                secondColor: target.secondColor,
                symbol: randomSymbol(excluding: target.symbol)
            )

        case .bothWrong:

            let wrongPair = randomColourPair(
                differentFrom: target
            )

            return MatchCard(
                firstColor: wrongPair.0,
                secondColor: wrongPair.1,
                symbol: randomSymbol(excluding: target.symbol)
            )
        }
    }

    // MARK: RANDOM WRONG COLOURS

    private func randomColourPair(
        differentFrom target: CardPattern
    ) -> (GameColor, GameColor) {

        let shuffledColours = GameColor.allCases.shuffled()

        let first = shuffledColours[0]
        let second = shuffledColours[1]

        if first == target.firstColor &&
            second == target.secondColor {

            return randomColourPair(
                differentFrom: target
            )
        }

        return (first, second)
    }

    // MARK: RANDOM WRONG SYMBOL

    private func randomSymbol(excluding targetSymbol: String) -> String {

        let alternatives = symbolOptions.filter {
            $0 != targetSymbol
        }

        return alternatives.randomElement() ?? "bolt.fill"
    }

    // MARK: LOSE LIFE

    private func loseLife(at now: Date) {

        lives = max(0, lives - 1)

        targetPattern = nil
        targetDeadline = nil

        if lives == 0 {

            finishRound(won: false)

        } else {

            nextTargetTime = now.addingTimeInterval(0.35)
        }
    }

    // MARK: FINISH ROUND

    private func finishRound(won: Bool) {

        isPlaying = false
        gameOver = true

        didWin = won

        cards.removeAll()

        targetPattern = nil
        targetDeadline = nil
        nextTargetTime = nil

        // SAVE BEST SCORE

        if score > bestScore {

            bestScore = score
        }
    }

    // MARK: PLAY AGAIN

    private func resetRound() {

        score = 0
        timeLeft = roundDuration
        lives = 3

        activeLevel = 1

        isPlaying = false
        gameOver = false
        didWin = false

        roundStartTime = nil
        nextTargetTime = nil
        targetDeadline = nil

        targetPattern = nil

        cards.removeAll()

        feedbackCardID = nil
        feedbackIsCorrect = false
    }

    // MARK: SYMBOL LABEL

    private func symbolTitle(_ symbol: String) -> String {

        symbol
            .replacingOccurrences(of: ".fill", with: "")
            .replacingOccurrences(of: ".max", with: "")
            .replacingOccurrences(of: ".", with: " ")
            .uppercased()
    }
}

// MARK: - ANIMATED DOUBLE-COLOUR CARD

private struct ChallengeCardView: View {

    let card: MatchCard
    let index: Int
    let feedback: Color?

    @State private var isPulsing = false

    var body: some View {

        VStack(spacing: 0) {

            // TWO DIFFERENT COLOUR PANELS

            HStack(spacing: 0) {

                colourStrip(card.firstColor)

                colourStrip(card.secondColor)
            }
            .frame(height: 34)

            // SYMBOL AREA

            ZStack {

                Color.black.opacity(0.90)

                Image(systemName: card.symbol)
                    .font(.system(size: 29, weight: .black))
                    .foregroundColor(.white)
            }
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
        }
        .frame(maxWidth: .infinity)
        .frame(height: 91)
        .clipShape(RoundedRectangle(cornerRadius: 16))

        // FEEDBACK BORDER

        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    feedback ?? Color.white.opacity(0.45),
                    lineWidth: feedback == nil ? 1.2 : 4
                )
        )

        // GLOWING EFFECT

        .shadow(
            color: (feedback ?? card.firstColor.color)
                .opacity(isPulsing ? 0.75 : 0.30),
            radius: isPulsing ? 14 : 5
        )

        // POPPING ANIMATION

        .scaleEffect(isPulsing ? 1.06 : 0.94)

        // SLIGHT ROTATION

        .rotationEffect(
            .degrees(
                isPulsing
                    ? (index.isMultiple(of: 2) ? 1.4 : -1.4)
                    : 0
            )
        )

        .animation(
            .easeInOut(duration: 0.38)
                .repeatForever(autoreverses: true)
                .delay(Double(index % 5) * 0.06),
            value: isPulsing
        )

        .onAppear {

            isPulsing = true
        }
    }

    // MARK: COLOUR STRIP

    private func colourStrip(_ gameColor: GameColor) -> some View {

        Text(gameColor.rawValue)
            .font(
                .system(
                    size: 8,
                    weight: .heavy,
                    design: .rounded
                )
            )
            .foregroundColor(
                gameColor == .yellow || gameColor == .cyan
                    ? .black
                    : .white
            )
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity
            )
            .background(gameColor.color)
    }
}
