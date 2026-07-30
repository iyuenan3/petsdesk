import CoreGraphics
import CoreImage
import Foundation
import Vision

enum ForegroundError: Error, CustomStringConvertible {
    case invalidArguments
    case unreadableImage(URL)
    case missingObservation
    case missingColorSpace

    var description: String {
        switch self {
        case .invalidArguments:
            return """
            usage: extract_pet_foreground INPUT_IMAGE OUTPUT_PNG \
            [INPUT_IMAGE OUTPUT_PNG ...]
            """
        case .unreadableImage(let url):
            return "cannot read image: \(url.path)"
        case .missingObservation:
            return "Vision did not find a foreground instance"
        case .missingColorSpace:
            return "cannot create the sRGB color space"
        }
    }
}

func extractForeground(inputURL: URL, outputURL: URL) async throws {
    guard let inputImage = CIImage(contentsOf: inputURL) else {
        throw ForegroundError.unreadableImage(inputURL)
    }

    let request = Vision.GenerateForegroundInstanceMaskRequest()
    let handler = Vision.ImageRequestHandler(inputImage)
    guard let observation = try await handler.perform(request) else {
        throw ForegroundError.missingObservation
    }

    let maskBuffer = try observation.generateScaledMask(
        for: observation.allInstances,
        scaledToImageFrom: handler
    )
    let maskImage = CIImage(cvPixelBuffer: maskBuffer)
    let transparentBackground = CIImage(
        color: CIColor(red: 0, green: 0, blue: 0, alpha: 0)
    ).cropped(to: inputImage.extent)
    let foreground = inputImage.applyingFilter(
        "CIBlendWithMask",
        parameters: [
            kCIInputBackgroundImageKey: transparentBackground,
            kCIInputMaskImageKey: maskImage,
        ]
    ).cropped(to: inputImage.extent)

    guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
        throw ForegroundError.missingColorSpace
    }
    let context = CIContext(options: [.useSoftwareRenderer: false])
    try FileManager.default.createDirectory(
        at: outputURL.deletingLastPathComponent(),
        withIntermediateDirectories: true
    )
    try context.writePNGRepresentation(
        of: foreground,
        to: outputURL,
        format: .RGBA8,
        colorSpace: colorSpace
    )
}

func run() async throws {
    let paths = Array(CommandLine.arguments.dropFirst())
    guard !paths.isEmpty, paths.count.isMultiple(of: 2) else {
        throw ForegroundError.invalidArguments
    }
    for index in stride(from: 0, to: paths.count, by: 2) {
        try await extractForeground(
            inputURL: URL(fileURLWithPath: paths[index]),
            outputURL: URL(fileURLWithPath: paths[index + 1])
        )
    }
}

@main
struct ForegroundTool {
    static func main() async {
        do {
            try await run()
        } catch {
            FileHandle.standardError.write(
                Data("error: \(error)\n".utf8)
            )
            exit(1)
        }
    }
}
