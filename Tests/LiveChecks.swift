import Foundation
import AVFoundation

@main struct LiveChecks {
    @MainActor static func main() async throws {
        precondition(Set(Landscape.allCases.map(\.category)).count == 10)
        for scene in Landscape.allCases { precondition(scene.palette.count == 8) }
        let hours: [DayPart] = Array(repeating:.night,count:6)
            + Array(repeating:.morning,count:6) + Array(repeating:.afternoon,count:6)
            + Array(repeating:.evening,count:4) + [.night,.night]
        for hour in 0..<24 { precondition(DayPart.at(hour:hour) == hours[hour]) }
        precondition(Set(DayPart.allCases.map(\.fallback)).count == 4)
        print("OK: all 24 local hours and four default scenes")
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
