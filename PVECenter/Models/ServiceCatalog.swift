import Foundation

// Fichier généré depuis pve-panel/frontend/src/lib/serviceCatalog.ts : garder les deux catalogues alignés.

/// Modèle d'application homelab prêt à l'emploi pour « Ajouter un service ».
public struct ServiceTemplate: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let category: String
    public let icon: String
    public let summary: String
    public let `protocol`: CustomServiceProtocol
    public var port: Int? = nil
    public var scheme: String = "http"
    public var healthPath: String = "/"
    public var expectedStatus: Int = 200
    public var jsonMetricPath: String = ""
    public var tokenHint: String = ""

    public var isURLBased: Bool { `protocol` == .httpRest || `protocol` == .jsonMetrics }

    /// URL d'ouverture et URL de sonde pour une adresse IP ou un nom d'hôte.
    public func urls(for address: String) -> (url: String, healthURL: String)? {
        var host = address.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["https://", "http://"] where host.lowercased().hasPrefix(prefix) {
            host.removeFirst(prefix.count)
        }
        if let slash = host.firstIndex(of: "/") { host = String(host[..<slash]) }
        guard !host.isEmpty, isURLBased else { return nil }
        let defaultPort = scheme == "https" ? 443 : 80
        let hasPort = host.range(of: ":[0-9]+$", options: .regularExpression) != nil
        let portSuffix = (!hasPort && port != nil && port != defaultPort) ? ":\(port!)" : ""
        let base = "\(scheme)://\(host)\(portSuffix)"
        return (base, base + healthPath)
    }

    /// Hôte nu (sans schéma, port ni chemin), pour les sondes TCP et ping.
    public static func bareHost(_ address: String) -> String {
        var host = address.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["https://", "http://"] where host.lowercased().hasPrefix(prefix) {
            host.removeFirst(prefix.count)
        }
        return String(host.split(whereSeparator: { $0 == "/" || $0 == ":" }).first ?? "")
    }
}

public enum ServiceCatalog {
    public static let categories: [String] = ["Médias", "Téléchargements", "Photos & fichiers", "Réseau & DNS", "Sécurité & accès", "Supervision", "Domotique", "Développement", "Bases de données", "Infrastructure", "Productivité & jeux"]

