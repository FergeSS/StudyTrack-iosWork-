import SwiftUI

struct CalculatorView: View {
    @EnvironmentObject private var store: AppStore
    @State private var input = ""
    @State private var history = ""
    @State private var result = ""
    @State private var lastResult = ""
    @State private var memory = 0.0
    @State private var recalled = false
    @State private var showingResult = false
    private let rows = [["CE", "M-", "sqrt", "backspace"], ["MRC", "M+", "div", "*"], ["7", "8", "9", "-"], ["4", "5", "6", "+"], ["1", "2", "3"], ["0", "dot", "="]]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: [Palette.top, Palette.bottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                HStack { Text(store.text("Caluclator")).font(.slab(20)).foregroundStyle(.white); Spacer(); Image("icon notifications").resizable().frame(width: 28, height: 28) }
                    .padding(.horizontal, 16).frame(height: max(80, geo.size.height * 0.16))
                ZStack(alignment: .top) {
                    Image("calculator frame").resizable(resizingMode: .stretch).frame(width: 375, height: max(500, geo.size.height - 90))
                    VStack(spacing: 8) {
                        ZStack(alignment: .topLeading) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(history).font(.poppins(24)).foregroundStyle(Color.gray).lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: .infinity, alignment: .trailing)
                                Text(result).font(.poppins(48, medium: true)).foregroundStyle(Color(red: 66/255, green: 66/255, blue: 66/255)).lineLimit(1).minimumScaleFactor(0.4).frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            if memory != 0 { Text("М").font(.poppins(18)).foregroundStyle(.gray) }
                        }.padding(.horizontal, 16).padding(.top, 12).frame(height: 112)
                        keypad
                    }
                }.padding(.top, max(75, geo.size.height * 0.13))
            }
        }
    }

    private var keypad: some View {
        GeometryReader { geo in
            VStack(spacing: max(5, (geo.size.height - 398) / 5)) {
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                    HStack(spacing: rowIndex == 5 ? 16 : 20) {
                        ForEach(row, id: \.self) { key in
                            Button { tap(key) } label: { Image(key).resizable().scaledToFill().frame(width: key == "0" ? 144 : 62, height: key == "+" || key == "=" ? 96 : (rowIndex == 0 ? 40 : 62)).clipped() }
                                .accessibilityLabel(key)
                        }
                    }.frame(height: rowIndex == 0 ? 40 : (rowIndex == 4 ? 62 : 62), alignment: rowIndex == 5 ? .bottom : .center)
                }
            }.frame(maxWidth: .infinity)
        }
    }

    private func tap(_ key: String) {
        if showingResult, key.first?.isNumber == true || ["+", "-", "*", "div"].contains(key) {
            input = lastResult; history = ""; result = lastResult; showingResult = false
        }
        switch key {
        case "CE": input = ""; history = ""; result = ""; showingResult = false; recalled = false
        case "backspace": if !input.isEmpty { input.removeLast(); result = input }; recalled = false
        case "=": evaluate(); recalled = false
        case "sqrt":
            let source = showingResult ? lastResult : input
            guard let value = Double(source), value >= 0 else { result = "Error"; return }
            let answer = format(sqrt(value)); history = "√\(source)"; result = "= \(answer)"; lastResult = answer; showingResult = true; input = ""; recalled = false
        case "MRC":
            if recalled { memory = 0; recalled = false }
            else { let value = format(memory); result = value; lastResult = value; input = value; showingResult = true; recalled = true }
        case "M+", "M-":
            if let value = Double(showingResult ? lastResult : input) { memory += key == "M+" ? value : -value }; recalled = false
        case "dot":
            let part = input.split(whereSeparator: { "+-*/".contains($0) }).last.map(String.init) ?? ""
            guard !part.contains(".") else { return }
            input += part.isEmpty ? "0." : "."; result = input; recalled = false
        default:
            let mapped = key == "div" ? "/" : key
            if "+-*/".contains(mapped), input.isEmpty { return }
            if "+-*/".contains(mapped), let last = input.last, "+-*/".contains(last) { input.removeLast() }
            input += mapped; result = input; recalled = false
        }
    }

    private func evaluate() {
        var expression = input
        while let last = expression.last, "+-*/".contains(last) { expression.removeLast() }
        guard !expression.isEmpty, let value = ExpressionParser(expression: expression).evaluate() else { return }
        let answer = format(value); history = expression; result = "= \(answer)"; lastResult = answer; showingResult = true; input = ""
    }
    private func format(_ value: Double) -> String { value.rounded() == value ? String(format: "%.0f", value) : String(format: "%.4f", value) }
}

private struct ExpressionParser {
    let expression: String
    func evaluate() -> Double? {
        var values: [Double] = []; var ops: [Character] = []; var number = ""
        func precedence(_ op: Character) -> Int { op == "+" || op == "-" ? 1 : 2 }
        func apply(_ op: Character, _ a: Double, _ b: Double) -> Double? {
            switch op { case "+": return a+b; case "-": return a-b; case "*": return a*b; case "/": return b == 0 ? nil : a/b; default: return nil }
        }
        func flush() -> Bool { guard !number.isEmpty, let v = Double(number) else { return false }; values.append(v); number = ""; return true }
        for ch in expression {
            if ch.isNumber || ch == "." { number.append(ch) }
            else if "+-*/".contains(ch) {
                guard flush() else { return nil }
                while let op = ops.last, precedence(op) >= precedence(ch) {
                    ops.removeLast(); guard values.count >= 2 else { return nil }; let b=values.removeLast(), a=values.removeLast(); guard let v=apply(op,a,b) else { return nil }; values.append(v)
                }
                ops.append(ch)
            }
        }
        guard flush() else { return nil }
        while let op = ops.popLast() { guard values.count >= 2 else { return nil }; let b=values.removeLast(), a=values.removeLast(); guard let v=apply(op,a,b) else { return nil }; values.append(v) }
        return values.count == 1 ? values[0] : nil
    }
}
