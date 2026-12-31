//
//  ImageTextExtractor.swift
//  StudyForge
//
//  On-device OCR for a photo or a scan — C03's Photos source and C05's extraction, for images.
//
//  WHY VISION AND NOT AN SDK
//  -------------------------
//  `VNRecognizeTextRequest` runs on the device, ships with iOS, and costs nothing per page. That
//  is the same reason `PdfKitTextExtractor` exists: extraction is what makes the rest of F02
//  possible (search matches the text, summaries are grounded in it), so it must keep working
//  offline and without a quota.
//
//  WHY IT IS A PROTOCOL
//  --------------------
//  A unit test cannot assert on Vision's accuracy, and it should not try. The importer needs to
//  know "text came out, or a named failure did" — so the seam is the extractor, and a test drives
//  the import path with a stub while the real one is exercised by hand on a device.
//

import Foundation
import Vision

/// Extracts text from an image.
protocol ImageTextExtraction: Sendable {
    func extractText(fromImageData data: Data) async throws -> String
}

/// The real extractor: Vision, on the device.
struct VisionImageTextExtractor: ImageTextExtraction {

    func extractText(fromImageData data: Data) async throws -> String {
        try await Task.detached(priority: .userInitiated) {
            try Self.recognise(data)
        }.value
    }

    /// Runs the request synchronously on whatever queue the task gives it.
    ///
    /// `accurate` rather than `fast`: a study material is read once and quoted many times, so the
    /// extra few hundred milliseconds buy text a summary can be trusted against. Language
    /// correction is on for the same reason — it fixes the dropped apostrophes that make a
    /// keyword search miss.
    private static func recognise(_ data: Data) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(data: data, options: [:])
        try handler.perform([request])

        let observations = request.results ?? []
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }

        let text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw MaterialError.noTextFound }
        return text
    }
}
