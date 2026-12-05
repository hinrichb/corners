//
//  ContentView.swift
//  Corners
//
//  One sheet of paper: a preview at real size, the number, a dial to set it,
//  and one button. White is the only colour; everything else is the same
//  near-black at different strengths.
//

import SwiftUI

private enum Ink {
    static let primary = Color(white: 0.11)
    static let secondary = Color(white: 0.52)
    static let faint = Color(white: 0.74)
    static let well = Color.black.opacity(0.04)
    static let spring = Animation.spring(response: 0.36, dampingFraction: 0.84)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 0) {
            Stage()
            Readout().padding(.top, 26)
            Dial().padding(.top, 18)
            StaleApps().padding(.top, 26)
            ApplyButton().padding(.top, 14)
        }
        // The hidden title bar keeps 32 pt of safe area above this.
        .padding(.horizontal, 28)
        .padding(.top, 8)
        .padding(.bottom, 28)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.white.ignoresSafeArea())
    }
}

// MARK: Preview

/// A small window drawn at real size. Its sidebar floats inside it like a
/// Liquid Glass sidebar, rounded concentrically: the outer radius less the gap.
private struct Stage: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let radius = store.shownRadius
        let outer = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = RoundedRectangle(cornerRadius: max(radius - 7, 2), style: .continuous)
        let line = { (width: CGFloat, opacity: Double) in
            Capsule().fill(.black.opacity(opacity)).frame(width: width, height: 6)
        }

        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(Ink.well)
            .frame(height: 232)
            .overlay {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            ForEach(0..<3, id: \.self) { _ in Circle().fill(Ink.faint).frame(width: 9, height: 9) }
                        }
                        .padding(.bottom, 8)
                        ForEach([50, 36, 56, 30], id: \.self) { line(CGFloat($0), 0.07) }
                    }
                    .padding([.top, .leading], 12)
                    .frame(width: 86, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(inner.fill(Color(white: 0.965)))
                    .padding(7)

                    VStack(alignment: .leading, spacing: 10) {
                        line(90, 0.10).padding(.bottom, 4)
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 7, style: .continuous).fill(.black.opacity(0.05)).frame(height: 42)
                            }
                        }
                        ForEach([140, 104, 124], id: \.self) { line(CGFloat($0), 0.06) }
                    }
                    .padding(.top, 30).padding(.leading, 6).padding(.trailing, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                .frame(width: 300, height: 176)
                .background(outer.fill(.white))
                .overlay(outer.strokeBorder(.black.opacity(0.07), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.12), radius: 22, y: 12)
                .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
                .offset(y: 4)
                .animation(Ink.spring, value: radius)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Preview of a window with \(Int(radius)) point corners")
    }
}

private struct Readout: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let radius = store.shownRadius
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(Int(radius))")
                    .font(Ink.font(52, .semibold).monospacedDigit())
                    .foregroundStyle(Ink.primary)
                    .contentTransition(.numericText(value: radius))
                Text("pt").font(Ink.font(16, .semibold)).foregroundStyle(Ink.faint)
            }
            Text(store.selectedPreset?.detail ?? "Custom radius")
                .font(Ink.font(12, .medium))
                .foregroundStyle(Ink.secondary)
                .contentTransition(.opacity)
        }
        .animation(Ink.spring, value: radius)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Dial

/// A ruler of vertical pills, one per point, sliding under a fixed centre. Drag
/// or flick it, scroll it with a trackpad or wheel, tap a preset name, or use
/// the arrow keys. It snaps to whole points, with a trackpad click on each.
private struct Dial: View {
    @Environment(CornerStore.self) private var store

    /// The value under the centre while a gesture is under way, unrounded.
    @State private var live: Double?
    @State private var dragStart: Double = 0
    @State private var width: CGFloat = 404
    @State private var frame: CGRect = .zero
    @State private var monitor: Any?
    @State private var settle: Task<Void, Never>?
    @FocusState private var focused: Bool

    private let spacing: CGFloat = 12
    private let range = CornerStore.range

