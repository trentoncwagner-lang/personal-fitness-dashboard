import SwiftUI
import PhotosUI
import AVFoundation
import VisionKit

struct IntelligenceEntryView:View {
    let action:QuickAction;let profile:UserSettings
    @Environment(\.dismiss) private var dismiss
    @Environment(AppStore.self) private var store
    @State private var description=""
    @State private var barcode=""
    @State private var photoItem:PhotosPickerItem?
    @State private var photo:Data?
    @State private var camera=false
    @State private var scanner=false
    @State private var busy=false
    @State private var failure:String?
    @State private var draft:MealDraft?
    @State private var manual=false
    @State private var photoLoading=false
    var body:some View {
        Form {
            Section {
                Text(action == .barcode ? "Product lookup uses crowdsourced Open Food Facts data via your private proxy. Verify it against the package label.":"Analysis sends only this description and selected photo to your private proxy and OpenAI when you tap Analyze. Estimates require your review and are never saved automatically.").font(.caption).foregroundStyle(Theme.muted)
                if !profile.aiEnabled { Text("AI is off. Configure the private HTTPS service in Settings, or use manual entry.").foregroundStyle(Theme.carbs) }
            }
            if action == .photo {
                Section("Meal photo") {
                    if let photo,let image=UIImage(data:photo) { Image(uiImage:image).resizable().scaledToFit().frame(maxHeight:230);Button("Remove photo",role:.destructive) { self.photo=nil } }
                    PhotosPicker(selection:$photoItem,matching:.images) { Label("Choose photo",systemImage:"photo") }
                    Button { Task { await openCamera() } } label:{Label("Take photo",systemImage:"camera")}
                    if photoLoading { ProgressView("Preparing photo…") }
                }
            }
            if action == .barcode {
                Section("Product barcode") { TextField("Barcode digits",text:$barcode).keyboardType(.numberPad);Button("Scan with camera") { Task { await openScanner() } };Text("If no product is found, use manual entry.").font(.caption) }
            } else {
                Section(action == .search ? "Food or restaurant item":"Describe what you ate") {
                    TextField(action == .search ? "Restaurant and menu item, or food name":"Half a burrito and a banana",text:$description,axis:.vertical).lineLimit(3...6)
                    if action == .search { Text("This is an AI estimate, not an official restaurant database or verified internet search. Use package/menu values manually if known.").font(.caption).foregroundStyle(Theme.carbs) }
                    if action == .photo { Text("Include how much you ate, plate size if known, and oils or sauces. Clarify whether the photo shows the original portion or the amount eaten.").font(.caption).foregroundStyle(Theme.muted) }
                }
            }
            if let failure { Section { Text(failure).foregroundStyle(Theme.carbs) } }
            Section {
                Button(action == .barcode ? "Look up product":"Analyze and review estimate") { Task { await analyze() } }.disabled(busy || photoLoading || !profile.aiEnabled || (action == .barcode ? barcode.isEmpty : description.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && photo == nil))
                if busy { ProgressView("Waiting for service…") }
                Button("Enter nutrition manually") { manual=true }
            }
        }.appBackground().navigationTitle(action.rawValue).toolbar { Button("Cancel") { dismiss() } }
            .onChange(of:photoItem) { _,item in Task { photoLoading=true;defer { photoLoading=false };do { guard let bytes=try await item?.loadTransferable(type:Data.self),let image=UIImage(data:bytes),let jpeg=image.mealJPEG() else { throw AIFailure.invalid };photo=jpeg } catch { failure="This photo could not be prepared. Choose another or use manual entry." } } }
            .sheet(isPresented:$camera) { CameraPicker { image in photo=image.mealJPEG() }.ignoresSafeArea() }
            .sheet(isPresented:$scanner) { BarcodeScanner { code in scanner=false;if code.isEmpty { failure="Scanner could not start. Enter the barcode digits manually." } else { barcode=code } }.ignoresSafeArea() }
            .sheet(item:$draft) { draft in NavigationStack { MealEditor(draft:draft,date:store.selectedDate) }.environment(store) }
            .sheet(isPresented:$manual) { NavigationStack { MealEditor(date:store.selectedDate) }.environment(store) }
    }
    private func analyze() async {
        busy=true;failure=nil;defer { busy=false }
        do { let client=try AIClient(profile:profile);let estimate:MealEstimate
            if action == .barcode { estimate=try await client.barcode(barcode) } else { estimate=try await client.analyze(description:description,image:photo) }
            draft=try estimate.draft(method:action == .barcode ? "Barcode":"AI \(action.rawValue)",photo:photo)
        } catch { failure=error.localizedDescription }
    }
    private func permission() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for:.video) { case .authorized:return true;case .notDetermined:return await AVCaptureDevice.requestAccess(for:.video);default:return false }
    }
    private func openCamera() async {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { failure="Camera unavailable. Choose a photo instead.";return }
        if await permission() { camera=true } else { failure="Camera access is off. Enable it in iPhone Settings or choose a photo." }
    }
    private func openScanner() async {
        guard await permission() else { failure="Camera access is off. Enter barcode digits manually.";return }
        guard DataScannerViewController.isSupported,DataScannerViewController.isAvailable else { failure="Live barcode scanning is unavailable on this device. Enter the digits manually.";return };scanner=true
    }
}
