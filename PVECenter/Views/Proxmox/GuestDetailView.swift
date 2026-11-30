#if !os(tvOS)
import Charts
import SwiftUI

/// Fiche détaillée d'un conteneur LXC ou d'une VM : graphiques RRD, snapshots, sauvegardes, tâches.
public struct GuestDetailView: View {
    public var viewModel: AppViewModel
    public let route: GuestRoute

    @Environment(\.openURL) private var openURL
    @State private var timeframe: RRDTimeframe = .day
    @State private var detail: GuestDetail?
    @State private var loadError: String?
    @State private var isLoading = false
    @State private var pendingPower: PveAction?
    @State private var showSnapshotSheet = false
    @State private var rollbackTarget: GuestSnapshot?

    public init(viewModel: AppViewModel, route: GuestRoute) {
        self.viewModel = viewModel
        self.route = route
    }

    private var resource: PveResource? {
        viewModel.pveOverview?.resources.first {
            $0.vmid == route.vmid && $0.type == route.type && (route.node.isEmpty || ($0.node ?? route.node) == route.node)
        }
    }

    private var isRunning: Bool { detail?.isRunning ?? resource?.isRunning ?? false }
    private var isSelf: Bool { detail?.isSelf ?? resource?.isSelf ?? false }
    private var displayName: String { detail?.name ?? resource?.name ?? route.name }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                actionButtons

