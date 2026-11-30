import Foundation

// MARK: - Historique RRD (GET /api/pve/rrd)

public enum RRDTimeframe: String, Codable, Sendable, CaseIterable, Identifiable {
    case hour
    case day
    case week
    case month
    case year

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .hour: "1 h"
        case .day: "24 h"
        case .week: "7 j"
        case .month: "30 j"
        case .year: "1 an"
        }
    }

    /// Périodes proposées dans l'interface (l'année reste disponible côté API).
    public static var pickerCases: [RRDTimeframe] { [.hour, .day, .week, .month] }
}

public struct RRDPoint: Codable, Sendable, Equatable, Identifiable {
    public var id: Int { t }
    public let t: Int
    public let cpuPct: Double?
    public let memUsedBytes: Int64?
    public let memTotalBytes: Int64?
    public let memPct: Double?
    public let netinBps: Double?
    public let netoutBps: Double?
    public let diskreadBps: Double?
    public let diskwriteBps: Double?

    public var date: Date { Date(timeIntervalSince1970: TimeInterval(t)) }

    public init(
        t: Int,
        cpuPct: Double?,
        memUsedBytes: Int64?,
        memTotalBytes: Int64?,
        memPct: Double?,
        netinBps: Double?,
        netoutBps: Double?,
        diskreadBps: Double?,
        diskwriteBps: Double?
    ) {
        self.t = t
        self.cpuPct = cpuPct
        self.memUsedBytes = memUsedBytes
        self.memTotalBytes = memTotalBytes
        self.memPct = memPct
        self.netinBps = netinBps
        self.netoutBps = netoutBps
        self.diskreadBps = diskreadBps
        self.diskwriteBps = diskwriteBps
    }
}

public struct NodeRRDResponse: Codable, Sendable, Equatable {
    public let node: String
    public let nodes: [String]
    public let timeframe: RRDTimeframe
    public let points: [RRDPoint]

    public init(node: String, nodes: [String], timeframe: RRDTimeframe, points: [RRDPoint]) {
        self.node = node
        self.nodes = nodes
        self.timeframe = timeframe
        self.points = points
    }
}

// MARK: - Fiche invité (GET /api/pve/{type}/{vmid}/detail)

public struct GuestSummaryRow: Codable, Sendable, Equatable, Hashable, Identifiable {
    public var id: String { "\(label)|\(value)" }
    public let label: String
    public let value: String
    public let mono: Bool

    public init(label: String, value: String, mono: Bool = false) {
        self.label = label
        self.value = value
        self.mono = mono
    }
}

public struct GuestNetwork: Codable, Sendable, Equatable, Hashable {
    public let name: String
    public let bridge: String
    public let vlan: String
    public let ip: String
    public let firewall: String
}

public struct GuestConfigSummary: Codable, Sendable, Equatable {
    public let osType: String
    public let osLabel: String
    public let cores: Int
    public let memoryMb: Int
    public let swapMb: Int
    public let rootStorage: String
    public let rootSize: String
    public let mounts: [String]
    public let networks: [GuestNetwork]
    public let primaryIp: String
    public let devices: [String]
    public let onboot: Bool
    public let startupOrder: String
    public let protection: Bool
    public let description: String
    public let summary: [GuestSummaryRow]
}

public struct GuestSnapshot: Codable, Sendable, Equatable, Identifiable {
    public var id: String { name }
    public let name: String
    public let description: String
    public let snaptime: Int?
    public let vmstate: Bool
    public let parent: String

    public var date: Date? {
        snaptime.map { Date(timeIntervalSince1970: TimeInterval($0)) }
    }
}

public struct GuestBackup: Codable, Sendable, Equatable, Identifiable {
    public var id: String { volid }
    public let volid: String
    public let storage: String
    public let ctime: Int
    public let sizeBytes: Int64
    public let notes: String
    public let protected: Bool
    public let verified: Bool?

    public var date: Date { Date(timeIntervalSince1970: TimeInterval(ctime)) }
}

