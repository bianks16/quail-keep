//
//  QKArt.swift
//  QuailKeep
//
//  Custom-drawn thematic art: a speckled quail egg and a little quail.
//  Built from Shapes so it renders identically on iOS 14 (no SF Symbol gaps).
//

import SwiftUI

// MARK: - Egg shape

struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        // A classic egg: wider/rounder at the bottom, narrower at top.
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.minX - w * 0.05, y: h * 0.34),
                   control2: CGPoint(x: rect.minX + w * 0.04, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.maxX - w * 0.04, y: rect.maxY),
                   control2: CGPoint(x: rect.maxX + w * 0.05, y: h * 0.34))
        return p
    }
}

/// A speckled quail egg with a soft shell gradient and brown spots.
struct SpeckledEgg: View {
    var size: CGFloat = 120
    var speckles: Int = 26
    var body: some View {
        ZStack {
            EggShape()
                .fill(
                    LinearGradient(gradient: Gradient(colors: [Color(hex: "#FFFDF6"), Color(hex: "#EAD9B4")]),
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
            EggShape()
                .stroke(QK.border, lineWidth: 1)
            // brown speckles clipped to the egg
            ZStack {
                ForEach(0..<speckles, id: \.self) { i in
                    let pt = QKSpeckle.point(i, in: CGSize(width: size * 0.78, height: size))
                    Circle()
                        .fill(Color(hex: "#8C6239").opacity(0.55))
                        .frame(width: CGFloat(2 + i % 4), height: CGFloat(2 + i % 4))
                        .position(x: pt.x + size * 0.11, y: pt.y)
                }
            }
            .frame(width: size * 0.78, height: size)
            .clipShape(EggShape())
            // highlight
            Ellipse()
                .fill(Color.white.opacity(0.5))
                .frame(width: size * 0.18, height: size * 0.28)
                .offset(x: -size * 0.14, y: -size * 0.18)
                .blur(radius: 3)
                .clipShape(EggShape())
        }
        .frame(width: size * 0.78, height: size)
    }
}

// MARK: - Little quail

struct QuailMark: View {
    var size: CGFloat = 90
    var body: some View {
        ZStack {
            // body
            Ellipse()
                .fill(LinearGradient(gradient: Gradient(colors: [Color(hex: "#C79A5E"), Color(hex: "#8C6239")]),
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size * 0.72)
                .rotationEffect(.degrees(-8))
            // speckles on body
            ForEach(0..<14, id: \.self) { i in
                let pt = QKSpeckle.point(i + 3, in: CGSize(width: size * 0.8, height: size * 0.6))
                Circle().fill(Color(hex: "#5A3B1E").opacity(0.5))
                    .frame(width: CGFloat(2 + i % 3), height: CGFloat(2 + i % 3))
                    .position(x: pt.x + size * 0.12, y: pt.y + size * 0.08)
            }
            // head
            Circle()
                .fill(Color(hex: "#A87B45"))
                .frame(width: size * 0.36, height: size * 0.36)
                .offset(x: size * 0.34, y: -size * 0.16)
            // eye
            Circle().fill(Color(hex: "#2A1B0C"))
                .frame(width: size * 0.07, height: size * 0.07)
                .offset(x: size * 0.42, y: -size * 0.2)
            // beak
            Triangle()
                .fill(QK.primaryActive)
                .frame(width: size * 0.14, height: size * 0.1)
                .rotationEffect(.degrees(12))
                .offset(x: size * 0.55, y: -size * 0.14)
            // little tail
            Triangle()
                .fill(Color(hex: "#7A5430"))
                .frame(width: size * 0.22, height: size * 0.2)
                .rotationEffect(.degrees(-120))
                .offset(x: -size * 0.42, y: -size * 0.06)
        }
        .frame(width: size * 1.3, height: size)
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
