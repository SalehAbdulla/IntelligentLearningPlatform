//
//  ImageCompressor.swift
//  StudyForge
//
//  C04 — downscale and compress a photo before it is stored or uploaded.
//
//  WHY THIS EXISTS AT ALL
//  ----------------------
//  A modern phone photo is 3–8 MB at 4032 × 3024. A page of notes is perfectly readable at
//  2000 px on its longest edge, which is roughly a third of the pixels and about a tenth of the
//  bytes. Doing this here, on the device, is what keeps the media quota and the mobile data bill
//  sane — and it is invisible to the student, which is why the import sheet reports the before and
//  after sizes rather than doing it silently.
//
//  WHY IT NEVER FAILS THE IMPORT
//  -----------------------------
//  If a photo cannot be re-encoded (an unusual format, a corrupt file), the original bytes are
//  returned with `didResize == false`. A compression step is a saving, never a gate.
//

import Foundation
import UIKit

struct ImageCompressor {

    struct Result: Equatable, Sendable {
        let data: Data
        let pixelWidth: Int
        let pixelHeight: Int
        let originalBytes: Int
        let finalBytes: Int
        let didResize: Bool

        /// "1.2 MB → 240 KB", for the import sheet. Whole KB under a megabyte, one decimal above,
        /// because "2.4 MB → 2.0 MB" is the kind of number a student can act on.
        var sizeSummary: String {
            "\(Self.format(originalBytes)) → \(Self.format(finalBytes))"
        }

        static func format(_ bytes: Int) -> String {
            let kb = Double(bytes) / 1024
            if kb < 1024 { return "\(Int(kb.rounded())) KB" }
            return String(format: "%.1f MB", kb / 1024)
        }
    }

    /// Longest edge the stored image keeps. 2000 px is ~2× the width of a page at reading size, so
    /// text stays crisp when zoomed without carrying three times the pixels.
    var maxDimension: CGFloat = 2000

    /// JPEG quality. 0.8 is the point past which extra bytes stop buying visible detail.
    var quality: CGFloat = 0.8

    func compress(_ data: Data, fallback mimeIsJPEG: Bool = true) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return scaledJPEG(image) ?? (mimeIsJPEG ? data : nil)
    }

    /// The full result, including the numbers the sheet reports.
    func process(_ data: Data, fallback: Bool = true) -> Result? {
        guard let image = UIImage(data: data) else { return nil }

        let originalPixels = image.pixelSize
        let resized = scaledJPEG(image)
        let output = resized ?? (fallback ? data : nil)
        guard let output else { return nil }

        let finalPixels = resized.flatMap { UIImage(data: $0)?.pixelSize } ?? originalPixels

        return Result(
            data: output,
            pixelWidth: Int(finalPixels.width.rounded()),
            pixelHeight: Int(finalPixels.height.rounded()),
            originalBytes: data.count,
            finalBytes: output.count,
            didResize: resized != nil
        )
    }

    /// Downscales only when the image is actually larger than the ceiling.
    ///
    /// Returns `nil` when no resize is needed — NOT a re-encoded copy. `nil` is what makes
    /// `didResize` honest and what keeps a small screenshot's original bytes (and its PNG
    /// transparency) untouched.
    private func scaledJPEG(_ image: UIImage) -> Data? {
        let size = image.pixelSize
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return nil }

        let ratio = maxDimension / longest
        let target = CGSize(width: size.width * ratio, height: size.height * ratio)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let scaled = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return scaled.jpegData(compressionQuality: quality)
    }
}

private extension UIImage {
    /// The size in PIXELS, not points: `UIImage.size` is in points scaled by `scale`, and comparing
    /// a 4032 px photo by its point size would let a 3× image through untouched.
    var pixelSize: CGSize {
        guard let cgImage else { return size }
        return CGSize(width: cgImage.width, height: cgImage.height)
    }
}
