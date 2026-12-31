//
//  MaterialCoverRenderer.swift
//  StudyForge
//
//  Turns the bytes an import already holds into the small JPEG a library row shows.
//
//  WHY IT RUNS AT IMPORT AND NOT AT DISPLAY
//  ----------------------------------------
//  The bytes are in hand exactly once — during the import — and never again, because the file is not
//  kept. Rendering a cover while the data is loaded is free; rendering it later would mean either
//  keeping the original or re-fetching it. So this is a one-shot at import, and its output is the only
//  survivor.
//
//  WHY A FIXED RENDER SIZE
//  -----------------------
//  A row draws the cover at 40–44 pt, so 2× on the largest iPhone is ~88 px. Rendering at 240 px keeps
//  it sharp at that size (and in the larger list style) while staying a few kilobytes, which matters
//  because these are per-material files on a student's device.
//

import Foundation
import PDFKit
import UIKit

enum MaterialCoverRenderer {

    /// Long edge of the rendered cover, in pixels.
    static let renderSize: CGFloat = 240

    /// The first page of a PDF, as a JPEG. `nil` when the data is not a readable PDF or the page
    /// cannot be drawn — never a reason to fail an import.
    static func cover(fromPDF data: Data, maxEdge: CGFloat = renderSize) -> Data? {
        guard let document = PDFDocument(data: data),
              let page = document.page(at: 0) else { return nil }

        // The page box is what the page believes its size is; the thumbnail box is what it draws.
        let bounds = page.bounds(for: .mediaBox)
        guard bounds.width > 0, bounds.height > 0 else { return nil }

        let scale = maxEdge / max(bounds.width, bounds.height)
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)

        // Scale 1 on purpose: `renderSize` is a PIXEL budget, not a point one. Left at the device
        // scale a 240 pt cover becomes 720 px and three times the file, for an image a 44 pt row
        // cannot tell apart.
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { context in
            // A PDF page is transparent until drawn; white is what a student sees on paper, and it
            // keeps the cover from turning into a muddy dark tile in the row.
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let cgContext = context.cgContext
            cgContext.saveGState()
            cgContext.translateBy(x: 0, y: size.height)
            cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: cgContext)
            cgContext.restoreGState()
        }
        return image.jpegData(compressionQuality: 0.7)
    }

    /// A photo, downscaled and cropped to the same long edge.
    static func cover(fromImage data: Data, maxEdge: CGFloat = renderSize) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        return cover(fromImage: image, maxEdge: maxEdge)
    }

    static func cover(fromImage image: UIImage, maxEdge: CGFloat = renderSize) -> Data? {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }

        let scale = min(1, maxEdge / longest)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let drawn = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return drawn.jpegData(compressionQuality: 0.7)
    }
}
