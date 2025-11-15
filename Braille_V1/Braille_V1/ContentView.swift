//
//  ContentView.swift
//  Braille_V1
//
//  Created by Oliver Park on 10/25/25.
//

import SwiftUI
import UIKit

enum BrailleLanguage: String, CaseIterable, Identifiable {
    case english = "English"
    case korean = "한국어"
    var id: String { rawValue }
}

// MARK: - Simple Braille Model (no private APIs)
fileprivate struct BrailleCell {
    // Active dot indices 1...6
    let dots: Set<Int>
}

fileprivate struct BrailleMap {
    let cells: [BrailleCell]
}

// MARK: - English mapping (Grade 1 subset)
private let englishMapping: [Character: Set<Int>] = [
    "a": [1],
    "b": [1,2],
    "c": [1,4],
    "d": [1,4,5],
    "e": [1,5],
    "f": [1,2,4],
    "g": [1,2,4,5],
    "h": [1,2,5],
    "i": [2,4],
    "j": [2,4,5],
    "k": [1,3],
    "l": [1,2,3],
    "m": [1,3,4],
    "n": [1,3,4,5],
    "o": [1,3,5],
    "p": [1,2,3,4],
    "q": [1,2,3,4,5],
    "r": [1,2,3,5],
    "s": [2,3,4],
    "t": [2,3,4,5],
    "u": [1,3,6],
    "v": [1,2,3,6],
    "w": [2,4,5,6],
    "x": [1,3,4,6],
    "y": [1,3,4,5,6],
    "z": [1,3,5,6],
    " ": []
]

// MARK: - Korean Hangul decomposition
private struct JamoTriplet { let cho: Character?; let jung: Character?; let jong: Character? }

private func decomposeHangul(_ scalar: UnicodeScalar) -> JamoTriplet? {
    // Hangul syllables range
    let SBase = 0xAC00
    let LBase = 0x1100
    let VBase = 0x1161
    let TBase = 0x11A7
    let LCount = 19
    let VCount = 21
    let TCount = 28
    let NCount = VCount * TCount
    let SCount = LCount * NCount

    let s = Int(scalar.value)
    guard s >= SBase && s < SBase + SCount else { return nil }

    let SIndex = s - SBase
    let LIndex = SIndex / NCount
    let VIndex = (SIndex % NCount) / TCount
    let TIndex = SIndex % TCount

    let cho = Character(UnicodeScalar(LBase + LIndex)!)
    let jung = Character(UnicodeScalar(VBase + VIndex)!)
    let jong: Character? = TIndex == 0 ? nil : Character(UnicodeScalar(TBase + TIndex)!)
    return JamoTriplet(cho: cho, jung: jung, jong: jong)
}

// MARK: - Korean jamo to braille maps (simplified, common standard)
// Initial (L/Choseong) using U+1100 block
private let koreanInitialDots: [Character: Set<Int>] = [
    "\u{1100}": [1,4],      // ㄱ
    "\u{1101}": [1,2,4],   // ㄲ
    "\u{1102}": [1,2,5],   // ㄴ
    "\u{1103}": [1,4,5],   // ㄷ
    "\u{1104}": [1,2,4,5], // ㄸ
    "\u{1105}": [1,5],     // ㄹ
    "\u{1106}": [1,2,3,5], // ㅁ
    "\u{1107}": [1,2,4,5], // ㅂ
    "\u{1108}": [1,2,3,4,5], // ㅃ
    "\u{1109}": [2,3,4],   // ㅅ
    "\u{110A}": [2,3,4,6], // ㅆ
    "\u{110B}": [2,5,6],   // ㅇ
    "\u{110C}": [2,4,5],   // ㅈ
    "\u{110D}": [2,4,5,6], // ㅉ
    "\u{110E}": [1,2,5,6], // ㅊ
    "\u{110F}": [1,4,6],   // ㅋ
    "\u{1110}": [2,4,5,6], // ㅌ (approx)
    "\u{1111}": [1,2,3,4,6], // ㅍ
    "\u{1112}": [2,3,5,6]  // ㅎ
]

