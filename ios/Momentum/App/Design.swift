import SwiftUI

enum Theme {
    static let background=Color(hex:0x0B0D12), secondary=Color(hex:0x151922), card=Color(hex:0x1C222D)
    static let text=Color(hex:0xF8FAFC), muted=Color(hex:0x9CA3AF), accent=Color(hex:0xEF4444)
    static let protein=Color(hex:0x60A5FA), carbs=Color(hex:0xF59E0B), fat=Color(hex:0xA78BFA), positive=Color(hex:0x22C55E)
}
extension Color { init(hex: UInt32) { self.init(.sRGB,red:Double((hex>>16)&255)/255,green:Double((hex>>8)&255)/255,blue:Double(hex&255)/255,opacity:1) } }
struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { VStack(alignment:.leading,spacing:16) { content }.padding(18).frame(maxWidth:.infinity,alignment:.leading).background(Theme.card,in:RoundedRectangle(cornerRadius:18)) }
}
struct Metric: View {
    var title: String; var value: String; var footnote: String = ""
    var body: some View { VStack(alignment:.leading,spacing:5) { Text(title).font(.caption).foregroundStyle(Theme.muted); Text(value).font(.title2.bold()).monospacedDigit(); if !footnote.isEmpty { Text(footnote).font(.caption2).foregroundStyle(Theme.muted) } }.frame(maxWidth:.infinity,alignment:.leading).accessibilityElement(children:.combine) }
}
struct MacroBar: View {
    var label: String; var eaten: Double?; var target: Double; var color: Color
    var body: some View { VStack(alignment:.leading,spacing:6) { HStack { Text(label).font(.subheadline); Spacer(); Text(eaten.map { "\($0.formatted(.number.precision(.fractionLength(0)))) / \(target.formatted(.number.precision(.fractionLength(0)))) g" } ?? "Not logged").font(.caption).foregroundStyle(Theme.muted) }; ProgressView(value:min(max(eaten ?? 0,0),target),total:max(target,1)).tint(color); if let eaten { Text("\((target-eaten).formatted(.number.precision(.fractionLength(0)))) g remaining").font(.caption2).foregroundStyle(Theme.muted) } }.accessibilityElement(children:.combine) }
}
extension View {
    func appBackground() -> some View { self.scrollContentBackground(.hidden).background(Theme.background) }
}
