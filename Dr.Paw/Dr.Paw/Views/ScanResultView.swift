//
//  ScanResultView.swift
//  Dr.Paw
//

import SwiftUI
import UIKit

struct ScanResultView: View {
    let image: UIImage

    @State private var resultText: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel("Selected animal photo")

            HStack(spacing: 10) {
                if let resultText {
                    Text(resultText)
                        .multilineTextAlignment(.center)
                } else {
                    ProgressView().tint(.white)
                    Text("Analyzing…")
                }
            }
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .background(.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 26))
            .padding(.horizontal, 20)
            .padding(.bottom, 52)
        }
        .task {
            do {
                let result = try await AnimalClassifier.classify(image)
                guard !Task.isCancelled else { return }
                if let result {
                    let percent = Int((result.confidence * 100).rounded())
                    if result.confidence > AnimalClassifier.confidenceThreshold {
                        resultText = "\(result.label) — \(percent)% confident"
                    } else {
                        resultText = "Possible match · \(result.label) (\(percent)%)\nTry a clearer photo to confirm."
                    }
                } else {
                    resultText = "Couldn’t identify an animal. Try a clearer photo."
                }
            } catch {
                guard !Task.isCancelled else { return }
                #if targetEnvironment(simulator)
                resultText = "Couldn’t analyze this photo in Simulator. Try scanning on an iPhone."
                #else
                resultText = "Couldn’t analyze this photo. Please try again."
                #endif
            }
        }
    }
}
