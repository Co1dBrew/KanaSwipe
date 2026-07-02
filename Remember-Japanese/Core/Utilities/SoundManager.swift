import AudioToolbox

/// 提示音（PDM §13.3）。使用系统内置音效，无需打包音频资源；
/// 由设置项“音效”控制，默认关闭。与“朗读读音”是两件事，互不影响。
enum SoundManager {
    static func play(isCorrect: Bool, enabled: Bool) {
        guard enabled else { return }
        // 系统音 ID：正确用清脆的 Tink，错误用较低沉的提示音。
        AudioServicesPlaySystemSound(isCorrect ? 1057 : 1053)
    }
}
