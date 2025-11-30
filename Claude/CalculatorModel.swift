//
//  CalculatorModel.swift
//  Claude
//
//  Created by 井本　智博 on 2025/11/30.
//

import Foundation

@Observable
final class CalculatorModel {
    var display: String = "0"

    private var currentNumber: Double = 0
    private var previousNumber: Double = 0
    private var operation: Operation?
    private var isTypingNumber = false

    enum Operation {
        case add, subtract, multiply, divide

        func calculate(_ lhs: Double, _ rhs: Double) -> Double {
            switch self {
            case .add: return lhs + rhs
            case .subtract: return lhs - rhs
            case .multiply: return lhs * rhs
            case .divide: return rhs != 0 ? lhs / rhs : 0
            }
        }
    }

    func inputNumber(_ number: Int) {
        if isTypingNumber {
            if display.count < 9 {
                display = display == "0" ? "\(number)" : display + "\(number)"
            }
        } else {
            display = "\(number)"
            isTypingNumber = true
        }
        currentNumber = Double(display) ?? 0
    }

    func inputDecimal() {
        if !isTypingNumber {
            display = "0."
            isTypingNumber = true
        } else if !display.contains(".") {
            display += "."
        }
    }

    func setOperation(_ op: Operation) {
        if isTypingNumber {
            if let existingOperation = operation {
                previousNumber = existingOperation.calculate(previousNumber, currentNumber)
                display = formatNumber(previousNumber)
            } else {
                previousNumber = currentNumber
            }
            isTypingNumber = false
        }
        operation = op
    }

    func calculate() {
        guard let operation = operation else { return }

        let result = operation.calculate(previousNumber, currentNumber)
        display = formatNumber(result)
        currentNumber = result
        previousNumber = 0
        self.operation = nil
        isTypingNumber = false
    }

    func clear() {
        display = "0"
        currentNumber = 0
        previousNumber = 0
        operation = nil
        isTypingNumber = false
    }

    func toggleSign() {
        currentNumber = -currentNumber
        display = formatNumber(currentNumber)
    }

    func percentage() {
        currentNumber /= 100
        display = formatNumber(currentNumber)
    }

    private func formatNumber(_ number: Double) -> String {
        if number.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", number)
        } else {
            return String(number)
        }
    }
}