// Medial (V/Jungseong) using U+1161 block
private let koreanMedialDots: [Character: Set<Int>] = [
    "\u{1161}": [2,5],      // ㅏ
    "\u{1162}": [2,3,5],   // ㅐ
    "\u{1163}": [2,5,6],   // ㅑ
    "\u{1164}": [2,3,5,6], // ㅒ
    "\u{1165}": [2,4],     // ㅓ
    "\u{1166}": [2,3,4],   // ㅔ
    "\u{1167}": [2,4,6],   // ㅕ
    "\u{1168}": [2,3,4,6], // ㅖ
    "\u{1169}": [2,6],     // ㅗ
    "\u{116A}": [2,5,6],   // ㅘ (single-cell approximation)
    "\u{116B}": [2,3,5,6], // ㅙ
    "\u{116C}": [2,6,5],   // ㅚ (approx as 2,5,6)
    "\u{116D}": [2,3,6],   // ㅛ
    "\u{116E}": [1,6],     // ㅜ
    "\u{116F}": [1,6,4],   // ㅝ
    "\u{1170}": [1,6,3,4], // ㅞ
    "\u{1171}": [1,6,3],   // ㅟ
    "\u{1172}": [1,3,6],   // ㅠ
    "\u{1173}": [2],       // ㅡ
    "\u{1174}": [2,3],     // ㅢ
    "\u{1175}": [3]        // ㅣ
]

// Final (T/Jongseong) using U+11A8 block (reuse consonant-like dots; simplified)
private let koreanFinalDots: [Character: Set<Int>] = [
    "\u{11A8}": [1,4],      // ㄱ
    "\u{11A9}": [1,2,4],   // ㄲ
    "\u{11AA}": [1,4,2,5], // ㄱㅅ (approx)
    "\u{11AB}": [1,2,5],   // ㄴ
    "\u{11AC}": [1,2,5,4], // ㄴㅈ (approx)
    "\u{11AD}": [1,2,5,6], // ㄴㅎ (approx)
    "\u{11AE}": [1,4,5],   // ㄷ
    "\u{11AF}": [1,5],     // ㄹ
    "\u{11B0}": [1,5,4],   // ㄹㄱ (approx)
    "\u{11B1}": [1,5,1,2,3,5], // ㄹㅁ (approx)
    "\u{11B2}": [1,5,1,2,4,5], // ㄹㅂ (approx)
    "\u{11B3}": [1,5,2,3,4],   // ㄹㅅ (approx)
    "\u{11B4}": [1,5,2,4,5],   // ㄹㅌ (approx)
    "\u{11B5}": [1,5,1,2,3,4,6], // ㄹㅍ (approx)
    "\u{11B6}": [1,5,2,3,5,6], // ㄹㅎ (approx)
    "\u{11B7}": [1,2,3,5], // ㅁ
    "\u{11B8}": [1,2,4,5], // ㅂ
    "\u{11B9}": [1,2,4,5,2,3,4], // ㅂㅅ (approx)
    "\u{11BA}": [2,3,4],   // ㅅ
    "\u{11BB}": [2,3,4,6], // ㅆ
    "\u{11BC}": [2,5,6],   // ㅇ
    "\u{11BD}": [2,4,5],   // ㅈ
    "\u{11BE}": [1,2,5,6], // ㅊ
    "\u{11BF}": [1,4,6],   // ㅋ
    "\u{11C0}": [2,4,5,6], // ㅌ (approx)
    "\u{11C1}": [1,2,3,4,6], // ㅍ
    "\u{11C2}": [2,3,5,6]  // ㅎ
]

private func brailleCellsForKorean(_ text: String) -> [BrailleCell] {
    var cells: [BrailleCell] = []
    for scalar in text.unicodeScalars {
        if let triplet = decomposeHangul(scalar) {
            if let cho = triplet.cho, let dots = koreanInitialDots[cho] { cells.append(BrailleCell(dots: dots)) }
            if let jung = triplet.jung, let dots = koreanMedialDots[jung] { cells.append(BrailleCell(dots: dots)) }
            if let jong = triplet.jong, let dots = koreanFinalDots[jong] { cells.append(BrailleCell(dots: dots)) }
        } else {
            // Non-Hangul: pass through space and basic ASCII letters to English mapping
            let ch = Character(scalar)
            if ch == " " { cells.append(BrailleCell(dots: [])) }
            else if let dots = englishMapping[Character(ch.lowercased())] { cells.append(BrailleCell(dots: dots)) }
        }
    }
    return cells
}

private func brailleCellsForEnglish(_ text: String) -> [BrailleCell] {
    return text.lowercased().map { ch in BrailleCell(dots: englishMapping[ch] ?? []) }
}

private func brailleMap(for text: String, language: BrailleLanguage) -> BrailleMap {
    switch language {
    case .english:
        return BrailleMap(cells: brailleCellsForEnglish(text))
    case .korean:
        return BrailleMap(cells: brailleCellsForKorean(text))
    }
}

