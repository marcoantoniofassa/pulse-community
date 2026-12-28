import Foundation

enum AppState {
    case idle
    case recording
    case transcribing
    case streaming  // Realtime chunk transcription
}

struct TranscriptionEntry: Codable, Identifiable {
    let id: UUID
    let text: String
    let date: Date
    let durationSeconds: Double
    let app: String

    init(text: String, duration: Double, app: String) {
        self.id = UUID()
        self.text = text
        self.date = Date()
        self.durationSeconds = duration
        self.app = app
    }
}

@Observable
final class StateManager {
    static let shared = StateManager()

    var state: AppState = .idle
    var levels: [Float] = Array(repeating: 0, count: 100)
    var transcribedText: String = ""
    var frontmostApp: String = ""
    var recordingStartTime: Date?
    var history: [TranscriptionEntry] = []
    private(set) var estatisticas = Estatisticas()

    private let historyFile: URL
    private let statsFile: URL
    private var statsIlegivel: URL { statsFile.deletingPathExtension().appendingPathExtension("ilegivel.json") }

    private init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDir = appSupport.appendingPathComponent("Pulse")
        try? FileManager.default.createDirectory(at: appDir, withIntermediateDirectories: true)
        historyFile = appDir.appendingPathComponent("history.json")
        statsFile = appDir.appendingPathComponent("stats.json")
        loadHistory()
        loadStats()
    }

    /// Push multiple levels at once (batch from audio thread)
    func pushLevels(_ newLevels: [Float]) {
        let count = newLevels.count
        if count >= 100 {
            levels = Array(newLevels.suffix(100))
        } else {
            levels.removeFirst(count)
            levels.append(contentsOf: newLevels)
        }
    }

    func pushLevel(_ level: Float) {
        levels.removeFirst()
        levels.append(level)
    }

    func resetLevels() {
        levels = Array(repeating: 0, count: 100)
    }

    /// Retention window: entries older than this are pruned on load and save.
    private static let retentionInterval: TimeInterval = 72 * 3600  // 72 hours

    func addEntry(text: String, app: String) {
        let duration = recordingStartTime.map { Date().timeIntervalSince($0) } ?? 0
        let entry = TranscriptionEntry(text: text, duration: duration, app: app)
        history.insert(entry, at: 0)
        estatisticas.registrar(texto: text, segundos: duration, app: app, em: entry.date)
        saveStats()
        pruneOldEntries()
        saveHistory()
    }

    /// Tira do disco o texto com mais de 72 h. Roda ao abrir o app e a cada hora.
    func apagarVencidos() {
        let antes = history.count
        pruneOldEntries()
        if history.count != antes { saveHistory() }
    }

    func apagar(_ id: UUID) {
        history.removeAll { $0.id == id }
        saveHistory()
    }

    private func pruneOldEntries() {
        let cutoff = Date().addingTimeInterval(-Self.retentionInterval)
        let before = history.count
        history.removeAll { $0.date < cutoff }
        let removed = before - history.count
        if removed > 0 {
            print("[StateManager] Pruned \(removed) entries older than 72h")
        }
    }

    private func loadHistory() {
        guard FileManager.default.fileExists(atPath: historyFile.path),
              let data = try? Data(contentsOf: historyFile),
              let entries = try? {
                  let decoder = JSONDecoder()
                  decoder.dateDecodingStrategy = .iso8601
                  return try decoder.decode([TranscriptionEntry].self, from: data)
              }()
        else { return }
        history = entries
        apagarVencidos()
        print("[StateManager] Loaded \(history.count) history entries")
    }

    private func saveHistory() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(history) else { return }
        try? data.write(to: historyFile)
    }

    func clearHistory() {
        history.removeAll()
        saveHistory()
    }

    func zerarEstatisticas() {
        estatisticas = Estatisticas()
        saveStats()
        try? FileManager.default.removeItem(at: statsIlegivel)
    }

    private func loadStats() {
        guard FileManager.default.fileExists(atPath: statsFile.path) else {
            // Primeira abertura desta versão: aproveita o que ainda está no histórico.
            for entry in history {
                estatisticas.registrar(texto: entry.text, segundos: entry.durationSeconds, app: entry.app, em: entry.date)
            }
            saveStats()
            return
        }
        do {
            estatisticas = try JSONDecoder().decode(Estatisticas.self, from: Data(contentsOf: statsFile))
        } catch {
            // Guarda o arquivo ilegível de lado para o próximo salvamento não apagar os totais.
            try? FileManager.default.removeItem(at: statsIlegivel)
            try? FileManager.default.moveItem(at: statsFile, to: statsIlegivel)
            print("[StateManager] stats.json ilegível, guardado como stats.ilegivel.json")
        }
    }

    private func saveStats() {
        do {
            try JSONEncoder().encode(estatisticas).write(to: statsFile, options: .atomic)
        } catch {
            print("[StateManager] Falha ao salvar stats.json: \((error as NSError).code)")
        }
    }
}
