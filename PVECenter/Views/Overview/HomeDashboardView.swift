#if !os(tvOS)
import Charts
import SwiftUI

// MARK: - Couleurs système « listes groupées » (iOS/iPadOS/macOS)

enum GroupedColors {
    static var background: Color {
        #if os(iOS)
        Color(uiColor: .systemGroupedBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    static var card: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    static var separator: Color {
        #if os(iOS)
        Color(uiColor: .separator)
        #else
        Color(nsColor: .separatorColor)
        #endif
    }
}

// MARK: - Briques visuelles partagées (Accueil & fiche invité)

struct GroupedSection<Content: View, Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: () -> Trailing
    @ViewBuilder var content: () -> Content

    init(_ title: String, @ViewBuilder trailing: @escaping () -> Trailing, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.trailing = trailing
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.title3.weight(.semibold))
                Spacer(minLength: 8)
                trailing()
            }
            .padding(.horizontal, 4)
            content()
        }
    }
}

extension GroupedSection where Trailing == EmptyView {
    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.init(title, trailing: { EmptyView() }, content: content)
    }
}

struct GroupedCard<Content: View>: View {
    var padding: CGFloat = 0
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content()
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GroupedColors.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Ligne de liste façon Réglages : icône carrée colorée, titre, sous-titre, chevron.
struct GroupedRow: View {
    let systemImage: String
    let tint: Color
    let title: String
    var subtitle: String?
    var subtitleColor: Color = .secondary
    var showsSeparator: Bool = true
    var showsChevron: Bool = true
    var trailing: String?

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    if let subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(subtitleColor)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .overlay(alignment: .top) {
                if showsSeparator {
                    Rectangle().fill(GroupedColors.separator).frame(height: 0.5)
                }
            }
        }
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
    }
}

struct StatusDotView: View {
    let color: Color
    var size: CGFloat = 8

