//
//  CalculatorView.swift
//  Claude
//
//  Created by 井本　智博 on 2025/11/30.
//

import SwiftUI

struct CalculatorView: View {
    @State private var calculator = CalculatorModel()

    private let buttons: [[CalculatorButton]] = [
        [.clear, .plusMinus, .percent, .divide],
        [.seven, .eight, .nine, .multiply],
        [.four, .five, .six, .subtract],
        [.one, .two, .three, .add],
        [.zero, .decimal, .equal]
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 12) {
                Spacer()

                // Display
                HStack {
                    Spacer()
                    Text(calculator.display)
                        .font(.system(size: 64, weight: .light))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .padding(.horizontal)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.bottom, 20)

                // Buttons
                ForEach(buttons, id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(row, id: \.self) { button in
                            CalculatorButtonView(
                                button: button,
                                action: { handleButtonTap(button) }
                            )
                        }
                    }
                }
            }
            .padding()
        }
    }

    private func handleButtonTap(_ button: CalculatorButton) {
        switch button {
        case .zero, .one, .two, .three, .four, .five, .six, .seven, .eight, .nine:
            calculator.inputNumber(button.value)
        case .add:
            calculator.setOperation(.add)
        case .subtract:
            calculator.setOperation(.subtract)
        case .multiply:
            calculator.setOperation(.multiply)
        case .divide:
            calculator.setOperation(.divide)
        case .equal:
            calculator.calculate()
        case .clear:
            calculator.clear()
        case .decimal:
            calculator.inputDecimal()
        case .plusMinus:
            calculator.toggleSign()
        case .percent:
            calculator.percentage()
        }
    }
}

struct CalculatorButtonView: View {
    let button: CalculatorButton
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(button.title)
                .font(.system(size: 32, weight: .medium))
                .frame(
                    width: buttonWidth,
                    height: buttonHeight
                )
                .foregroundStyle(button.foregroundColor)
                .background(button.backgroundColor)
                .clipShape(Capsule())
        }
    }

    private var buttonWidth: CGFloat {
        let screenWidth = UIScreen.main.bounds.width
        let spacing: CGFloat = 12
        let totalSpacing = spacing * 5
        let buttonSize = (screenWidth - totalSpacing - 32) / 4

        return button == .zero ? buttonSize * 2 + spacing : buttonSize
    }

    private var buttonHeight: CGFloat {
        let screenWidth = UIScreen.main.bounds.width
        let spacing: CGFloat = 12
        let totalSpacing = spacing * 5
        return (screenWidth - totalSpacing - 32) / 4
    }
}

enum CalculatorButton: Hashable {
    case zero, one, two, three, four, five, six, seven, eight, nine
    case add, subtract, multiply, divide
    case equal
    case clear
    case decimal
    case plusMinus, percent

    var title: String {
        switch self {
        case .zero: return "0"
        case .one: return "1"
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .add: return "+"
        case .subtract: return "−"
        case .multiply: return "×"
        case .divide: return "÷"
        case .equal: return "="
        case .clear: return "AC"
        case .decimal: return "."
        case .plusMinus: return "±"
        case .percent: return "%"
        }
    }

    var backgroundColor: Color {
        switch self {
        case .add, .subtract, .multiply, .divide, .equal:
            return Color.orange
        case .clear, .plusMinus, .percent:
            return Color(white: 0.8)
        default:
            return Color(white: 0.2)
        }
    }

    var foregroundColor: Color {
        switch self {
        case .clear, .plusMinus, .percent:
            return .black
        default:
            return .white
        }
    }

    var value: Int {
        switch self {
        case .zero: return 0
        case .one: return 1
        case .two: return 2
        case .three: return 3
        case .four: return 4
        case .five: return 5
        case .six: return 6
        case .seven: return 7
        case .eight: return 8
        case .nine: return 9
        default: return 0
        }
    }
}

#Preview {
    CalculatorView()
}
