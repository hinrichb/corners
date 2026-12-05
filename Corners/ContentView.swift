//
//  ContentView.swift
//  Corners
//
//  One sheet of paper: a preview at real size, the number, the ways to set it,
//  and one button. White is the only colour; everything else is the same
//  near-black at different strengths.
//

import SwiftUI

private enum Ink {
    static let primary = Color(white: 0.11)
    static let secondary = Color(white: 0.52)
    static let faint = Color(white: 0.72)
    static let well = Color.black.opacity(0.045)
    static let spring = Animation.spring(response: 0.34, dampingFraction: 0.82)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

struct ContentView: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        @Bindable var store = store

        VStack(spacing: 0) {
            Stage()
            Readout().padding(.top, 20)
            PresetBar().padding(.top, 18)
            RadiusSlider().padding(.top, 26).padding(.horizontal, 4)
            Rectangle().fill(Ink.well).frame(height: 1).padding(.vertical, 20)

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Panels and utility windows too").font(Ink.font(13, .semibold)).foregroundStyle(Ink.primary)
                    Text("Inspectors, color pickers and other small windows get the same corners.")
                        .font(Ink.font(11.5)).foregroundStyle(Ink.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                SoftSwitch(isOn: $store.includesPanels)
                    .accessibilityLabel("Panels and utility windows too")
            }
            .disabled(store.draft == nil)
            .opacity(store.draft == nil ? 0.4 : 1)
            .animation(.easeOut(duration: 0.2), value: store.draft == nil)

            Rectangle().fill(Ink.well).frame(height: 1).padding(.vertical, 20)
            RunningApps()
            ApplyButton().padding(.top, 22)
        }
        // The hidden title bar keeps 32 pt of safe area above this.
        .padding(.horizontal, 32)
        .padding(.top, 12)
        .padding(.bottom, 26)
        .frame(width: 520)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.white.ignoresSafeArea())
    }
}

// MARK: Preview

/// A small window on a recessed desk, drawn at real size. Its sidebar floats
/// inside it like a Liquid Glass sidebar, rounded concentrically: the outer
/// radius less the gap.
private struct Stage: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let radius = store.shownRadius
        let outer = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = RoundedRectangle(cornerRadius: max(radius - 7, 2), style: .continuous)
        let line = { (width: CGFloat, opacity: Double) in
            Capsule().fill(.black.opacity(opacity)).frame(width: width, height: 6)
        }

        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(Ink.well)
            .frame(height: 256)
            .overlay {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            ForEach(0..<3, id: \.self) { _ in Circle().fill(Ink.faint).frame(width: 9, height: 9) }
                        }
                        .padding(.bottom, 8)
                        ForEach([54, 40, 60, 34, 46], id: \.self) { line(CGFloat($0), 0.07) }
                    }
                    .padding([.top, .leading], 12)
                    .frame(width: 92, alignment: .topLeading)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(inner.fill(Color(white: 0.962)))
                    .padding(7)

                    VStack(alignment: .leading, spacing: 10) {
                        line(96, 0.10).padding(.bottom, 4)
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 7, style: .continuous).fill(.black.opacity(0.05)).frame(height: 46)
                            }
                        }
                        ForEach([150, 118, 136], id: \.self) { line(CGFloat($0), 0.06) }
                    }
                    .padding(.top, 30).padding(.leading, 6).padding(.trailing, 16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                .frame(width: 320, height: 192)
                .background(outer.fill(.white))
                .overlay(outer.strokeBorder(.black.opacity(0.07), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.13), radius: 20, y: 12)
                .shadow(color: .black.opacity(0.05), radius: 2, y: 1)
                .offset(y: 10)
                .animation(Ink.spring, value: radius)
            }
            .overlay(alignment: .topLeading) {
                Pill(text: store.activeLabel).padding(12)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Preview of a window with \(Int(radius)) point corners")
    }
}

private struct Readout: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        let radius = store.shownRadius
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int(radius))")
                    .font(Ink.font(46, .semibold).monospacedDigit())
                    .foregroundStyle(Ink.primary)
                    .contentTransition(.numericText(value: radius))
                Text("pt").font(Ink.font(15, .semibold)).foregroundStyle(Ink.secondary)
            }
            Text(store.selectedPreset?.detail ?? "Custom radius")
                .font(Ink.font(12, .medium))
                .foregroundStyle(Ink.secondary)
        }
        .animation(Ink.spring, value: radius)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Controls