    var body: some View {
        Circle().fill(color).frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct SparklineChart: View {
    let points: [RRDPoint]
    let value: (RRDPoint) -> Double?
    var tint: Color = .accentColor
    var height: CGFloat = 34
    var yMax: Double?

    var body: some View {
        let samples = points.compactMap { point in value(point).map { (point.date, $0) } }
        Chart {
            ForEach(samples, id: \.0) { sample in
                AreaMark(x: .value("Temps", sample.0), y: .value("Valeur", sample.1))
                    .foregroundStyle(tint.opacity(0.18))
                    .interpolationMethod(.monotone)
                LineMark(x: .value("Temps", sample.0), y: .value("Valeur", sample.1))
                    .foregroundStyle(tint)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.monotone)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...(yMax ?? max(1, (samples.map(\.1).max() ?? 1) * 1.15)))
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

enum FrenchFormat {
    static func number(_ value: Double, digits: Int = 1) -> String {
        value.formatted(.number.precision(.fractionLength(digits)).locale(Locale(identifier: "fr_FR")))
    }

    static func rate(_ bytesPerSec: Double?) -> String {
        guard let bytesPerSec, bytesPerSec > 0 else { return "—" }
        if bytesPerSec >= 1_048_576 { return "\(number(bytesPerSec / 1_048_576)) Mo/s" }
        if bytesPerSec >= 1024 { return "\(number(bytesPerSec / 1024, digits: 0)) Ko/s" }
        return "\(number(bytesPerSec, digits: 0)) o/s"
    }

    static func uptime(_ seconds: Int) -> String {
        guard seconds > 0 else { return "—" }
        let d = seconds / 86_400
        let h = (seconds % 86_400) / 3600
        let m = (seconds % 3600) / 60
        if d > 0 { return "\(d) j \(h) h" }
        if h > 0 { return "\(h) h \(m) min" }
        return "\(m) min"
    }

    static func clock(_ date: Date) -> String {
        let calendar = Calendar.current
        let time = date.formatted(.dateTime.hour().minute().locale(Locale(identifier: "fr_FR")))
        if calendar.isDateInToday(date) { return time }
        if calendar.isDateInYesterday(date) { return "hier \(time)" }
        return date.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "fr_FR")))
    }

    static func relative(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    static func isoDate(_ iso: String?) -> Date? {
        guard let iso, !iso.isEmpty else { return nil }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return withFraction.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
    }
}

// MARK: - Accueil (direction Liquid Glass)

public struct HomeDashboardView: View {
    public var viewModel: AppViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var ackInFlight: String?

    public init(viewModel: AppViewModel) {
        self.viewModel = viewModel
    }

    private var overview: PveOverview? { viewModel.pveOverview }

    private var activeIncidents: [IncidentEvent] {
        viewModel.incidents.filter(\.isActive)
    }

    private var allServices: [ServiceItem] {
        viewModel.categories.flatMap(\.services)
    }

    private var onlineServices: Int {
        allServices.filter(\.online).count
    }

    private var clusterNodes: [ClusterNode] {
        overview?.clusterNodes ?? []
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                statusHeader

                if viewModel.isInitialLoading && overview == nil {
                    GroupedCard(padding: 24) {
                        ProgressView("Synchronisation avec l’infrastructure…")
                            .frame(maxWidth: .infinity)
                    }
                } else {
                    if let incident = activeIncidents.first {
                        incidentCard(incident)
                    }
                    watchSection
                    resourcesSection
                    servicesSection
                    guestsSection
                    activitySection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(GroupedColors.background.ignoresSafeArea())
        .navigationDestination(for: GuestRoute.self) { route in
            GuestDetailView(viewModel: viewModel, route: route)
        }
        .task(id: viewModel.selectedClusterNode) {
            await viewModel.refreshNodeRRD()
        }
        .refreshable {
            await viewModel.refreshAll(silent: false)
            await viewModel.refreshNodeRRD()
        }
    }

    // MARK: État global

    private var statusHeader: some View {
        let critical = !activeIncidents.isEmpty || clusterNodes.contains { !$0.online }
        let warnings = !watchItems.isEmpty
        let color: Color = critical ? .red : (warnings ? .orange : .green)
        let title: String = {
            if !activeIncidents.isEmpty {
                let n = activeIncidents.count
                return "\(n) incident\(n > 1 ? "s" : "") en cours"
            }
            return "Tout fonctionne"
        }()
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                StatusDotView(color: color)
                Text(title)
                    .font(.headline)
            }
            Text(statusSubtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }

    private var statusSubtitle: String {
        var parts: [String] = []
        if !allServices.isEmpty {
            parts.append("\(onlineServices) sur \(allServices.count) services en ligne")
        }
        if !clusterNodes.isEmpty {
            let online = clusterNodes.filter(\.online).count
            parts.append("\(online) nœud\(online > 1 ? "s" : "") opérationnel\(online > 1 ? "s" : "")")
        }
        if let lastUpdated = viewModel.lastUpdated {
            parts.append(FrenchFormat.relative(lastUpdated))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Incident prioritaire (boutons Liquid Glass)

    private func incidentCard(_ incident: IncidentEvent) -> some View {
        let since = FrenchFormat.isoDate(incident.startedAt).map { FrenchFormat.relative($0) } ?? ""
        let title = incident.title.localizedCaseInsensitiveContains(incident.serviceName)
            ? incident.title
            : "\(incident.serviceName) : \(incident.title)"
        return GroupedCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundStyle(.red)
                        .frame(width: 44, height: 44)
                        .background(Color.red.opacity(0.16), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                            .lineLimit(2)
                        Text([incident.message, since].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                HStack(spacing: 10) {
                    if !incident.acknowledged {
                        Button {
                            ackInFlight = incident.id
                            Task {
                                await viewModel.acknowledgeIncident(id: incident.id)
                                ackInFlight = nil
                            }
                        } label: {
                            Group {
                                if ackInFlight == incident.id {
                                    ProgressView()
                                } else {
                                    Text("Acquitter").fontWeight(.semibold)
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .adaptiveGlassButtonStyle(prominent: true)
                        .controlSize(.large)
                        .disabled(ackInFlight != nil)
                    }
                    Button {
                        viewModel.selectedTab = .operations
                    } label: {
                        Text("Détails").frame(maxWidth: .infinity)
                    }
                    .adaptiveGlassButtonStyle()
                    .controlSize(.large)
                }
            }
        }
    }

    // MARK: À surveiller

    private struct WatchItem: Identifiable {
        let id: String
        let systemImage: String
        let tint: Color
        let title: String
        let subtitle: String
        let action: () -> Void
    }

    private var watchItems: [WatchItem] {
        var items: [WatchItem] = []
        for node in clusterNodes where !node.online {
            items.append(WatchItem(
                id: "node-\(node.name)", systemImage: "server.rack", tint: .red,
                title: "Nœud \(node.name) hors ligne", subtitle: "Ne répond plus à l’API Proxmox",
                action: { viewModel.selectedTab = .proxmox }
            ))
        }
        for incident in activeIncidents.dropFirst() {
            items.append(WatchItem(
                id: "inc-\(incident.id)", systemImage: "exclamationmark.triangle.fill",
                tint: incident.severity == "critical" ? .red : .orange,
                title: incident.serviceName, subtitle: incident.title,
                action: { viewModel.selectedTab = .operations }
            ))
        }
        let healthy: Set<String> = ["PASSED", "OK", "UNKNOWN", ""]
        for drive in overview?.externalStorage?.drives ?? [] where !healthy.contains(drive.health.uppercased()) {
            items.append(WatchItem(
                id: "smart-\(drive.id)", systemImage: "internaldrive.fill", tint: .orange,
                title: "\(drive.label) : SMART \(drive.health)",
                subtitle: [drive.model, drive.devpath].filter { !$0.isEmpty }.joined(separator: " · "),
                action: { viewModel.selectedTab = .storage }
            ))
        }
        if let pool = overview?.externalStorage?.pool, pool.totalBytes > 0, pool.usedPct >= 85 {
            items.append(WatchItem(
                id: "pool", systemImage: "externaldrive.fill", tint: pool.usedPct >= 95 ? .red : .orange,
                title: "\(pool.name) rempli à \(FrenchFormat.number(pool.usedPct)) %",
                subtitle: "\(ByteFormatters.formatBytes(pool.availBytes)) libres",
                action: { viewModel.selectedTab = .storage }
            ))
        }
        let updates = viewModel.availableUpdatesCount
        if updates > 0 {
            items.append(WatchItem(
                id: "updates", systemImage: "arrow.up", tint: .accentColor,
                title: "\(updates) mise\(updates > 1 ? "s" : "") à jour",
                subtitle: "Centre de mises à jour",
                action: { viewModel.showUpdatesSheet = true }
            ))
        }
        let pending = (viewModel.opsOverview?.seerrRequests ?? []).filter { $0.status == 1 }
        if !pending.isEmpty {
            items.append(WatchItem(
                id: "seerr", systemImage: "tray.full.fill", tint: .purple,
                title: "\(pending.count) demande\(pending.count > 1 ? "s" : "") Jellyseerr",
                subtitle: pending.prefix(3).map(\.title).joined(separator: ", "),
                action: { viewModel.selectedTab = .operations }
            ))
        }
        return items
    }

    @ViewBuilder
    private var watchSection: some View {
        let items = watchItems
        if !items.isEmpty {
            GroupedSection("À surveiller") {
                GroupedCard {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        Button(action: item.action) {
                            GroupedRow(
                                systemImage: item.systemImage,
                                tint: item.tint,
                                title: item.title,
                                subtitle: item.subtitle,
                                showsSeparator: index > 0
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Ressources

    private var resourcesSection: some View {
        let node = overview?.node
        let points = viewModel.nodeRRD?.points ?? []
        let lastNet = points.last(where: { $0.netinBps != nil })
        let pool = overview?.externalStorage?.pool
        let storagePct: Double = {
            if let pool, pool.totalBytes > 0 { return pool.usedPct }
            if let node, node.rootfsTotalBytes > 0 {
                return Double(node.rootfsUsedBytes) / Double(node.rootfsTotalBytes) * 100
            }
            return 0
        }()
        let storageSub: String = {
            if let pool, pool.totalBytes > 0 {
                return "\(ByteFormatters.formatBytes(pool.usedBytes)) sur \(ByteFormatters.formatBytes(pool.totalBytes))"
            }
            return "rootfs"
        }()
        let netParts = FrenchFormat.rate(lastNet?.netinBps).split(separator: " ")

        return GroupedSection("Ressources", trailing: {
            Picker("Période", selection: Binding(
                get: { viewModel.nodeRRDTimeframe },
                set: { newValue in Task { await viewModel.refreshNodeRRD(timeframe: newValue) } }
            )) {
                ForEach([RRDTimeframe.day, .week, .month]) { frame in
                    Text(frame.label).tag(frame)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }) {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                resourceTile(
                    label: "Processeur",
                    value: node.map { FrenchFormat.number($0.cpuPct) } ?? "—",
                    unit: "%",
                    subtitle: node.map { "charge \($0.loadavg.first?.replacingOccurrences(of: ".", with: ",") ?? "—")" } ?? "—"
                ) {
                    SparklineChart(points: points, value: { $0.cpuPct })
                }
                resourceTile(
                    label: "Mémoire",
                    value: node.map { FrenchFormat.number($0.memPct) } ?? "—",
                    unit: "%",
                    subtitle: node.map { "\(ByteFormatters.formatBytes($0.memUsedBytes)) sur \(ByteFormatters.formatBytes($0.memTotalBytes))" } ?? "—"
                ) {
                    SparklineChart(points: points, value: { $0.memPct }, yMax: 100)
                }
                resourceTile(
                    label: "Stockage",
                    value: FrenchFormat.number(storagePct),
                    unit: "%",
                    subtitle: storageSub,
                    subtitleColor: storagePct >= 85 ? .orange : .secondary
                ) {
                    ProgressView(value: min(100, storagePct), total: 100)
                        .tint(storagePct >= 95 ? .red : storagePct >= 85 ? .orange : .accentColor)
                        .frame(height: 34, alignment: .bottom)
                }
                resourceTile(
                    label: "Réseau",
                    value: netParts.first.map(String.init) ?? "—",
                    unit: netParts.count > 1 ? String(netParts[1]) : "",
                    subtitle: lastNet.map { "↑ \(FrenchFormat.rate($0.netoutBps))" } ?? "Historique indisponible"
                ) {
                    SparklineChart(points: points, value: { $0.netinBps })
                }
            }
        }
    }

    private func resourceTile<Graph: View>(
        label: String,
        value: String,
        unit: String,
        subtitle: String,
        subtitleColor: Color = .secondary,
        @ViewBuilder graph: () -> Graph
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 30, weight: .semibold, design: .rounded).monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(unit)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text(subtitle)
                .font(.footnote)
                .foregroundStyle(subtitleColor)
                .lineLimit(1)
            graph()
                .padding(.top, 6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GroupedColors.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Services

    @ViewBuilder
    private var servicesSection: some View {
        let categories = viewModel.categories.filter { !$0.services.isEmpty }
        if !categories.isEmpty {
            GroupedSection("Services", trailing: {
                Text("\(onlineServices) / \(allServices.count)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }) {
                GroupedCard {
                    ForEach(Array(categories.enumerated()), id: \.element.name) { index, category in
                        let down = category.services.filter { !$0.online }
                        Button {
                            viewModel.selectedTab = .services
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(category.name)
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                    Text(down.isEmpty
                                         ? "\(category.services.count) sur \(category.services.count) en ligne"
                                         : "\(down.count) service\(down.count > 1 ? "s" : "") hors ligne")
                                        .font(.subheadline)
                                        .foregroundStyle(down.isEmpty ? Color.secondary : Color.red)
                                }
                                Spacer(minLength: 8)
                                HStack(spacing: 4) {
                                    ForEach(category.services.prefix(8)) { svc in
                                        StatusDotView(color: svc.online ? .green : .red)
                                    }
                                }
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 10)
                            .frame(minHeight: 44)
                            .overlay(alignment: .top) {
                                if index > 0 {
                                    Rectangle().fill(GroupedColors.separator).frame(height: 0.5)
                                }
                            }
                            .padding(.horizontal, 16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Invités (top 5 CPU) → fiche invité

    @ViewBuilder
    private var guestsSection: some View {
        let guests = (overview?.resources ?? [])
            .sorted { ($0.isRunning ? 1 : 0, $0.cpuPct) > ($1.isRunning ? 1 : 0, $1.cpuPct) }
            .prefix(5)
        if !guests.isEmpty {
            GroupedSection("Invités", trailing: {
                Button("Tout voir") { viewModel.selectedTab = .proxmox }
                    .font(.subheadline)
            }) {
                GroupedCard {
                    ForEach(Array(guests.enumerated()), id: \.element.id) { index, guest in
                        NavigationLink(value: GuestRoute(resource: guest)) {
                            GroupedRow(
                                systemImage: guest.type == .lxc ? "shippingbox.fill" : "desktopcomputer",
                                tint: guest.isRunning ? .accentColor : .gray,
                                title: guest.name,
                                subtitle: guest.isRunning
                                    ? "CPU \(FrenchFormat.number(guest.cpuPct)) % · \(ByteFormatters.formatBytes(guest.memUsedBytes))"
                                    : "Arrêté",
                                subtitleColor: guest.isRunning ? .secondary : .red,
                                showsSeparator: index > 0,
                                trailing: "#\(guest.vmid)"
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Activité

    private struct ActivityItem: Identifiable {
        let id: String
        let date: Date
        let color: Color
        let text: String
    }

    @ViewBuilder
    private var activitySection: some View {
        let resources = overview?.resources ?? []
        let incidentItems: [ActivityItem] = viewModel.incidents.prefix(6).flatMap { incident -> [ActivityItem] in
            var list: [ActivityItem] = []
            if let started = FrenchFormat.isoDate(incident.startedAt) {
                list.append(ActivityItem(id: "i-\(incident.id)", date: started,
                                         color: incident.severity == "critical" ? .red : .orange,
                                         text: "Incident : \(incident.serviceName)"))
            }
            if let resolved = FrenchFormat.isoDate(incident.resolvedAt) {
                list.append(ActivityItem(id: "r-\(incident.id)", date: resolved, color: .green,
                                         text: "Rétabli : \(incident.serviceName)"))
            }
            return list
        }
        let taskItems: [ActivityItem] = (viewModel.opsOverview?.pveTasks ?? []).prefix(10).map { task in
            let name = resources.first { "\($0.vmid)" == task.vmid }?.name
            let label = GuestTask.label(for: task.type)
            return ActivityItem(
                id: "t-\(task.id)",
                date: Date(timeIntervalSince1970: TimeInterval(task.starttime)),
                color: task.isSuccess ? (task.type.contains("dump") ? .green : .gray) : .red,
                text: name.map { "\(label) · \($0)" } ?? label
            )
        }
        let items = (incidentItems + taskItems).sorted { $0.date > $1.date }.prefix(5)
        if !items.isEmpty {
            GroupedSection("Activité") {
                GroupedCard {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: 12) {
                            StatusDotView(color: item.color, size: 10)
                            HStack {
                                Text(item.text)
                                    .font(.subheadline)
                                    .lineLimit(1)
                                Spacer(minLength: 8)
                                Text(FrenchFormat.clock(item.date))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 12)
                            .overlay(alignment: .top) {
                                if index > 0 {
                                    Rectangle().fill(GroupedColors.separator).frame(height: 0.5)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
            }
        }
    }
}
#endif
