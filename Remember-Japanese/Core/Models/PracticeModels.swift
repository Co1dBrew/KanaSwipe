import Foundation

enum QuestionType: String, Codable, CaseIterable, Hashable {
    case swipeKanaToReading
    case multipleChoice
    case listeningChoice
    case typing
    case handwriting
    case trueFalse
}

enum SwipeDirection: String, Codable, CaseIterable, Hashable, Identifiable {
    case up
    case down
    case left
    case right

    var id: String { rawValue }

    var title: String {
        switch self {
        case .up:
            return "上"
        case .down:
            return "下"
        case .left:
            return "左"
        case .right:
            return "右"
        }
    }

    var systemImage: String {
        switch self {
        case .up:
            return "arrow.up"
        case .down:
            return "arrow.down"
        case .left:
            return "arrow.left"
        case .right:
            return "arrow.right"
        }
    }
}

struct QuestionPrompt: Codable, Hashable {
    enum PromptType: String, Codable {
        case text
        case audio
        case image
    }

    let type: PromptType
    let value: String
}

struct AnswerOption: Identifiable, Codable, Hashable {
    let id: String
    let label: String
    let value: String
    let direction: SwipeDirection?
}

struct PracticeQuestion: Identifiable, Codable, Hashable {
    let id: String
    let moduleId: String
    let itemId: String
    let questionType: QuestionType
    let prompt: QuestionPrompt
    let options: [AnswerOption]
    let correctAnswerId: String
    let metadata: [String: String]

    var correctOption: AnswerOption? {
        options.first { $0.id == correctAnswerId }
    }

    var correctDirection: SwipeDirection? {
        correctOption?.direction
    }

    func option(for direction: SwipeDirection) -> AnswerOption? {
        options.first { $0.direction == direction }
    }
}

struct UserAnswer: Codable, Hashable {
    let selectedAnswerId: String?
    let selectedAnswer: String
    let selectedDirection: SwipeDirection?
    let responseTimeMs: Int
}

struct EvaluationResult: Codable, Hashable {
    let isCorrect: Bool
    let correctAnswer: String
    let selectedAnswer: String
    let selectedDirection: SwipeDirection?
    let correctDirection: SwipeDirection?
    let responseTimeMs: Int
}

struct PracticeFeedback: Identifiable, Hashable {
    let id = UUID()
    let isCorrect: Bool
    let title: String
    let detail: String
    let selectedDirection: SwipeDirection?
    let correctDirection: SwipeDirection?
}
