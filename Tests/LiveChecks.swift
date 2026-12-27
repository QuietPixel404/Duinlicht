import Foundation
import AVFoundation

@main struct LiveChecks {
    @MainActor static func main() async throws {
        precondition(Set(Landscape.allCases.map(\.category)).count == 7)
        for scene in Landscape.allCases { precondition(scene.palette.count == 8) }
        for arg in CommandLine.arguments.dropFirst() {
            let video = try await LoopView.silentAsset(URL(fileURLWithPath:arg))
            let tracks = try await video.load(.tracks)
            precondition(tracks.count == 1 && tracks[0].mediaType == .video)
            let duration = try await video.load(.duration)
            precondition(duration.seconds > 0)
            print("Video only:", arg, duration.seconds)
        }
    }
}