public struct GuestTask: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(upid)-\(starttime)" }
    public let upid: String
    public let type: String
    public let status: String
    public let user: String
    public let starttime: Int
    public let endtime: Int
    public let durationSec: Int?

    public var isRunning: Bool { status.lowercased() == "running" }
    public var isOK: Bool { status.isEmpty || status.uppercased() == "OK" || status.uppercased().hasPrefix("WARNINGS") }
    public var date: Date { Date(timeIntervalSince1970: TimeInterval(starttime)) }
    public var label: String { GuestTask.label(for: type) }

    public static func label(for type: String) -> String {
        switch type {
        case "vzstart", "qmstart": "Démarrage"
        case "vzstop", "qmstop": "Arrêt forcé"
        case "vzshutdown", "qmshutdown": "Arrêt"
        case "vzreboot", "qmreboot": "Redémarrage"
        case "qmreset": "Réinitialisation"
        case "vzdump": "Sauvegarde vzdump"
        case "vzsnapshot", "qmsnapshot": "Snapshot"
        case "vzrollback", "qmrollback": "Restauration de snapshot"
        case "vzdelsnapshot", "qmdelsnapshot": "Suppression de snapshot"
        case "vzcreate", "qmcreate": "Création"
        case "vzmigrate", "qmigrate": "Migration"
        case "aptupdate": "Mise à jour APT"
        case "vncproxy", "vncshell", "termproxy": "Console"
        default: type
        }
    }

    /// Événements affichés comme repères verticaux sur les graphiques.
    public var isLifecycleMarker: Bool {
        ["start", "stop", "shutdown", "reboot", "reset", "rollback"].contains { type.hasSuffix($0) }
    }
}

public struct GuestRRD: Codable, Sendable, Equatable {
    public let timeframe: RRDTimeframe
    public let points: [RRDPoint]
}

public struct GuestDetail: Codable, Sendable, Equatable {
    public let vmid: Int
    public let type: PveResourceType
    public let node: String
    public let name: String
    public let status: String
    public let cpuPct: Double
    public let cpus: Int
    public let memUsedBytes: Int64
    public let memTotalBytes: Int64
    public let memPct: Double
    public let diskUsedBytes: Int64
    public let diskTotalBytes: Int64
    public let netinBytes: Int64
    public let netoutBytes: Int64
    public let uptimeSeconds: Int
    public let uptimeHuman: String
    public let tags: [String]
    public let isSelf: Bool
    public let config: GuestConfigSummary
    public let rrd: GuestRRD
    public let snapshots: [GuestSnapshot]
    public let backups: [GuestBackup]
    public let backupStorages: [String]
    public let tasks: [GuestTask]
    public let consoleUrl: String

    public var isRunning: Bool { status == "running" }
}

public struct SnapshotCreateRequest: Codable, Sendable {
    public let name: String
    public let description: String
    public let vmstate: Bool

    public init(name: String, description: String = "", vmstate: Bool = false) {
        self.name = name
        self.description = description
        self.vmstate = vmstate
    }

    /// Même règle que le backend : commence par une lettre, 2 à 40 caractères.
    public static func isValidName(_ name: String) -> Bool {
        name.range(of: "^[A-Za-z][A-Za-z0-9_-]{1,39}$", options: .regularExpression) != nil
    }

    public static func defaultName(date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmm"
        return "snap-\(formatter.string(from: date))"
    }
}

public struct SnapshotActionResponse: Codable, Sendable {
    public let ok: Bool?
    public let snapshot: String?
}

/// Destination de navigation vers une fiche invité.
public struct GuestRoute: Hashable, Sendable, Identifiable {
    public var id: String { "\(node)-\(type.rawValue)-\(vmid)" }
    public let node: String
    public let type: PveResourceType
    public let vmid: Int
    public let name: String

    public init(node: String, type: PveResourceType, vmid: Int, name: String) {
        self.node = node
        self.type = type
        self.vmid = vmid
        self.name = name
    }

    public init(resource: PveResource) {
        self.init(node: resource.node ?? "", type: resource.type, vmid: resource.vmid, name: resource.name)
    }
}