private struct PresetBar: View {
    @Environment(CornerStore.self) private var store
    @Namespace private var selection

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Preset.all) { preset in
                let selected = store.selectedPreset == preset
                Button {
                    withAnimation(Ink.spring) { store.choose(preset.radius) }
                } label: {
                    Text(preset.name)
                        .font(Ink.font(12.5, selected ? .semibold : .medium))
                        .foregroundStyle(selected ? Ink.primary : Ink.secondary)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .background {
                            if selected {
                                Capsule().fill(.black.opacity(0.07)).matchedGeometryEffect(id: "selection", in: selection)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(SoftPress())
                .help(preset.detail)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .glassEffect(.regular, in: Capsule())
    }
}

/// A track in the paper, ink up to the knob, and a tick where the system's own
/// radius sits.
private struct RadiusSlider: View {
    @Environment(CornerStore.self) private var store
    @State private var width: CGFloat = 450
    @State private var dragging = false
    @FocusState private var focused: Bool
    private let knob: CGFloat = 22

    var body: some View {
        let range = CornerStore.range
        let travel = max(width - knob, 1)
        let position = { (radius: Double) in travel * (radius - range.lowerBound) / (range.upperBound - range.lowerBound) }
        let x = position(store.shownRadius)

        VStack(spacing: 8) {
            ZStack(alignment: .leading) {
                Capsule().fill(.black.opacity(0.07)).frame(height: 6)
                Capsule().fill(Ink.primary).frame(width: x + knob / 2, height: 6)
                Capsule().fill(Ink.faint).frame(width: 2, height: 14)
                    .offset(x: position(CornerStore.systemRadius) + knob / 2 - 1, y: -14)
                Circle()
                    .fill(.white)
                    .frame(width: knob, height: knob)
                    .shadow(color: .black.opacity(0.2), radius: dragging ? 5 : 2.5, y: 1)
                    // Keyboard focus is a soft ring on the knob, not a box.
                    .overlay(Circle().strokeBorder(Ink.primary.opacity(focused ? 0.22 : 0), lineWidth: 3).padding(-4))
                    .scaleEffect(dragging ? 1.12 : 1)
                    .offset(x: x)
            }
            .frame(height: knob)
            .contentShape(Rectangle())
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    if !dragging { withAnimation(.easeOut(duration: 0.15)) { dragging = true } }
                    let fraction = min(max((drag.location.x - knob / 2) / travel, 0), 1)
                    store.choose(range.lowerBound + fraction * (range.upperBound - range.lowerBound))
                }
                .onEnded { _ in withAnimation(.easeOut(duration: 0.2)) { dragging = false } })

            HStack { Text("Square"); Spacer(); Text("Round") }
                .font(Ink.font(10.5, .medium))
                .foregroundStyle(Ink.faint)
        }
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

    private func step(_ delta: Double) -> KeyPress.Result {
        let range = CornerStore.range
        withAnimation(Ink.spring) { store.choose(min(max(store.shownRadius + delta, range.lowerBound), range.upperBound)) }
        return .handled
    }
}

// MARK: Running apps

private struct RunningApps: View {
    @Environment(CornerStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text("Running apps").font(Ink.font(13, .semibold)).foregroundStyle(Ink.primary)
                if !store.staleApps.isEmpty {
                    Pill(text: "\(store.staleApps.count) with old corners")
                    Spacer(minLength: 0)
                    Button("Restart All") { store.restartAll() }
                        .buttonStyle(SoftPress())
                        .font(Ink.font(11.5, .semibold))
                        .foregroundStyle(Ink.primary)
                        .padding(.horizontal, 12)
                        .frame(height: 26)
                        .glassEffect(.regular.interactive(), in: Capsule())
                        .help("Quits each app normally and opens it again. Apps with unsaved work ask first.")
                }
            }
            .frame(height: 26)

            Group {
                if store.staleApps.isEmpty {
                    Text(hint)
                        .font(Ink.font(11.5))
                        .foregroundStyle(Ink.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: 6) {
                            ForEach(store.staleApps, id: \.processIdentifier) { AppChip(app: $0) }
                        }
                    }
                    .scrollIndicators(.never)
                }
            }
            .frame(height: 72)
        }
        .animation(Ink.spring, value: store.staleApps.map(\.processIdentifier))
    }

    private var hint: String {
        if !store.hasApplied {
            return "Apps read their corners when they launch. After you apply, running apps show up here so you can restart them with one click."
        }
        return store.hasChanges
            ? "After you apply, apps that still have the old corners show up here."
            : "All running apps have the new corners."
    }
}

private struct AppChip: View {
    @Environment(CornerStore.self) private var store
    let app: NSRunningApplication
    @State private var hovering = false

    var body: some View {
        let busy = store.restarting.contains(app.processIdentifier)
        let name = app.localizedName ?? "App"

        Button { store.restart(app) } label: {
            VStack(spacing: 5) {
                Image(nsImage: app.icon ?? NSImage())
                    .resizable()
                    .frame(width: 40, height: 40)
                    .overlay {
                        if busy {
                            ProgressView().controlSize(.small)
                        } else if hovering {
                            Image(systemName: "arrow.clockwise")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Ink.primary)
                                .frame(width: 22, height: 22)
                                .glassEffect(.regular, in: Circle())
                                .offset(x: 14, y: 14)
                                .transition(.scale(scale: 0.6).combined(with: .opacity))
                        }
                    }
                Text(name).font(Ink.font(10, .medium)).foregroundStyle(Ink.secondary).lineLimit(1)
            }
            .frame(width: 62, height: 66)
            .opacity(busy ? 0.5 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(SoftPress())
        .disabled(busy)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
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
            .font(Ink.font(13.5, .semibold))
            .foregroundStyle(ready ? Color.white : Ink.secondary)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(Capsule().fill(ready ? Ink.primary : Ink.well))
            .contentShape(Capsule())
        }
        .buttonStyle(SoftPress())
        .disabled(!ready)
        .keyboardShortcut(.defaultAction)
        .animation(Ink.spring, value: ready)
    }
}

// MARK: Small pieces

/// Presses in a touch, the way a soft key does.
private struct SoftPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// A glass pill holding a few words or numbers.
private struct Pill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Ink.font(10.5, .medium).monospacedDigit())
            .foregroundStyle(Ink.secondary)
            .padding(.horizontal, 9)
            .frame(height: 22)
            .glassEffect(.regular, in: Capsule())
            .contentTransition(.numericText())
    }
}

/// A recess when off, ink when on, and always a white knob.
private struct SoftSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) { isOn.toggle() }
        } label: {
            Capsule()
                .fill(isOn ? Ink.primary : .black.opacity(0.09))
                .frame(width: 38, height: 22)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle().fill(.white).shadow(color: .black.opacity(0.18), radius: 2, y: 1).padding(2)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}
