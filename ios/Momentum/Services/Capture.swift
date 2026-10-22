import SwiftUI
import AVFoundation
import VisionKit

struct CameraPicker:UIViewControllerRepresentable {
    var onImage:(UIImage)->Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context:Context) -> UIImagePickerController { let c=UIImagePickerController();c.sourceType = .camera;c.cameraCaptureMode = .photo;c.delegate=context.coordinator;return c }
    func updateUIViewController(_ uiViewController:UIImagePickerController,context:Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate {
        let parent:CameraPicker;init(_ parent:CameraPicker){self.parent=parent}
        func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]) { if let image=info[.originalImage] as? UIImage { parent.onImage(image) };parent.dismiss() }
        func imagePickerControllerDidCancel(_ picker:UIImagePickerController) { parent.dismiss() }
    }
}
struct BarcodeScanner:UIViewControllerRepresentable {
    var onCode:(String)->Void
    func makeCoordinator() -> Coordinator { Coordinator(onCode:onCode) }
    func makeUIViewController(context:Context) -> DataScannerViewController {
        let c=DataScannerViewController(recognizedDataTypes:[.barcode(symbologies:[.ean8,.ean13,.upce,.code128])],qualityLevel:.balanced,recognizesMultipleItems:false,isHighFrameRateTrackingEnabled:false,isPinchToZoomEnabled:true,isGuidanceEnabled:true,isHighlightingEnabled:true)
        c.delegate=context.coordinator
        do { try c.startScanning() } catch { context.coordinator.onCode("") }
        return c
    }
    func updateUIViewController(_ uiViewController:DataScannerViewController,context:Context) {}
    static func dismantleUIViewController(_ uiViewController:DataScannerViewController,coordinator:Coordinator) { uiViewController.stopScanning() }
    final class Coordinator:NSObject,DataScannerViewControllerDelegate {
        let onCode:(String)->Void;private var delivered=false
        init(onCode:@escaping(String)->Void){self.onCode=onCode}
        func dataScanner(_ dataScanner:DataScannerViewController,didAdd addedItems:[RecognizedItem],allItems:[RecognizedItem]) {
            guard !delivered else { return }
            for item in addedItems { if case .barcode(let barcode)=item,let value=barcode.payloadStringValue { delivered=true;onCode(value);dataScanner.stopScanning();break } }
        }
    }
}
extension UIImage {
    func mealJPEG() -> Data? {
        let ratio=min(1,1536/max(size.width,size.height)),target=CGSize(width:size.width*ratio,height:size.height*ratio)
        let format=UIGraphicsImageRendererFormat();format.scale=1
        return UIGraphicsImageRenderer(size:target,format:format).image { _ in draw(in:CGRect(origin:.zero,size:target)) }.jpegData(compressionQuality:0.8) // renderer strips location/EXIF metadata
    }
}