    var body: some View {
        let value = live ?? store.shownRadius
        let centre = width / 2
        let x = { (point: Double) in centre + CGFloat(point - value) * spacing }

        ZStack(alignment: .topLeading) {
            ForEach(Int(range.lowerBound)...Int(range.upperBound), id: \.self) { point in
                let distance = abs(Double(point) - value)
                let selected = Double(point) == store.shownRadius
                let landmark = labels[point] != nil
                Capsule()
                    .fill(selected ? Ink.primary : .black.opacity(landmark ? 0.24 : 0.11))
                    .frame(width: selected ? 4 : 3, height: height(distance: distance, landmark: landmark, selected: selected))
                    .position(x: x(Double(point)), y: 30)
            }

            // What is applied right now: a small dot above its pill.
            Circle()
                .fill(Ink.faint)
                .frame(width: 5, height: 5)
                .position(x: x(store.active ?? CornerStore.systemRadius), y: 3)
                .help(store.activeLabel)

            ForEach(labels.sorted(by: { $0.key < $1.key }), id: \.key) { point, name in
                let selected = Double(point) == store.shownRadius
                Text(name)
                    .font(Ink.font(11, selected ? .semibold : .medium))
                    .foregroundStyle(selected ? Ink.primary : Ink.faint)
                    .fixedSize()
                    .position(x: x(Double(point)), y: 66)
            }
        }
        .frame(height: 76)
        .frame(maxWidth: .infinity)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame = $0; width = $0.width }
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.22),
                                   .init(color: .black, location: 0.78), .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
        .contentShape(Rectangle())
        .gesture(drag)
        .onAppear(perform: watchScrolling)
        .onDisappear { monitor.map(NSEvent.removeMonitor) }
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) { step(-1) }
        .onKeyPress(.rightArrow) { step(1) }
        .accessibilityElement()
        .accessibilityLabel("Corner radius")
        .accessibilityValue("\(Int(store.shownRadius)) points")
        .accessibilityAdjustableAction { _ = step($0 == .increment ? 1 : -1) }
    }

    /// Pills rise as they near the centre, so the dial reads as curved.
    private func height(distance: Double, landmark: Bool, selected: Bool) -> CGFloat {
        if selected { return 40 }
        let near = max(0, 1 - distance / 4)
        return (landmark ? 20 : 14) + CGFloat(near * near) * 14
    }

    /// The presets, by the point they sit on. On macOS 26, Default and Tahoe
    /// are the same point, and Default keeps the label.
    private var labels: [Int: String] {
        Preset.all.reversed().reduce(into: [:]) { $0[Int($1.value)] = $1.name }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { gesture in
                if live == nil { dragStart = store.shownRadius }
                move(to: dragStart - gesture.translation.width / spacing)
            }
            .onEnded { gesture in
                let moved = abs(gesture.translation.width) > 3
                // A tap lands on the pill or name under the pointer; a flick
                // carries on to where the gesture would have come to rest.
                let target = moved
                    ? dragStart - gesture.predictedEndTranslation.width / spacing
                    : store.shownRadius + (gesture.location.x - width / 2) / spacing
                snap(to: target)
            }
    }

    private func move(to point: Double) {
        let point = min(max(point, range.lowerBound - 0.4), range.upperBound + 0.4)
        live = point
        let rounded = min(max(point.rounded(), range.lowerBound), range.upperBound)
        if rounded != store.shownRadius {
            store.choose(rounded)
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    private func snap(to point: Double) {
        let rounded = min(max(point.rounded(), range.lowerBound), range.upperBound)
        if rounded != store.shownRadius { NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now) }
        withAnimation(Ink.spring) {
            store.choose(rounded)
            live = nil
        }
    }

    /// Two-finger swipes and mouse wheels that land on the dial.
    private func watchScrolling() {
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { event in
            guard let content = event.window?.contentView else { return event }
            let point = event.locationInWindow
            guard frame.contains(CGPoint(x: point.x, y: content.bounds.height - point.y)) else { return event }
            let horizontal = abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY)
            var delta = horizontal ? event.scrollingDeltaX : event.scrollingDeltaY
            if !event.hasPreciseScrollingDeltas { delta *= spacing }
            move(to: (live ?? store.shownRadius) - delta / spacing)
            settle?.cancel()
            settle = Task {
                try? await Task.sleep(for: .milliseconds(140))
                if !Task.isCancelled { snap(to: live ?? store.shownRadius) }
            }
            return nil
        }
    }

    private func step(_ delta: Double) -> KeyPress.Result {
        snap(to: store.shownRadius + delta)
        return .handled
    }
}

// MARK: Running apps

/// Apps read their corners when they launch, so the ones started before the
/// last change are offered for a restart: one line, their icons stacked.
private struct StaleApps: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let apps = store.staleApps
        HStack(spacing: 10) {
            if apps.isEmpty {
                Text(store.hasApplied && !store.hasChanges
                     ? "Every running app has the new corners."
                     : "Apps pick up new corners when they launch.")
                    .font(Ink.font(12, .medium))
                    .foregroundStyle(Ink.faint)
                    .frame(maxWidth: .infinity)
            } else {
                HStack(spacing: -8) {
                    ForEach(apps.prefix(5), id: \.processIdentifier) { AppIcon(app: $0) }
                }
                Text(apps.count == 1 ? "1 app has the old corners" : "\(apps.count) apps have the old corners")
                    .font(Ink.font(12, .medium))
                    .foregroundStyle(Ink.secondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button("Restart") { store.restartAll() }
                    .buttonStyle(SoftPress())
                    .font(Ink.font(12, .semibold))
                    .foregroundStyle(Ink.primary)
                    .padding(.horizontal, 14)
                    .frame(height: 28)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .help("Quits \(apps.compactMap(\.localizedName).formatted()) and opens them again. Apps with unsaved work ask first.")
            }
        }
        .frame(height: 32)
        .animation(Ink.spring, value: apps.map(\.processIdentifier))
    }
}

/// One stacked icon; a click restarts just that app.
private struct AppIcon: View {
    @Environment(CornerStore.self) private var store
    let app: NSRunningApplication

    var body: some View {
        let busy = store.restarting.contains(app.processIdentifier)
        let name = app.localizedName ?? "App"

        Button { store.restart(app) } label: {
            Image(nsImage: app.icon ?? NSImage())
                .resizable()
                .frame(width: 28, height: 28)
                .opacity(busy ? 0.4 : 1)
                .overlay { if busy { ProgressView().controlSize(.mini) } }
        }
        .buttonStyle(SoftPress())
        .disabled(busy)
        .help("Restart \(name)")
        .accessibilityLabel("Restart \(name)")
    }
}

private struct ApplyButton: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let ready = store.hasChanges

        Button { withAnimation(Ink.spring) { store.apply() } } label: {
            HStack(spacing: 7) {
                if !ready {
                    Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                        .transition(.scale.combined(with: .opacity))
                }
                Text(ready ? "Apply to All Apps" : "Applied")
            }
            .font(Ink.font(14, .semibold))
            .foregroundStyle(ready ? Color.white : Ink.faint)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(Capsule().fill(ready ? Ink.primary : Ink.well))
            .contentShape(Capsule())
        }
        .buttonStyle(SoftPress())
        .disabled(!ready)
        .keyboardShortcut(.defaultAction)
        .animation(Ink.spring, value: ready)
    }
}

/// Presses in a touch, the way a soft key does.
private struct SoftPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}