                if let loadError, detail == nil {
                    GroupedCard(padding: 20) {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.title2)
                                .foregroundStyle(.red)
                            Text("Fiche indisponible").font(.headline)
                            Text(loadError)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            Button("Réessayer") { Task { await load() } }
                                .adaptiveGlassButtonStyle()
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    performanceSection
                    hostedServicesSection
                    snapshotsSection
                    backupSection
                    informationSection
                    tasksSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(GroupedColors.background.ignoresSafeArea())
        .navigationTitle(displayName)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #endif
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if let url = detail.flatMap({ URL(string: $0.consoleUrl) }), !(detail?.consoleUrl.isEmpty ?? true) {
                    Button {
                        openURL(url)
                    } label: {
                        Label("Console", systemImage: "terminal")
                    }
                }
                Menu {
                    Button {
                        showSnapshotSheet = true
                    } label: {
                        Label("Créer un snapshot", systemImage: "camera")
                    }
                    if isRunning {
                        Button {
                            pendingPower = .reboot
                        } label: {
                            Label("Redémarrer", systemImage: "arrow.clockwise")
                        }
                        .disabled(isSelf)
                        Button(role: .destructive) {
                            pendingPower = .stop
                        } label: {
                            Label("Forcer l’arrêt", systemImage: "stop.fill")
                        }
                        .disabled(isSelf)
                    }
                    Button {
                        Task { await load() }
                    } label: {
                        Label("Actualiser", systemImage: "arrow.clockwise.circle")
                    }
                } label: {
                    Label("Plus d’actions", systemImage: "ellipsis")
                }
            }
        }
        .task(id: timeframe) {
            await load()
        }
        .task {
            // Actualisation légère toutes les 30 s tant que la fiche est affichée.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                if Task.isCancelled { break }
                await load(silent: true)
            }
        }
        .refreshable {
            await load()
        }
        .confirmationDialog(
            pendingPower.map { "\($0.label) \(displayName) ?" } ?? "",
            isPresented: Binding(get: { pendingPower != nil }, set: { if !$0 { pendingPower = nil } }),
            titleVisibility: .visible
        ) {
            if let action = pendingPower {
                Button(action.label, role: action.isDestructive ? .destructive : nil) {
                    Task {
                        await viewModel.executePveAction(route: route, action: action)
                        try? await Task.sleep(for: .seconds(1.5))
                        await load(silent: true)
                    }
                }
                Button("Annuler", role: .cancel) {}
            }
        } message: {
            if let action = pendingPower {
                Text(action.warningMessage)
            }
        }
        .confirmationDialog(
            "Restaurer « \(rollbackTarget?.name ?? "") » ?",
            isPresented: Binding(get: { rollbackTarget != nil }, set: { if !$0 { rollbackTarget = nil } }),
            titleVisibility: .visible
        ) {
            if let snapshot = rollbackTarget {
                Button("Restaurer", role: .destructive) {
                    Task {
                        if await viewModel.rollbackSnapshot(route: route, name: snapshot.name) {
                            try? await Task.sleep(for: .seconds(1.5))
                            await load(silent: true)
                        }
                    }
                }
                Button("Annuler", role: .cancel) {}
            }
        } message: {
            Text("Toutes les modifications faites depuis ce snapshot seront perdues\(isRunning ? " et l’invité sera arrêté pendant la restauration" : "").")
        }
        .sheet(isPresented: $showSnapshotSheet) {
            SnapshotCreateSheet(guestName: displayName, allowsRAM: route.type == .qemu) { request in
                let ok = await viewModel.createSnapshot(route: route, request: request)
                if ok {
                    try? await Task.sleep(for: .seconds(1))
                    await load(silent: true)
                }
                return ok
            }
        }
    }

    private func load(silent: Bool = false) async {
        if !silent { isLoading = true }
        defer { isLoading = false }
        do {
            detail = try await viewModel.loadGuestDetail(route: route, timeframe: timeframe)
            loadError = nil
        } catch {
            loadError = error.localizedDescription
        }
    }

    // MARK: En-tête

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                HStack(spacing: 6) {
                    StatusDotView(color: isRunning ? .green : .red, size: 7)
                    Text(isRunning
                         ? "Actif · \(FrenchFormat.uptime(detail?.uptimeSeconds ?? resource?.uptimeSeconds ?? 0))"
                         : "Arrêté")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(isRunning ? Color.green : Color.red)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background((isRunning ? Color.green : Color.red).opacity(0.16), in: Capsule())

                Text("\(route.type.badgeLabel) \(route.vmid) · \(detail?.node ?? resource?.node ?? route.node)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if isLoading {
                    ProgressView().controlSize(.small)
                }
            }
            if let detail, !(detail.config.osLabel.isEmpty && detail.config.primaryIp.isEmpty) {
                Text([detail.config.osLabel, detail.config.primaryIp].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.footnote.monospaced())
                    .foregroundStyle(.secondary)
            }
            if isSelf {
                Label("Conteneur de PVE Center : arrêt et restauration bloqués.", systemImage: "lock.shield")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: Boutons d'action (Liquid Glass)

    private var actionButtons: some View {
        HStack(spacing: 8) {
            actionButton("Console", systemImage: "terminal", tint: nil) {
                if let raw = detail?.consoleUrl, let url = URL(string: raw) { openURL(url) }
            }
            .disabled(detail?.consoleUrl.isEmpty ?? true)

            if isRunning {
                actionButton("Redémarrer", systemImage: "arrow.clockwise", tint: nil) {
                    pendingPower = .reboot
                }
                .disabled(isSelf)
                actionButton("Arrêter", systemImage: "power", tint: .red) {
                    pendingPower = .shutdown
                }
                .disabled(isSelf)
            } else {
                actionButton("Démarrer", systemImage: "play.fill", tint: .green) {
                    pendingPower = .start
                }
            }

            actionButton("Snapshot", systemImage: "camera", tint: nil) {
                showSnapshotSheet = true
            }
        }
    }

    private func actionButton(_ title: String, systemImage: String, tint: Color?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(tint ?? Color.accentColor)
        }
        .adaptiveGlassButtonStyle()
        .buttonBorderShape(.roundedRectangle(radius: 20))
    }

    // MARK: Performances

    private var performanceSection: some View {
        let points = detail?.rrd.points ?? []
        let markers = (detail?.tasks ?? []).filter(\.isLifecycleMarker)
        let memTotal = points.last(where: { $0.memTotalBytes != nil })?.memTotalBytes ?? detail?.memTotalBytes ?? 0
        let lastNet = points.last(where: { $0.netinBps != nil })

        return GroupedSection("Performances") {
            VStack(spacing: 10) {
                Picker("Période", selection: $timeframe) {
                    ForEach(RRDTimeframe.pickerCases) { frame in
                        Text(frame.label).tag(frame)
                    }
                }
                .pickerStyle(.segmented)

                GroupedCard {
                    metricChart(
                        label: "Processeur",
                        value: isRunning ? FrenchFormat.number(detail?.cpuPct ?? 0) : "—",
                        unit: "%",
                        points: points,
                        markers: markers,
                        yMax: 100,
                        extract: { $0.cpuPct }
                    )
                    metricChart(
                        label: "Mémoire",
                        value: isRunning ? ByteFormatters.formatBytes(detail?.memUsedBytes ?? 0) : "—",
                        unit: memTotal > 0 ? "sur \(ByteFormatters.formatBytes(memTotal))" : "",
                        points: points,
                        markers: markers,
                        yMax: memTotal > 0 ? Double(memTotal) : nil,
                        showsSeparator: true,
                        extract: { $0.memUsedBytes.map(Double.init) }
                    )
                    HStack(spacing: 12) {
                        Text("Réseau").foregroundStyle(.secondary)
                        Spacer()
                        Text("↓ \(FrenchFormat.rate(lastNet?.netinBps))").monospacedDigit()
                        Text("↑ \(FrenchFormat.rate(lastNet?.netoutBps))")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .overlay(alignment: .top) {
                        Rectangle().fill(GroupedColors.separator).frame(height: 0.5).padding(.leading, 16)
                    }
                }
                if !markers.isEmpty {
                    Text("Les lignes pointillées marquent les démarrages, arrêts et restaurations.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
            }
        }
    }

    private func metricChart(
        label: String,
        value: String,
        unit: String,
        points: [RRDPoint],
        markers: [GuestTask],
        yMax: Double?,
        showsSeparator: Bool = false,
        extract: @escaping (RRDPoint) -> Double?
    ) -> some View {
        let samples = points.compactMap { point in extract(point).map { (point.date, $0) } }
        let range = (points.first?.date ?? Date())...(points.last?.date ?? Date())
        let visibleMarkers = markers.filter { range.contains($0.date) }
        let upper = yMax ?? max(1, (samples.map(\.1).max() ?? 1) * 1.15)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.system(size: 24, weight: .semibold, design: .rounded).monospacedDigit())
                Text(unit)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if samples.isEmpty {
                Text(isRunning ? "Pas encore d’historique pour cette période." : "Invité arrêté : aucun historique récent.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            } else {
                Chart {
                    ForEach(samples, id: \.0) { sample in
                        AreaMark(x: .value("Temps", sample.0), y: .value(label, sample.1))
                            .foregroundStyle(Color.accentColor.opacity(0.18))
                            .interpolationMethod(.monotone)
                        LineMark(x: .value("Temps", sample.0), y: .value(label, sample.1))
                            .foregroundStyle(Color.accentColor)
                            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            .interpolationMethod(.monotone)
                    }
                    ForEach(visibleMarkers) { task in
                        RuleMark(x: .value("Événement", task.date))
                            .foregroundStyle(Color.secondary.opacity(0.7))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    }
                }
                .chartYScale(domain: 0...upper)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine().foregroundStyle(GroupedColors.separator)
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisValueLabel(format: timeframe == .hour || timeframe == .day
                                       ? .dateTime.hour().minute()
                                       : .dateTime.day().month(.abbreviated))
                    }
                }
                .frame(height: 110)
                .accessibilityLabel("\(label) sur \(timeframe.label)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .overlay(alignment: .top) {
            if showsSeparator {
                Rectangle().fill(GroupedColors.separator).frame(height: 0.5).padding(.leading, 16)
            }
        }
    }

    // MARK: Services hébergés (détectés via l'adresse IP)

    @ViewBuilder
    private var hostedServicesSection: some View {
        let ip = (detail?.config.primaryIp ?? "").split(separator: "/").first.map(String.init)?.lowercased() ?? ""
        let name = displayName.lowercased()
        let hosted = viewModel.categories.flatMap(\.services).filter { service in
            if let linked = service.guestVmid, linked > 0, linked == route.vmid,
               (service.guestType ?? "lxc") == route.type.rawValue {
                return true
            }
            return [service.url, service.pingUrl ?? ""].contains { raw in
                guard let host = URL(string: raw.contains("://") ? raw : "http://\(raw)")?.host?.lowercased(), !host.isEmpty else {
                    return false
                }
                return host == ip || host == name || host.split(separator: ".").first.map(String.init) == name
            }
        }
        if !hosted.isEmpty {
            GroupedSection("Services hébergés") {
                GroupedCard {
                    ForEach(Array(hosted.enumerated()), id: \.element.id) { index, service in
                        HStack(spacing: 12) {
                            StatusDotView(color: service.online ? .green : .red, size: 10)
                            HStack {
                                Text(service.name)
                                Spacer()
                                Text(service.online
                                     ? (service.latencyMs.map { "\(Int($0)) ms" } ?? "En ligne")
                                     : "Hors ligne")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(service.online ? Color.secondary : Color.red)
                            }
                            .padding(.vertical, 12)
                            .overlay(alignment: .top) {
                                if index > 0 { Rectangle().fill(GroupedColors.separator).frame(height: 0.5) }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }

    // MARK: Snapshots

    private var snapshotsSection: some View {
        GroupedSection("Snapshots", trailing: {
            Button("Créer") { showSnapshotSheet = true }
                .font(.body)
                .disabled(detail == nil)
        }) {
            GroupedCard {
                let snapshots = detail?.snapshots ?? []
                if snapshots.isEmpty {
                    Text(detail == nil ? "Chargement…" : "Aucun snapshot. Créez-en un avant une mise à jour risquée.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(16)
                } else {
                    ForEach(Array(snapshots.enumerated()), id: \.element.id) { index, snapshot in
                        Menu {
                            Button(role: .destructive) {
                                rollbackTarget = snapshot
                            } label: {
                                Label("Restaurer ce snapshot", systemImage: "clock.arrow.circlepath")
                            }
                            .disabled(isSelf)
                        } label: {
                            GroupedRow(
                                systemImage: "camera.fill",
                                tint: .gray,
                                title: snapshot.name,
                                subtitle: [
                                    snapshot.date.map { $0.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(Locale(identifier: "fr_FR"))) },
                                    snapshot.description.isEmpty ? nil : snapshot.description,
                                    snapshot.vmstate ? "avec RAM" : nil,
                                ].compactMap { $0 }.joined(separator: " · "),
                                showsSeparator: index > 0
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Sauvegardes

    private var backupSection: some View {
        let backups = detail?.backups ?? []
        let last = backups.first
        let calendar = Calendar.current
        let days: [Bool] = (0..<14).map { offset in
            guard let day = calendar.date(byAdding: .day, value: offset - 13, to: calendar.startOfDay(for: Date())) else { return false }
            return backups.contains { calendar.isDate($0.date, inSameDayAs: day) }
        }
        let fresh = last.map { Date().timeIntervalSince($0.date) < 2 * 86_400 } ?? false

        return GroupedSection("Sauvegarde") {
            GroupedCard(padding: 16) {
                if let last {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: fresh ? "checkmark" : "exclamationmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 30, height: 30)
                                .background(fresh ? Color.green : Color.orange, in: Circle())
                            VStack(alignment: .leading, spacing: 1) {
                                Text(FrenchFormat.relative(last.date).capitalized(with: Locale(identifier: "fr_FR")))
                                Text("\(ByteFormatters.formatBytes(last.sizeBytes)) · \(last.storage)\(last.verified == true ? " · vérifiée" : "")")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        HStack(spacing: 3) {
                            ForEach(Array(days.enumerated()), id: \.offset) { _, has in
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(has ? Color.green : GroupedColors.separator)
                                    .frame(height: 16)
                            }
                        }
                        .accessibilityElement()
                        .accessibilityLabel("Sauvegardes présentes \(days.filter { $0 }.count) jours sur les 14 derniers")
                    }
                } else {
                    Text(detail == nil
                         ? "Chargement…"
                         : (detail?.backupStorages.isEmpty ?? true)
                            ? "Aucun stockage de sauvegarde visible sur ce nœud."
                            : "Aucune sauvegarde trouvée sur \(detail?.backupStorages.joined(separator: ", ") ?? "").")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Informations

    @ViewBuilder
    private var informationSection: some View {
        if let detail {
            GroupedSection("Informations") {
                GroupedCard {
                    ForEach(Array(detail.config.summary.enumerated()), id: \.element.id) { index, row in
                        HStack(spacing: 10) {
                            Text(row.label)
                            Spacer(minLength: 12)
                            Text(row.value)
                                .font(row.mono ? .body.monospaced() : .body)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                                .lineLimit(2)
                        }
                        .padding(.vertical, 12)
                        .overlay(alignment: .top) {
                            if index > 0 { Rectangle().fill(GroupedColors.separator).frame(height: 0.5) }
                        }
                        .padding(.horizontal, 16)
                    }
                    if !detail.config.description.isEmpty {
                        Text(detail.config.description)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(16)
                            .overlay(alignment: .top) {
                                Rectangle().fill(GroupedColors.separator).frame(height: 0.5).padding(.leading, 16)
                            }
                    }
                }
            }
        }
    }

    // MARK: Tâches

    @ViewBuilder
    private var tasksSection: some View {
        if let tasks = detail?.tasks, !tasks.isEmpty {
            GroupedSection("Tâches récentes") {
                GroupedCard {
                    ForEach(Array(tasks.prefix(8).enumerated()), id: \.element.id) { index, task in
                        HStack(spacing: 12) {
                            StatusDotView(color: task.isRunning ? .accentColor : (task.isOK ? .green : .red), size: 10)
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(task.label)
                                    Text([task.user, task.durationSec.map { "\($0) s" }].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(FrenchFormat.clock(task.date))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 10)
                            .overlay(alignment: .top) {
                                if index > 0 { Rectangle().fill(GroupedColors.separator).frame(height: 0.5) }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }
}

// MARK: - Feuille de création de snapshot

private struct SnapshotCreateSheet: View {
    let guestName: String
    let allowsRAM: Bool
    let onCreate: (SnapshotCreateRequest) async -> Bool

    @Environment(\.dismiss) private var dismiss
    @State private var name = SnapshotCreateRequest.defaultName()
    @State private var note = ""
    @State private var includeRAM = false
    @State private var isSubmitting = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nom", text: $name)
                        .font(.body.monospaced())
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .autocorrectionDisabled()
                    TextField("Description (facultatif)", text: $note)
                    if allowsRAM {
                        Toggle("Inclure la RAM (état de la VM)", isOn: $includeRAM)
                    }
                } footer: {
                    if !SnapshotCreateRequest.isValidName(name) {
                        Text("2 à 40 caractères, commence par une lettre ; lettres, chiffres, « - » et « _ ».")
                            .foregroundStyle(.red)
                    } else {
                        Text("Le snapshot capture l’état actuel de \(guestName).")
                    }
                }
            }
            .navigationTitle("Nouveau snapshot")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                        .disabled(isSubmitting)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        isSubmitting = true
                        Task {
                            let ok = await onCreate(SnapshotCreateRequest(
                                name: name,
                                description: note,
                                vmstate: allowsRAM && includeRAM
                            ))
                            isSubmitting = false
                            if ok { dismiss() }
                        }
                    } label: {
                        if isSubmitting { ProgressView() } else { Text("Créer") }
                    }
                    .disabled(isSubmitting || !SnapshotCreateRequest.isValidName(name))
                }
            }
        }
        .presentationDetents([.medium])
    }
}
#endif
