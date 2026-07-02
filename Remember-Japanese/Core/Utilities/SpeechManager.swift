import AVFoundation

/// 朗读假名读音（PDM §4.3/§4.4、§13.3）。
/// 用日语语音直接朗读假名本身（如 あ / カ），即为其正确读音，比朗读罗马音更自然。
final class SpeechManager {
    static let shared = SpeechManager()

    // 惰性创建：AVSpeechSynthesizer / 语音资源在模拟器上首次构造很慢，
    // 惰性化后，当“朗读读音”关闭时（speak 提前返回）根本不会构造它们，
    // 也避免 App 启动或访问单例时就付出这笔开销。
    private lazy var synthesizer = AVSpeechSynthesizer()
    private lazy var japaneseVoice = AVSpeechSynthesisVoice(language: "ja-JP")
    private var didConfigureSession = false

    private init() {}

    /// - Parameter rateMultiplier: 相对系统默认语速的倍率（如 0.75 表示更慢）。
    func speak(_ text: String, enabled: Bool, rateMultiplier: Double = 0.75) {
        guard enabled, !text.isEmpty else { return }

        configureSessionIfNeeded()

        // 打断上一条朗读，保证连续答题时只播报最新的假名。
        synthesizer.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = japaneseVoice
        utterance.rate = resolvedRate(multiplier: rateMultiplier)
        synthesizer.speak(utterance)
    }

    /// 把“相对默认语速的倍率”换算为 AVSpeechUtterance.rate，并限制在系统允许范围内。
    private func resolvedRate(multiplier: Double) -> Float {
        let target = AVSpeechUtteranceDefaultSpeechRate * Float(multiplier)
        return min(max(target, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    /// 配置为 .playback 以便静音键打开时也能听到读音；.mixWithOthers 避免打断用户正在播放的音频。
    private func configureSessionIfNeeded() {
        guard !didConfigureSession else { return }
        didConfigureSession = true

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
        try? session.setActive(true)
    }
}
