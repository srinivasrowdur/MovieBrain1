import SwiftUI

struct SplashView: View {
    var onFinished: () -> Void

    @State private var showFilm = false
    @State private var showBrain = false
    @State private var showScreen = false
    @State private var fadeOut = false

    var body: some View {
        ZStack {
            // Background that will become the "screen" glow
            LinearGradient(colors: [Color.black, Color(.sRGB, red: 0.05, green: 0.07, blue: 0.12, opacity: 1)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .overlay(
                    RadialGradient(colors: [Color.blue.opacity(showScreen ? 0.35 : 0.0), .clear], center: .center, startRadius: 10, endRadius: 400)
                        .blur(radius: 40)
                        .animation(.easeInOut(duration: 0.8), value: showScreen)
                )
                .opacity(fadeOut ? 0 : 1)

            VStack(spacing: 28) {
                ZStack {
                    // Film reel (movies)
                    FilmReel()
                        .stroke(style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round, dash: showFilm ? [] : [2, 10]))
                        .foregroundStyle(LinearGradient(colors: [Color.white.opacity(0.95), Color.gray.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 130, height: 130)
                        .scaleEffect(showFilm ? 1.0 : 0.7)
                        .rotationEffect(.degrees(showFilm ? 360 : 0))
                        .opacity(showFilm ? 1 : 0)
                        .shadow(color: .white.opacity(0.25), radius: 12, x: 0, y: 6)
                        .animation(.easeOut(duration: 0.9), value: showFilm)
                        .animation(.linear(duration: 1.2), value: showFilm)

                    // Brain (brain)
                    BrainGlyph()
                        .trim(from: 0, to: showBrain ? 1 : 0)
                        .stroke(LinearGradient(colors: [Color.purple, Color.pink, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing), style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
                        .frame(width: 120, height: 120)
                        .scaleEffect(showBrain ? 1.0 : 0.8)
                        .opacity(showBrain ? 1 : 0)
                        .shadow(color: .pink.opacity(0.35), radius: 14, x: 0, y: 8)
                        .animation(.easeInOut(duration: 0.8).delay(0.5), value: showBrain)
                }

                // Screen (device/display)
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                        )
                        .frame(width: 220, height: 140)
                        .scaleEffect(showScreen ? 1.0 : 0.85)
                        .opacity(showScreen ? 1 : 0)
                        .shadow(color: .blue.opacity(0.25), radius: 20, x: 0, y: 10)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.9), value: showScreen)

                    // Scan line
                    Rectangle()
                        .fill(LinearGradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.35), Color.white.opacity(0.0)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 180, height: 3)
                        .offset(y: showScreen ? 0 : -60)
                        .opacity(showScreen ? 1 : 0)
                        .blur(radius: 0.5)
                        .animation(.easeInOut(duration: 0.9).repeatCount(2, autoreverses: false).delay(1.0), value: showScreen)
                }

                Text("MovieBrain")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(LinearGradient(colors: [Color.white, Color.gray.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .opacity(fadeOut ? 0 : 1)
                    .shadow(color: .black.opacity(0.6), radius: 8, x: 0, y: 4)
            }
            .padding(40)
            .opacity(fadeOut ? 0 : 1)
        }
        .onAppear {
            runSequence()
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("MovieBrain is starting")
    }

    private func runSequence() {
        // Sequence: film appears -> brain draws -> screen reveals -> pause -> fade -> finish
        withAnimation { showFilm = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation { showBrain = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation { showScreen = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) {
            withAnimation(.easeInOut(duration: 0.5)) { fadeOut = true }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.9) {
            onFinished()
        }
    }
}

// MARK: - Shapes

private struct FilmReel: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        p.addEllipse(in: CGRect(x: center.x - r, y: center.y - r, width: 2*r, height: 2*r))
        // inner ring
        p.addEllipse(in: CGRect(x: center.x - r*0.55, y: center.y - r*0.55, width: 1.1*r, height: 1.1*r))
        // sprocket holes
        for i in 0..<8 {
            let angle = CGFloat(i) * (.pi / 4)
            let holeCenter = CGPoint(x: center.x + cos(angle) * r*0.78, y: center.y + sin(angle) * r*0.78)
            p.addEllipse(in: CGRect(x: holeCenter.x - r*0.08, y: holeCenter.y - r*0.08, width: r*0.16, height: r*0.16))
        }
        return p
    }
}

private struct BrainGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let r = min(w, h)
        let inset: CGFloat = r * 0.1
        let frame = rect.insetBy(dx: inset, dy: inset)

        // A simple stylized brain-like squiggle
        p.move(to: CGPoint(x: frame.minX, y: frame.midY))
        p.addCurve(to: CGPoint(x: frame.midX, y: frame.minY), control1: CGPoint(x: frame.minX, y: frame.minY), control2: CGPoint(x: frame.midX - r*0.25, y: frame.minY))
        p.addCurve(to: CGPoint(x: frame.maxX, y: frame.midY), control1: CGPoint(x: frame.midX + r*0.25, y: frame.minY + r*0.15), control2: CGPoint(x: frame.maxX, y: frame.minY))
        p.addCurve(to: CGPoint(x: frame.midX, y: frame.maxY), control1: CGPoint(x: frame.maxX, y: frame.maxY), control2: CGPoint(x: frame.midX + r*0.25, y: frame.maxY))
        p.addCurve(to: CGPoint(x: frame.minX, y: frame.midY), control1: CGPoint(x: frame.midX - r*0.25, y: frame.maxY - r*0.15), control2: CGPoint(x: frame.minX, y: frame.maxY))
        return p
    }
}

#Preview {
    SplashView(onFinished: {})
}
