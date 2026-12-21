//
//  AnimalClassifier.swift
//  Dr.Paw
//
//  Created by Adityasinh on 23/09/26.
//

import CoreML
import UIKit
import Vision

enum AnimalClassifier {
    static let confidenceThreshold: Float = 0.75

    // Vision performs synchronous work. Keep both model loads and predictions off the UI thread.
    @concurrent
    static func classify(_ image: UIImage) async throws -> (label: String, confidence: Float)? {
        try Task.checkCancellation()
        guard let pixels = image.cgImage else { throw ClassificationError.invalidImage }
        let handler = VNImageRequestHandler(cgImage: pixels, orientation: image.visionOrientation)
        let config = MLModelConfiguration()
        let species = try predict(SpeciesClassifier_(configuration: config).model, using: handler)
        guard species.confidence > confidenceThreshold else { return nil }

        try Task.checkCancellation()
        let specialist: MLModel
        switch species.identifier {
        case "Dogs":
            specialist = try DogBreedClassifier(configuration: config).model
        case "Cats":
            specialist = try CatBreedClassifier(configuration: config).model
        case "Birds":
            specialist = try BirdClassifier(configuration: config).model
        case "FarmAnimals":
            specialist = try FarmAnimalClassifier(configuration: config).model
        case "Rodents":
            specialist = try RodentClassifier(configuration: config).model
        case "Turtles":
            return ("Turtle", species.confidence)
        default:
            return nil
        }

        let breed = try predict(specialist, using: handler)
        if species.identifier == "Dogs", let name = ClassifierLabelMap.toAnimalName[breed.identifier] {
            return (name, breed.confidence)
        }
        return (breed.identifier, breed.confidence)
    }

    private static func predict(_ model: MLModel, using handler: VNImageRequestHandler) throws -> VNClassificationObservation {
        let request = VNCoreMLRequest(model: try VNCoreMLModel(for: model))
        try handler.perform([request])
        guard let result = request.results?.first as? VNClassificationObservation else {
            throw ClassificationError.missingPrediction
        }
        return result
    }

    private enum ClassificationError: Error {
        case invalidImage, missingPrediction
    }
}

// Camera photos can store rotation separately from the pixels.
private extension UIImage {
    var visionOrientation: CGImagePropertyOrientation {
        switch imageOrientation {
        case .up: .up
        case .down: .down
        case .left: .left
        case .right: .right
        case .upMirrored: .upMirrored
        case .downMirrored: .downMirrored
        case .leftMirrored: .leftMirrored
        case .rightMirrored: .rightMirrored
        @unknown default: .up
        }
    }
}
