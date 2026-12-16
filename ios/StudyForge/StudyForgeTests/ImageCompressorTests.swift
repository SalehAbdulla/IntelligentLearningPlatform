//
//  ImageCompressorTests.swift
//  StudyForgeTests
//
//  C04 — the downscale that keeps the media quota and the mobile bill sane.
//
//  What matters here is not "smaller bytes" but the two boundaries: a photo above the ceiling is
//  resized to it while keeping its aspect ratio, and an image already under the ceiling is left
//  COMPLETELY alone — not re-encoded, not converted, not made bigger by "optimising" it.
//

import Testing
import UIKit
@testable import StudyForge

@Suite("C04 image compressor")
struct ImageCompressorTests {

    private func imageData(width: Int, height: Int) -> Data {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: width, height: height),
            format: format
        )
        let image = renderer.image { context in
            UIColor.systemIndigo.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height / 2))
        }
        return image.pngData() ?? Data()
    }

    @Test("A large photo is downscaled to the ceiling")
    func largeIsDownscaled() throws {
        let data = imageData(width: 4_000, height: 3_000)
        let result = try #require(ImageCompressor().process(data))

        #expect(result.didResize)
        #expect(result.pixelWidth == 2_000)
        #expect(result.pixelHeight == 1_500)
        #expect(result.finalBytes < result.originalBytes)
        #expect(result.sizeSummary.contains("→"))
    }

    @Test("An image already under the ceiling is left alone")
    func smallIsUntouched() throws {
        let data = imageData(width: 200, height: 100)
        let result = try #require(ImageCompressor().process(data))

        #expect(result.didResize == false)
        #expect(result.finalBytes == data.count)
        #expect(result.data == data)
    }

    @Test("A portrait image keeps its aspect ratio")
    func portrait() throws {
        let result = try #require(ImageCompressor().process(imageData(width: 1_500, height: 3_000)))

        #expect(result.pixelHeight == 2_000)
        #expect(result.pixelWidth == 1_000)
    }

    @Test("Bytes that are not an image are refused, not guessed at")
    func notAnImage() {
        #expect(ImageCompressor().process(Data("not an image".utf8)) == nil)
    }

    @Test("The size summary is readable at both scales")
    func sizeSummary() {
        #expect(ImageCompressor.Result.format(240_000).hasSuffix("KB"))
        #expect(ImageCompressor.Result.format(3_200_000).hasSuffix("MB"))
    }
}
