// SoundManager.swift — short synth blips via AudioServices, no audio assets needed.
// Mute is controlled by the Sound toggle in the Menu.

import Foundation
import AudioToolbox

final class SoundManager {
    static let shared = SoundManager()
    private init() {}

    private func beep(_ id: SystemSoundID) {
        AudioServicesPlaySystemSound(id)
    }

    /// Short click on move / rotate.
    func playMove(enabled: Bool) {
        guard enabled else { return }
        beep(1104) // short tick
    }

    /// Lock thud when a piece lands.
    func playLock(enabled: Bool) {
        guard enabled else { return }
        beep(1105)
    }

    /// Line clear — one blip per line cleared, capped at 4.
    func playClear(enabled: Bool, lines: Int) {
        guard enabled else { return }
        for i in 0..<min(lines, 4) {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.07) {
                AudioServicesPlaySystemSound(1057)
            }
        }
    }

    func playGameOver(enabled: Bool) {
        guard enabled else { return }
        beep(1053)
    }
}
