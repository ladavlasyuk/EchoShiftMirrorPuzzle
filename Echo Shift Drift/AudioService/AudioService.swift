import AVFoundation

final class AudioService {
    private let playback = DispatchQueue(label: "com.Echo-Shift-Drift.audio", qos: .userInitiated)
    private var players: [Int: AVAudioPlayer] = [:]
    func play(win: Bool, volume: Double) {
        playback.async { self.playTone(win: win, volume: volume) }
    }
    private func playTone(win: Bool, volume: Double) {
        let key = win ? 1 : 0
        if players[key] == nil {
            let rate = 22050
            let count = win ? 9600 : 1550
            var data = Data()
            func string(_ s: String) { data.append(contentsOf: s.utf8) }
            func word<T: FixedWidthInteger>(_ n: T) {
                var v = n.littleEndian
                withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
            }
            string("RIFF")
            word(UInt32(36 + count * 2))
            string("WAVEfmt ")
            word(UInt32(16))
            word(UInt16(1))
            word(UInt16(1))
            word(UInt32(rate))
            word(UInt32(rate * 2))
            word(UInt16(2))
            word(UInt16(16))
            string("data")
            word(UInt32(count * 2))
            for i in 0..<count {
                let t = Double(i) / Double(rate)
                let f = win ? [392.0, 493.88, 587.33][min(2, i / (count / 3))] : 247.0
                let envelope = min(1, t * 150) * pow(1 - Double(i) / Double(count), 2)
                word(Int16(sin(t * f * 2 * Double.pi) * envelope * 4500))
            }
            players[key] = try? AVAudioPlayer(data: data)
        }
        players[key]?.volume = Float(volume)
        players[key]?.currentTime = 0
        players[key]?.play()
    }
}
