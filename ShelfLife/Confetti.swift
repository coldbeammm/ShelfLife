//
//  Confetti.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 12.12.2026.
//

import UIKit

extension UIViewController {

    func showConfetti() {
        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: view.bounds.midX, y: -10)
        emitter.emitterShape = .line
        emitter.emitterSize = CGSize(width: view.bounds.width, height: 1)

        let colors: [UIColor] = [.systemRed, .systemOrange, .systemYellow,
                                 .systemGreen, .systemBlue, .systemPurple]
        let piece = Self.confettiPiece()

        emitter.emitterCells = colors.map { color in
            let cell = CAEmitterCell()
            cell.contents = piece.cgImage
            cell.color = color.cgColor
            cell.birthRate = 6
            cell.lifetime = 6
            cell.velocity = 120
            cell.velocityRange = 60
            cell.yAcceleration = 220
            cell.emissionRange = .pi
            cell.spin = 3
            cell.spinRange = 5
            cell.scale = 0.8
            cell.scaleRange = 0.4
            return cell
        }
        view.layer.addSublayer(emitter)
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        Task {
            try? await Task.sleep(for: .seconds(1.5))
            emitter.birthRate = 0
            try? await Task.sleep(for: .seconds(5))
            emitter.removeFromSuperlayer()
        }
    }

    private static func confettiPiece() -> UIImage {
        let size = CGSize(width: 10, height: 6)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }
}
