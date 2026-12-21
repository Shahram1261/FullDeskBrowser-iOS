import SwiftUI

struct CursorArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 20.0
        let sy = rect.height / 26.0
        var path = Path()
        path.move(to: CGPoint(x: 1 * sx, y: 1 * sy))
        path.addLine(to: CGPoint(x: 1 * sx, y: 21 * sy))
        path.addLine(to: CGPoint(x: 6.2 * sx, y: 16 * sy))
        path.addLine(to: CGPoint(x: 10.2 * sx, y: 24.2 * sy))
        path.addLine(to: CGPoint(x: 13.0 * sx, y: 22.8 * sy))
        path.addLine(to: CGPoint(x: 9.0 * sx, y: 14.8 * sy))
        path.addLine(to: CGPoint(x: 16.5 * sx, y: 14.8 * sy))
        path.closeSubpath()
        return path
    }
}

struct VirtualMouseOverlay: View {
    @ObservedObject var store: BrowserStore

    @State private var cursorPos: CGPoint = .zero
    @State private var hasInitialized: Bool = false
    @State private var lastDragTranslation: CGSize = .zero
    @State private var isScrollMode: Bool = false
    @State private var rippleVisible: Bool = false
    @State private var rippleColor: Color = AppTheme.accentCyan
    @State private var lastMoveSent: Date = .distantPast

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Transparent trackpad gesture surface
                Color.white.opacity(0.001)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                let dx = value.translation.width - lastDragTranslation.width
                                let dy = value.translation.height - lastDragTranslation.height
                                lastDragTranslation = value.translation

                                if isScrollMode {
                                    store.scrollActivePage(dx: -dx * 2.4, dy: -dy * 2.4)
                                } else {
                                    let sens = CGFloat(store.trackpadSensitivity)
                                    let nextX = min(max(cursorPos.x + dx * sens, 4), geo.size.width - 4)
                                    let nextY = min(max(cursorPos.y + dy * sens, 4), geo.size.height - 4)
                                    cursorPos = CGPoint(x: nextX, y: nextY)
                                    sendThrottledHover(in: geo.size)
                                }
                            }
                            .onEnded { _ in
                                lastDragTranslation = .zero
                            }
                    )
                    .simultaneousGesture(
                        TapGesture()
                            .onEnded {
                                if !isScrollMode {
                                    performLeftClick(in: geo.size)
                                }
                            }
                    )
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.45)
                            .onEnded { _ in
                                performRightClick(in: geo.size)
                            }
                    )

                // Click ripple feedback
                if rippleVisible {
                    Circle()
                        .stroke(rippleColor, lineWidth: 2.5)
                        .frame(width: 40, height: 40)
                        .scaleEffect(rippleVisible ? 1.15 : 0.4)
                        .opacity(rippleVisible ? 0.85 : 0)
                        .position(cursorPos)
                        .allowsHitTesting(false)
                        .animation(.easeOut(duration: 0.25), value: rippleVisible)
                }

                // Crisp desktop mouse cursor arrow positioned with tip at cursorPos
                CursorArrowShape()
                    .fill(Color.white)
                    .overlay(CursorArrowShape().stroke(Color.black.opacity(0.9), lineWidth: 1.4))
                    .frame(width: 22, height: 28)
                    .shadow(color: .black.opacity(0.55), radius: 3, x: 1, y: 2)
                    .position(x: cursorPos.x + 10, y: cursorPos.y + 13)
                    .allowsHitTesting(false)

                // Floating control bar
                HStack(spacing: 8) {
                    controlButton(title: "Links", icon: "hand.tap") {
                        performLeftClick(in: geo.size)
                    }
                    controlButton(title: "Rechts", icon: "menubar.rectangle") {
                        performRightClick(in: geo.size)
                    }
                    controlButton(
                        title: isScrollMode ? "Bewegen" : "Scrollen",
                        icon: isScrollMode ? "cursorarrow" : "arrow.up.and.down",
                        isHighlighted: isScrollMode
                    ) {
                        isScrollMode.toggle()
                    }
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            store.isMouseModeActive = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 32, height: 32)
                            .background(Color.red.opacity(0.85))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(AppTheme.bgSurface.opacity(0.94))
                        .overlay(Capsule().stroke(AppTheme.accentCyan.opacity(0.8), lineWidth: 1))
                        .shadow(color: .black.opacity(0.45), radius: 12, y: 4)
                )
                .padding(.bottom, 16)
            }
            .onAppear {
                if !hasInitialized {
                    cursorPos = CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.4)
                    hasInitialized = true
                }
            }
        }
    }

    private func controlButton(
        title: String,
        icon: String,
        isHighlighted: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundColor(isHighlighted ? AppTheme.bgRoot : AppTheme.textPrimary)
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(isHighlighted ? AppTheme.accentCyan : AppTheme.bgElevated)
            )
        }
    }

    private func sendThrottledHover(in size: CGSize) {
        let now = Date()
        guard now.timeIntervalSince(lastMoveSent) >= 0.04, size.width > 0, size.height > 0 else { return }
        lastMoveSent = now
        let nx = cursorPos.x / size.width
        let ny = cursorPos.y / size.height
        store.dispatchMouseMove(nx: nx, ny: ny)
    }

    private func performLeftClick(in size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        triggerRipple(color: AppTheme.accentCyan)
        store.dispatchMouseClick(nx: cursorPos.x / size.width, ny: cursorPos.y / size.height)
    }

    private func performRightClick(in size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        triggerRipple(color: AppTheme.mobileAmber)
        store.dispatchRightClick(nx: cursorPos.x / size.width, ny: cursorPos.y / size.height)
    }

    private func triggerRipple(color: Color) {
        rippleColor = color
        rippleVisible = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            rippleVisible = false
        }
    }
}
