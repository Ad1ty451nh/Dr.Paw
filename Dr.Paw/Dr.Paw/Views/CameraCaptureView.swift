//
//  CameraCaptureView.swift
//  Dr.Paw
//

import AVFoundation
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

struct CameraCaptureView: View {
    let onClose: () -> Void

    @State private var showCamera = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var image: UIImage?
    @State private var errorMessage: String?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.appBackground.ignoresSafeArea()

            if let image {
                ScanResultView(image: image)
            } else if selectedPhoto != nil {
                ProgressView("Loading photo…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                sourcePicker
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.title3.bold())
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(.black.opacity(0.7), in: Circle())
            }
            .accessibilityLabel("Close scanner")
            .padding(16)
        }
        .toolbar(.hidden, for: .tabBar)
        .fullScreenCover(isPresented: $showCamera, onDismiss: {
            // Wait until UIKit has finished dismissing before changing tabs.
            if image == nil { onClose() }
        }) {
            NativeCameraPicker { photo in
                image = photo
                showCamera = false
            }
            .ignoresSafeArea()
        }
        .task(id: selectedPhoto) {
            guard let selectedPhoto else { return }
            let photo = await Self.loadPhoto(selectedPhoto)
            guard !Task.isCancelled else { return }
            image = photo
            self.selectedPhoto = nil
            if photo == nil {
                errorMessage = "Couldn’t load this photo. Try another one."
            }
        }
    }

    private var sourcePicker: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 44))
                    .frame(width: 96, height: 96)
                    .background(Color.appBlush, in: Circle())

                Text("Identify an animal")
                    .font(.system(.title, design: .rounded, weight: .bold))

                Text("Use a clear photo of one animal.")
                    .foregroundStyle(Color.appTextSecondary)
                    .padding(.bottom, 12)

                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button {
                        Task {
                            if await AVCaptureDevice.requestAccess(for: .video) {
                                errorMessage = nil
                                showCamera = true
                            } else {
                                errorMessage = "Camera access is off. Allow access in Settings or choose a photo from your gallery."
                            }
                        }
                    } label: {
                        Label("Take Photo", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(Color.appOnBrand)
                            .background(Color.appBrand, in: Capsule())
                    }
                }

                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label("Choose from Gallery", systemImage: "photo.on.rectangle")
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(Color.appSurface, in: Capsule())
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                }
            }
            .font(.headline)
            .foregroundStyle(Color.appTextPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: 400)
            .padding(.horizontal, 28)
            .padding(.vertical, 80)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
    }

    // Downsample large library photos and apply their EXIF orientation before display.
    @concurrent
    private static func loadPhoto(_ item: PhotosPickerItem) async -> UIImage? {
        guard let data = try? await item.loadTransferable(type: Data.self),
              !Task.isCancelled,
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 2048
        ]
        guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return UIImage(cgImage: thumbnail)
    }
}

private struct NativeCameraPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void

        init(onFinish: @escaping (UIImage?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