struct BrailleRendererView: UIViewRepresentable {
    fileprivate var cells: [BrailleCell]
    var size: CGSize

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isAccessibilityElement = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        uiView.layer.sublayers?.forEach { $0.removeFromSuperlayer() }

        let mapCells = cells
        let layer = CALayer()
        layer.frame = CGRect(origin: .zero, size: size)

        // Layout constants
        let cellCount = max(1, mapCells.count)
        let cellWidth = size.width / CGFloat(cellCount)
        let cols = 2
        let rows = 3
        let dotRadius = min(cellWidth / 8, size.height / 12)
        let xPadding = (cellWidth - (CGFloat(cols) * dotRadius * 2) - dotRadius) / 2
        let yPadding = (size.height - (CGFloat(rows) * dotRadius * 2) - dotRadius) / 2

        for (index, cell) in mapCells.enumerated() {
            let cellX = CGFloat(index) * cellWidth
            for col in 0..<cols { // 0 or 1
                for row in 0..<rows { // 0..2
                    let dotIndex = row + 1 + (col * 3) // 1..6
                    let cx = cellX + xPadding + dotRadius + CGFloat(col) * (dotRadius * 2 + dotRadius)
                    let cy = yPadding + dotRadius + CGFloat(row) * (dotRadius * 2 + dotRadius)

                    let circle = CAShapeLayer()
                    let path = UIBezierPath(ovalIn: CGRect(x: cx - dotRadius,
                                                           y: cy - dotRadius,
                                                           width: dotRadius * 2,
                                                           height: dotRadius * 2))
                    circle.path = path.cgPath
                    circle.fillColor = cell.dots.contains(dotIndex) ? UIColor.label.cgColor : UIColor.systemGray4.cgColor
                    layer.addSublayer(circle)
                }
            }
        }

        uiView.layer.addSublayer(layer)
    }
}

struct ContentView: View {
    @State private var inputText: String = "HELLO"
    @State private var lastHapticDot: Int? = nil
    @State private var activeDots: Set<Int> = []
    @State private var language: BrailleLanguage = .korean

    private var currentBrailleMap: BrailleMap {
        brailleMap(for: inputText, language: language)
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("Braille Translator")
                .font(.largeTitle).bold()

            TextField("Enter text", text: $inputText)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
                .font(.title2)
                .autocapitalization(.allCharacters)

            Picker("Language", selection: $language) {
                ForEach(BrailleLanguage.allCases) { lang in
                    Text(lang.rawValue).tag(lang)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 24)

            ZStack {
                BrailleRendererView(cells: currentBrailleMap.cells, size: CGSize(width: 300, height: 120))
                    .frame(width: 300, height: 120)
                    .accessibilityHidden(true)

                GeometryReader { proxy in
                    let cols = 2
                    let rows = 3
                    let cellW = proxy.size.width / CGFloat(max(1, currentBrailleMap.cells.count)) / CGFloat(cols)
                    let cellH = proxy.size.height / CGFloat(rows)

                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    let x = max(0, min(proxy.size.width, value.location.x))
                                    let y = max(0, min(proxy.size.height, value.location.y))

                                    // Determine which cell and dot are being touched
                                    let totalCells = currentBrailleMap.cells.count
                                    guard totalCells > 0 else { return }

                                    let cellWidth = proxy.size.width / CGFloat(totalCells)
                                    let cellIndex = Int(x / cellWidth)
                                    guard cellIndex < totalCells else { return }

                                    let cellX = x - CGFloat(cellIndex) * cellWidth
                                    let col = Int(cellX / (cellWidth / 2))
                                    let row = Int(y / (proxy.size.height / 3))
                                    guard col >= 0, col < 2, row >= 0, row < 3 else { return }

                                    let dotIndex = row + 1 + (col * 3)

                                    let currentCell = currentBrailleMap.cells[cellIndex]
                                    if currentCell.dots.contains(dotIndex) {
                                        if lastHapticDot != dotIndex {
#if targetEnvironment(simulator)
                                            print("Simulated haptic for dot \(dotIndex) in cell \(cellIndex)")
#else
                                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
#endif
                                            lastHapticDot = dotIndex
                                            activeDots.insert(dotIndex)
                                        }
                                    } else {
                                        lastHapticDot = nil
                                    }
                                }
                                .onEnded { _ in
                                    lastHapticDot = nil
                                    activeDots.removeAll()
                                }
                        )
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 300, height: 120)

            Text("Try dragging your finger over the Braille dots.")
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
