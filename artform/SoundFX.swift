import AudioToolbox
import AVFoundation

enum SoundFX {
    private static var bgmPlayer: AVAudioPlayer?

    static func playTap() {
        AudioServicesPlaySystemSound(1104)
    }

    static func playSave() {
        AudioServicesPlaySystemSound(1001)
    }

    static func playComplete() {
        AudioServicesPlaySystemSound(1025)
    }

    static func startBackgroundMusic(named name: String = "bgm", ext: String = "wav") {
        guard bgmPlayer == nil,
              let url = Bundle.main.url(forResource: name, withExtension: ext) else { return }
        DispatchQueue.global(qos: .utility).async {
            try? AVAudioSession.sharedInstance().setCategory(.ambient, options: .mixWithOthers)
            try? AVAudioSession.sharedInstance().setActive(true)
            if let player = try? AVAudioPlayer(contentsOf: url) {
                player.numberOfLoops = -1
                player.volume = 0.25
                player.prepareToPlay()
                player.play()
                DispatchQueue.main.async {
                    bgmPlayer = player
                }
            }
        }
    }

    static func stopBackgroundMusic() {
        bgmPlayer?.stop()
        bgmPlayer = nil
    }
}
