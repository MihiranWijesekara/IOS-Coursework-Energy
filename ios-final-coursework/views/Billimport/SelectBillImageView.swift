//
//  SelectBillImageView.swift
//  ios-final-coursework
//
//  Interactive Bill Selection, VisionKit Document Camera, Simulator Real-OCR
//  Sample Bills, and Vision OCR Trigger Screen.
//

import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
#if canImport(VisionKit)
import VisionKit
#endif

public struct SelectBillImageView: View {
    @EnvironmentObject var navState: AppNavigationState
    @State private var vm = BillImportViewModel()
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var showCameraPicker = false
    @State private var showFileImporter = false
    @State private var inputImage: UIImage? = nil
    @State private var selectedPreset: SampleSriLankanBillPreset = .septemberLECO

    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CustomBackButton(title: "Bill Analysis") {
                navState.navigate(to: .billAnalysis)
            }
            .padding(.top, 12)
            .padding(.bottom, 20)
            .padding(.horizontal, 24)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Select Bill Image")
                            .font(.title.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textPrimary)

                        Text("Choose a clear screenshot, scan with camera, or test a Sri Lankan sample bill with Apple Vision OCR.")
                            .font(.subheadline)
                            .foregroundColor(EnergyLensTheme.textSecondary)
                    }
                    .padding(.bottom, 4)

                    // Photo Picker Button
                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        HStack(spacing: 12) {
                            if vm.isProcessing {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.9)
                            } else {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.headline.weight(.semibold))
                                    .foregroundColor(.white)
                            }

                            Text(vm.isProcessing ? "Processing with Apple Vision..." : (inputImage != nil ? "Change Selected Image" : "Choose from Photos"))
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(.vertical, 16)
                        .padding(.horizontal, 18)
                        .background(EnergyLensTheme.buttonGradient)
                        .cornerRadius(14)
                        .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 3)
                    }
                    .disabled(vm.isProcessing)
                    .onChange(of: selectedPhotoItem) { _, newItem in
                        Task { await handlePhotoSelection(newItem) }
                    }

                    // VisionKit Document Camera Button (LO4 Camera Sensor)
                    Button {
                        showCameraPicker = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.viewfinder")
                                .font(.headline.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)

                            Text("Scan Document with Camera (VisionKit)")
                                .font(.headline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.infoSkyBlueText.opacity(0.8))
                        }
                        .padding(.vertical, 16)
                        .padding(.horizontal, 18)
                        .background(EnergyLensTheme.infoSkyBlueBg)
                        .cornerRadius(14)
                    }
                    .disabled(vm.isProcessing)
                    .sheet(isPresented: $showCameraPicker) {
                        DocumentCameraOrPicker(
                            onImageCaptured: { image in
                                Task { await runVisionOCR(on: image) }
                            }
                        )
                    }

                    // PDF / Document Importer Button
                    Button {
                        showFileImporter = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "doc.richtext")
                                .font(.headline.weight(.semibold))
                                .foregroundColor(EnergyLensTheme.textPrimary)

                            Text("Import PDF / Bill from Files")
                                .font(.headline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textPrimary)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textMuted)
                        }
                        .padding(.vertical, 16)
                        .padding(.horizontal, 18)
                        .background(EnergyLensTheme.secondarySurface)
                        .cornerRadius(14)
                    }
                    .disabled(vm.isProcessing)
                    .fileImporter(
                        isPresented: $showFileImporter,
                        allowedContentTypes: [.pdf, .image, .png, .jpeg],
                        allowsMultipleSelection: false
                    ) { result in
                        handleFileImport(result)
                    }

                    // Simulator Real-OCR Sample Bill Picker
                    VStack(alignment: .leading, spacing: 10) {
                        Text("LOAD SAMPLE SRI LANKAN BILL (REAL VISION OCR)")
                            .font(.caption.weight(.bold))
                            .foregroundColor(EnergyLensTheme.textSecondary)
                            .tracking(0.6)

                        Picker("Sample Bill Preset", selection: $selectedPreset) {
                            ForEach(SampleSriLankanBillPreset.allCases) { preset in
                                Text(preset.rawValue).tag(preset)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(EnergyLensTheme.accentGreen)
                        .onChange(of: selectedPreset) { _, newPreset in
                            if let rendered = SampleBillDocumentView.renderHighDPIImage(preset: newPreset) {
                                inputImage = rendered
                                navState.selectedBillImage = rendered
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(EnergyLensTheme.mintHighlight)
                    .cornerRadius(14)

                    // Preview of Selected Image OR Reference Sample Bill
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(inputImage != nil ? "SELECTED BILL IMAGE PREVIEW" : "SAMPLE BILL TEMPLATE (READY FOR OCR)")
                                .font(.caption.weight(.bold))
                                .foregroundColor(EnergyLensTheme.textSecondary)
                                .tracking(0.6)

                            Spacer()

                            if inputImage != nil {
                                Button {
                                    inputImage = nil
                                    navState.selectedBillImage = nil
                                } label: {
                                    Text("Remove")
                                        .font(.caption.weight(.semibold))
                                        .foregroundColor(.red)
                                }
                            }
                        }
                        .padding(.top, 4)

                        if let image = inputImage ?? navState.selectedBillImage {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 260)
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(EnergyLensTheme.accentGreen, lineWidth: 2)
                                )
                                .shadow(color: Color.black.opacity(0.1), radius: 8, x: 0, y: 4)
                        } else {
                            SampleBillDocumentView(preset: selectedPreset)
                        }
                    }

                    // Extract Button (always runs real Vision OCR, rasterizing template if needed)
                    Button {
                        Task {
                            if let image = inputImage ?? navState.selectedBillImage {
                                await runVisionOCR(on: image)
                            } else if let rendered = SampleBillDocumentView.renderHighDPIImage(preset: selectedPreset) {
                                await runVisionOCR(on: rendered)
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            if vm.isProcessing {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: "doc.text.fill")
                                    .font(.headline.weight(.semibold))
                                    .foregroundColor(.white)
                            }

                            Text(vm.isProcessing ? "Extracting..." : "Extract Bill Information")
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)

                            Spacer()

                            Image(systemName: "arrow.right")
                                .font(.subheadline.weight(.bold))
                                .foregroundColor(.white.opacity(0.85))
                        }
                        .padding(.vertical, 16)
                        .padding(.horizontal, 18)
                        .background(EnergyLensTheme.buttonGradient)
                        .cornerRadius(14)
                        .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 3)
                    }
                    .disabled(vm.isProcessing)

                    if !vm.errorMessage.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.red)
                            Text(vm.errorMessage)
                                .font(.caption.weight(.medium))
                                .foregroundColor(.red)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
        }
        .background(EnergyLensTheme.screenBackground.ignoresSafeArea())
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        if let data = try? await item.loadTransferable(type: Data.self),
           let loaded = UIImage(data: data) {
            await runVisionOCR(on: loaded)
        } else {
            vm.errorMessage = "Could not load the selected image."
        }
    }

    private func runVisionOCR(on image: UIImage) async {
        inputImage = image
        let success = await vm.processImage(image, navState: navState)
        if success {
            navState.navigate(to: .reviewBill)
        } else {
            navState.navigate(to: .billScanError)
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            Task {
                if url.pathExtension.lowercased() == "pdf" {
                    let success = await vm.processPDF(url: url, navState: navState)
                    navState.navigate(to: success ? .reviewBill : .billScanError)
                } else {
                    let accessing = url.startAccessingSecurityScopedResource()
                    defer { if accessing { url.stopAccessingSecurityScopedResource() } }
                    if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                        await runVisionOCR(on: image)
                    } else {
                        vm.errorMessage = "The selected file could not be decoded as an image."
                    }
                }
            }
        case .failure(let error):
            vm.errorMessage = "File selection cancelled: \(error.localizedDescription)"
        }
    }
}

// MARK: - VisionKit Document Camera with UIImagePickerController Fallback
struct DocumentCameraOrPicker: UIViewControllerRepresentable {
    var onImageCaptured: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIViewController {
        #if canImport(VisionKit)
        if VNDocumentCameraViewController.isSupported {
            let scanner = VNDocumentCameraViewController()
            scanner.delegate = context.coordinator
            return scanner
        }
        #endif
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: DocumentCameraOrPicker

        init(_ parent: DocumentCameraOrPicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.onImageCaptured(uiImage)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#if canImport(VisionKit)
extension DocumentCameraOrPicker.Coordinator: VNDocumentCameraViewControllerDelegate {
    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        if scan.pageCount > 0 {
            let image = scan.imageOfPage(at: 0)
            parent.onImageCaptured(image)
        }
        parent.dismiss()
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        parent.dismiss()
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
        parent.dismiss()
    }
}
#endif