    public static let templates: [ServiceTemplate] = [
        ServiceTemplate(id: "jellyfin", name: "Jellyfin", category: "Médias", icon: "jellyfin", summary: "Serveur multimédia libre", protocol: .httpRest, port: 8096, scheme: "http", healthPath: "/health"),
        ServiceTemplate(id: "plex", name: "Plex", category: "Médias", icon: "plex", summary: "Serveur multimédia", protocol: .httpRest, port: 32400, scheme: "http", healthPath: "/identity"),
        ServiceTemplate(id: "emby", name: "Emby", category: "Médias", icon: "lucide:Film", summary: "Serveur multimédia", protocol: .httpRest, port: 8096, scheme: "http", healthPath: "/emby/System/Ping"),
        ServiceTemplate(id: "jellyseerr", name: "Jellyseerr", category: "Médias", icon: "jellyseerr", summary: "Demandes de films et séries", protocol: .jsonMetrics, port: 5055, scheme: "http", healthPath: "/api/v1/status", jsonMetricPath: "version=version"),
        ServiceTemplate(id: "overseerr", name: "Overseerr", category: "Médias", icon: "jellyseerr", summary: "Demandes de films et séries (Plex)", protocol: .jsonMetrics, port: 5055, scheme: "http", healthPath: "/api/v1/status", jsonMetricPath: "version=version"),
        ServiceTemplate(id: "stremio", name: "Stremio", category: "Médias", icon: "stremio", summary: "Serveur de streaming Stremio", protocol: .httpRest, port: 11470, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "navidrome", name: "Navidrome", category: "Médias", icon: "lucide:Play", summary: "Streaming musical", protocol: .httpRest, port: 4533, scheme: "http", healthPath: "/ping"),
        ServiceTemplate(id: "audiobookshelf", name: "Audiobookshelf", category: "Médias", icon: "lucide:Tv", summary: "Livres audio et podcasts", protocol: .httpRest, port: 13378, scheme: "http", healthPath: "/healthcheck"),
        ServiceTemplate(id: "kavita", name: "Kavita", category: "Médias", icon: "lucide:LayoutGrid", summary: "Bibliothèque de livres et mangas", protocol: .httpRest, port: 5000, scheme: "http", healthPath: "/api/health"),
        ServiceTemplate(id: "tautulli", name: "Tautulli", category: "Médias", icon: "lucide:Activity", summary: "Statistiques Plex", protocol: .httpRest, port: 8181, scheme: "http", healthPath: "/status"),
        ServiceTemplate(id: "radarr", name: "Radarr", category: "Téléchargements", icon: "radarr", summary: "Gestion des films", protocol: .jsonMetrics, port: 7878, scheme: "http", healthPath: "/ping", jsonMetricPath: "status=status", tokenHint: "Clé API : Paramètres › Général › Sécurité (en-tête X-Api-Key)."),
        ServiceTemplate(id: "sonarr", name: "Sonarr", category: "Téléchargements", icon: "sonarr", summary: "Gestion des séries", protocol: .jsonMetrics, port: 8989, scheme: "http", healthPath: "/ping", jsonMetricPath: "status=status", tokenHint: "Clé API : Paramètres › Général › Sécurité (en-tête X-Api-Key)."),
        ServiceTemplate(id: "lidarr", name: "Lidarr", category: "Téléchargements", icon: "lucide:Download", summary: "Gestion de la musique", protocol: .jsonMetrics, port: 8686, scheme: "http", healthPath: "/ping", jsonMetricPath: "status=status", tokenHint: "Clé API : Paramètres › Général › Sécurité (en-tête X-Api-Key)."),
        ServiceTemplate(id: "readarr", name: "Readarr", category: "Téléchargements", icon: "lucide:Download", summary: "Gestion des livres", protocol: .jsonMetrics, port: 8787, scheme: "http", healthPath: "/ping", jsonMetricPath: "status=status", tokenHint: "Clé API : Paramètres › Général › Sécurité (en-tête X-Api-Key)."),
        ServiceTemplate(id: "prowlarr", name: "Prowlarr", category: "Téléchargements", icon: "prowlarr", summary: "Gestion des indexeurs", protocol: .jsonMetrics, port: 9696, scheme: "http", healthPath: "/ping", jsonMetricPath: "status=status", tokenHint: "Clé API : Paramètres › Général › Sécurité (en-tête X-Api-Key)."),
        ServiceTemplate(id: "bazarr", name: "Bazarr", category: "Téléchargements", icon: "lucide:Search", summary: "Sous-titres automatiques", protocol: .httpRest, port: 6767, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "qbittorrent", name: "qBittorrent", category: "Téléchargements", icon: "qbittorrent", summary: "Client BitTorrent", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "transmission", name: "Transmission", category: "Téléchargements", icon: "lucide:Download", summary: "Client BitTorrent", protocol: .httpRest, port: 9091, scheme: "http", healthPath: "/transmission/web/"),
        ServiceTemplate(id: "sabnzbd", name: "SABnzbd", category: "Téléchargements", icon: "lucide:Download", summary: "Client Usenet", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "nzbget", name: "NZBGet", category: "Téléchargements", icon: "lucide:Download", summary: "Client Usenet", protocol: .httpRest, port: 6789, scheme: "http", healthPath: "/", expectedStatus: 401),
        ServiceTemplate(id: "immich", name: "Immich", category: "Photos & fichiers", icon: "immich", summary: "Photos et vidéos", protocol: .jsonMetrics, port: 2283, scheme: "http", healthPath: "/api/server/ping", jsonMetricPath: "res=res"),
        ServiceTemplate(id: "nextcloud", name: "Nextcloud", category: "Photos & fichiers", icon: "nextcloud", summary: "Cloud personnel", protocol: .jsonMetrics, port: 80, scheme: "http", healthPath: "/status.php", jsonMetricPath: "version=versionstring,maintenance=maintenance"),
        ServiceTemplate(id: "photoprism", name: "PhotoPrism", category: "Photos & fichiers", icon: "lucide:Sparkles", summary: "Galerie photo avec IA", protocol: .jsonMetrics, port: 2342, scheme: "http", healthPath: "/api/v1/status", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "paperless", name: "Paperless-ngx", category: "Photos & fichiers", icon: "lucide:HardDrive", summary: "Gestion documentaire", protocol: .httpRest, port: 8000, scheme: "http", healthPath: "/accounts/login/"),
        ServiceTemplate(id: "syncthing", name: "Syncthing", category: "Photos & fichiers", icon: "lucide:Cloud", summary: "Synchronisation de fichiers", protocol: .jsonMetrics, port: 8384, scheme: "http", healthPath: "/rest/noauth/health", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "filebrowser", name: "File Browser", category: "Photos & fichiers", icon: "lucide:HardDrive", summary: "Explorateur de fichiers web", protocol: .jsonMetrics, port: 8080, scheme: "http", healthPath: "/health", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "seafile", name: "Seafile", category: "Photos & fichiers", icon: "lucide:Cloud", summary: "Synchronisation de fichiers", protocol: .httpRest, port: 8000, scheme: "http", healthPath: "/api2/ping/"),
        ServiceTemplate(id: "adguard", name: "AdGuard Home", category: "Réseau & DNS", icon: "adguard", summary: "Blocage DNS des publicités", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "pihole", name: "Pi-hole", category: "Réseau & DNS", icon: "pihole", summary: "Blocage DNS des publicités", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/admin/"),
        ServiceTemplate(id: "npm", name: "Nginx Proxy Manager", category: "Réseau & DNS", icon: "npm", summary: "Reverse proxy et certificats", protocol: .httpRest, port: 81, scheme: "http", healthPath: "/api/"),
        ServiceTemplate(id: "traefik", name: "Traefik", category: "Réseau & DNS", icon: "traefik", summary: "Reverse proxy (point /ping activé)", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/ping"),
        ServiceTemplate(id: "zoraxy", name: "Zoraxy", category: "Réseau & DNS", icon: "zoraxy", summary: "Reverse proxy", protocol: .httpRest, port: 8000, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "wg-easy", name: "WireGuard (wg-easy)", category: "Réseau & DNS", icon: "lucide:Shield", summary: "VPN WireGuard", protocol: .httpRest, port: 51821, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "technitium", name: "Technitium DNS", category: "Réseau & DNS", icon: "lucide:Globe", summary: "Serveur DNS", protocol: .httpRest, port: 5380, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "unbound", name: "Unbound", category: "Réseau & DNS", icon: "lucide:Globe", summary: "Résolveur DNS récursif", protocol: .tcpPort, port: 53),
        ServiceTemplate(id: "unifi", name: "UniFi Network", category: "Réseau & DNS", icon: "lucide:Wifi", summary: "Contrôleur Wi-Fi Ubiquiti", protocol: .httpRest, port: 8443, scheme: "https", healthPath: "/status"),
        ServiceTemplate(id: "opnsense", name: "OPNsense / pfSense", category: "Réseau & DNS", icon: "lucide:Router", summary: "Pare-feu", protocol: .httpRest, port: 443, scheme: "https", healthPath: "/"),
        ServiceTemplate(id: "freebox", name: "Freebox OS", category: "Réseau & DNS", icon: "freebox", summary: "Box Free", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "vaultwarden", name: "Vaultwarden", category: "Sécurité & accès", icon: "vaultwarden", summary: "Gestionnaire de mots de passe", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/alive"),
        ServiceTemplate(id: "authentik", name: "Authentik", category: "Sécurité & accès", icon: "authentik", summary: "Fournisseur d’identité (SSO)", protocol: .httpRest, port: 9000, scheme: "http", healthPath: "/-/health/live/", expectedStatus: 204),
        ServiceTemplate(id: "authelia", name: "Authelia", category: "Sécurité & accès", icon: "lucide:Lock", summary: "Authentification et 2FA", protocol: .jsonMetrics, port: 9091, scheme: "http", healthPath: "/api/health", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "keycloak", name: "Keycloak", category: "Sécurité & accès", icon: "lucide:Lock", summary: "Gestion des identités", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "crowdsec", name: "CrowdSec", category: "Sécurité & accès", icon: "lucide:Shield", summary: "Détection d’intrusions (LAPI)", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/health"),
        ServiceTemplate(id: "uptime-kuma", name: "Uptime Kuma", category: "Supervision", icon: "uptime-kuma", summary: "Supervision de disponibilité", protocol: .httpRest, port: 3001, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "grafana", name: "Grafana", category: "Supervision", icon: "grafana", summary: "Tableaux de bord", protocol: .jsonMetrics, port: 3000, scheme: "http", healthPath: "/api/health", jsonMetricPath: "database=database,version=version"),
        ServiceTemplate(id: "prometheus", name: "Prometheus", category: "Supervision", icon: "lucide:Activity", summary: "Base de métriques", protocol: .httpRest, port: 9090, scheme: "http", healthPath: "/-/healthy"),
        ServiceTemplate(id: "netdata", name: "Netdata", category: "Supervision", icon: "lucide:Activity", summary: "Métriques temps réel", protocol: .jsonMetrics, port: 19999, scheme: "http", healthPath: "/api/v1/info", jsonMetricPath: "version=version"),
        ServiceTemplate(id: "portainer", name: "Portainer", category: "Supervision", icon: "portainer", summary: "Gestion Docker", protocol: .jsonMetrics, port: 9443, scheme: "https", healthPath: "/api/system/status", jsonMetricPath: "version=Version"),
        ServiceTemplate(id: "dozzle", name: "Dozzle", category: "Supervision", icon: "docker", summary: "Logs Docker en direct", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/healthcheck"),
        ServiceTemplate(id: "glances", name: "Glances", category: "Supervision", icon: "lucide:Cpu", summary: "Monitoring système", protocol: .httpRest, port: 61208, scheme: "http", healthPath: "/api/4/status"),
        ServiceTemplate(id: "homepage", name: "Homepage", category: "Supervision", icon: "homepage", summary: "Page d’accueil homelab", protocol: .httpRest, port: 3000, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "homarr", name: "Homarr", category: "Supervision", icon: "lucide:LayoutGrid", summary: "Page d’accueil homelab", protocol: .httpRest, port: 7575, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "home-assistant", name: "Home Assistant", category: "Domotique", icon: "home-assistant", summary: "Domotique", protocol: .httpRest, port: 8123, scheme: "http", healthPath: "/manifest.json"),
        ServiceTemplate(id: "node-red", name: "Node-RED", category: "Domotique", icon: "lucide:Webhook", summary: "Automatisations", protocol: .httpRest, port: 1880, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "zigbee2mqtt", name: "Zigbee2MQTT", category: "Domotique", icon: "lucide:Radar", summary: "Passerelle Zigbee", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "mosquitto", name: "Mosquitto (MQTT)", category: "Domotique", icon: "lucide:Radar", summary: "Broker MQTT", protocol: .tcpPort, port: 1883),
        ServiceTemplate(id: "esphome", name: "ESPHome", category: "Domotique", icon: "lucide:Cpu", summary: "Firmwares ESP32/ESP8266", protocol: .httpRest, port: 6052, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "frigate", name: "Frigate", category: "Domotique", icon: "lucide:Tv", summary: "Vidéosurveillance (NVR)", protocol: .jsonMetrics, port: 5000, scheme: "http", healthPath: "/api/stats", jsonMetricPath: "service.version"),
        ServiceTemplate(id: "gitea", name: "Gitea", category: "Développement", icon: "gitea", summary: "Forge Git", protocol: .httpRest, port: 3000, scheme: "http", healthPath: "/api/healthz"),
        ServiceTemplate(id: "forgejo", name: "Forgejo", category: "Développement", icon: "gitea", summary: "Forge Git", protocol: .httpRest, port: 3000, scheme: "http", healthPath: "/api/healthz"),
        ServiceTemplate(id: "gitlab", name: "GitLab", category: "Développement", icon: "lucide:Terminal", summary: "Forge Git et CI", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/-/health"),
        ServiceTemplate(id: "code-server", name: "code-server", category: "Développement", icon: "lucide:Terminal", summary: "VS Code dans le navigateur", protocol: .httpRest, port: 8443, scheme: "http", healthPath: "/healthz"),
        ServiceTemplate(id: "jenkins", name: "Jenkins", category: "Développement", icon: "lucide:Terminal", summary: "Intégration continue", protocol: .httpRest, port: 8080, scheme: "http", healthPath: "/login"),
        ServiceTemplate(id: "postgres", name: "PostgreSQL", category: "Bases de données", icon: "lucide:Database", summary: "Base de données SQL", protocol: .tcpPort, port: 5432),
        ServiceTemplate(id: "mariadb", name: "MariaDB / MySQL", category: "Bases de données", icon: "lucide:Database", summary: "Base de données SQL", protocol: .tcpPort, port: 3306),
        ServiceTemplate(id: "redis", name: "Redis", category: "Bases de données", icon: "lucide:Database", summary: "Cache clé-valeur", protocol: .tcpPort, port: 6379),
        ServiceTemplate(id: "mongodb", name: "MongoDB", category: "Bases de données", icon: "lucide:Database", summary: "Base de données NoSQL", protocol: .tcpPort, port: 27017),
        ServiceTemplate(id: "influxdb", name: "InfluxDB", category: "Bases de données", icon: "lucide:Database", summary: "Séries temporelles", protocol: .jsonMetrics, port: 8086, scheme: "http", healthPath: "/health", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "proxmox", name: "Proxmox VE", category: "Infrastructure", icon: "proxmox", summary: "Hyperviseur", protocol: .httpRest, port: 8006, scheme: "https", healthPath: "/"),
        ServiceTemplate(id: "pbs", name: "Proxmox Backup Server", category: "Infrastructure", icon: "proxmox", summary: "Sauvegardes Proxmox", protocol: .httpRest, port: 8007, scheme: "https", healthPath: "/"),
        ServiceTemplate(id: "truenas", name: "TrueNAS", category: "Infrastructure", icon: "lucide:HardDrive", summary: "NAS ZFS", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "synology", name: "Synology DSM", category: "Infrastructure", icon: "lucide:HardDrive", summary: "NAS Synology", protocol: .httpRest, port: 5000, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "unraid", name: "Unraid", category: "Infrastructure", icon: "lucide:HardDrive", summary: "NAS Unraid", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "ssh", name: "Serveur SSH", category: "Infrastructure", icon: "lucide:Terminal", summary: "Accès SSH", protocol: .tcpPort, port: 22),
        ServiceTemplate(id: "ping", name: "Machine (ping)", category: "Infrastructure", icon: "lucide:Server", summary: "Disponibilité réseau d’une machine", protocol: .icmpPing),
        ServiceTemplate(id: "heartbeat", name: "Tâche planifiée (heartbeat)", category: "Infrastructure", icon: "lucide:Webhook", summary: "Un script cron ou une sauvegarde qui signale qu’il a tourné", protocol: .webhookIngest),
        ServiceTemplate(id: "pelican", name: "Pelican Panel", category: "Productivité & jeux", icon: "pelican", summary: "Panneau de serveurs de jeux", protocol: .httpRest, port: 80, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "minecraft", name: "Serveur Minecraft", category: "Productivité & jeux", icon: "lucide:Gamepad2", summary: "Serveur de jeu", protocol: .tcpPort, port: 25565),
        ServiceTemplate(id: "mealie", name: "Mealie", category: "Productivité & jeux", icon: "lucide:LayoutGrid", summary: "Recettes de cuisine", protocol: .jsonMetrics, port: 9000, scheme: "http", healthPath: "/api/app/about", jsonMetricPath: "version=version"),
        ServiceTemplate(id: "stirling-pdf", name: "Stirling PDF", category: "Productivité & jeux", icon: "lucide:LayoutGrid", summary: "Outils PDF", protocol: .jsonMetrics, port: 8080, scheme: "http", healthPath: "/api/v1/info/status", jsonMetricPath: "status=status"),
        ServiceTemplate(id: "actual", name: "Actual Budget", category: "Productivité & jeux", icon: "lucide:LayoutGrid", summary: "Budget personnel", protocol: .httpRest, port: 5006, scheme: "http", healthPath: "/"),
        ServiceTemplate(id: "vikunja", name: "Vikunja", category: "Productivité & jeux", icon: "lucide:LayoutGrid", summary: "Listes de tâches", protocol: .jsonMetrics, port: 3456, scheme: "http", healthPath: "/api/v1/info", jsonMetricPath: "version=version"),
    ]

    public static func search(_ query: String, category: String?) -> [ServiceTemplate] {
        let q = query.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            .trimmingCharacters(in: .whitespaces)
        return templates.filter { template in
            if let category, template.category != category { return false }
            guard !q.isEmpty else { return true }
            let haystack = "\(template.name) \(template.summary) \(template.category) \(template.id)"
                .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
            return haystack.contains(q)
        }
    }
}
