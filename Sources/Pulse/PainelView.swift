import AppKit
import Charts
import SwiftUI

private extension Color {
    static let texto = Color(nsColor: PulsePalette.text)
    static let apoio = Color(nsColor: PulsePalette.secondary)
    static let destaque = Color(nsColor: PulsePalette.accent)
    static let superficie = Color(nsColor: PulsePalette.panel)
}

private let ptBR = Locale(identifier: "pt_BR")

private func duracao(_ minutos: Double) -> String {
    if minutos < 1 { return "\(Int((minutos * 60).rounded())) s" }
    let inteiros = Int(minutos.rounded())
    return inteiros < 60 ? "\(inteiros) min" : "\(inteiros / 60) h \(String(format: "%02d", inteiros % 60)) min"
}

private func contagem(_ n: Int, _ um: String, _ varios: String) -> String {
    "\(n.formatted(.number.locale(ptBR))) \(n == 1 ? um : varios)"
}

private enum Periodo: String, CaseIterable {
    case hoje = "Hoje", semana = "7 dias", tudo = "Tudo"
    var dias: Int? { self == .hoje ? 1 : self == .semana ? 7 : nil }
}

struct PainelView: View {
    let state: StateManager
    @State private var periodo = Periodo.semana
    @State private var agora = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            resumo
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 22)
            Divider()
            HistoricoView(state: state, agora: agora)
        }
        .foregroundStyle(Color.texto)
        .background(Color(nsColor: PulsePalette.background))
        .tint(.destaque)
        .environment(\.locale, ptBR)
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in agora = Date() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in agora = Date() }
    }

    private var resumo: some View {
        let uso = state.estatisticas.resumo(ultimos: periodo.dias, ate: agora)
        return VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(uso.total.ditados == 0 ? "Nenhum ditado" : duracao(uso.minutosEconomizados))
                        .font(.system(size: 48, weight: .semibold))
                    Spacer(minLength: 16)
                    Picker("Período", selection: $periodo) {
                        ForEach(Periodo.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
                Text(frase(uso))
                    .font(.system(size: 13)).foregroundStyle(Color.apoio)
                    .help("Conta de quem digita \(Int(ResumoDeUso.palavrasPorMinutoDigitando)) palavras por minuto.")
            }

            if !state.estatisticas.dias.isEmpty { detalhes(uso) }
        }
    }

    private func frase(_ uso: ResumoDeUso) -> String {
        if uso.total.ditados == 0 { return "Toque duas vezes em Option em qualquer app e fale." }
        return "a menos no teclado. Você falou \(duracao(uso.minutosFalando)); digitar levaria \(duracao(uso.minutosDigitando))."
    }

    private func detalhes(_ uso: ResumoDeUso) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(spacing: 0) {
                medida(uso.total.palavras.formatted(.number.locale(ptBR)), "palavras")
                medida(uso.palavrasPorMinuto.formatted(.number.precision(.fractionLength(0)).locale(ptBR)), "palavras por minuto")
                medida(uso.total.ditados.formatted(.number.locale(ptBR)), uso.total.ditados == 1 ? "ditado" : "ditados")
                medida(duracao(uso.minutosFalando), "de áudio")
            }

            HStack(alignment: .top, spacing: 32) {
                GraficoView(serie: state.estatisticas.porDia(ultimos: periodo == .tudo ? 30 : 7, ate: agora),
                            soHoje: periodo == .hoje)
                    .frame(maxWidth: .infinity)
                AppsView(apps: Array(uso.appsMaisUsados.prefix(5)))
                    .frame(width: 220)
            }
            .frame(height: 172)
        }
    }

    private func medida(_ valor: String, _ nome: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(valor).font(.system(size: 20, weight: .semibold))
            Text(nome).font(.system(size: 12)).foregroundStyle(Color.apoio)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Gráfico

private struct GraficoView: View {
    let serie: [(data: Date, resumo: ResumoDeUso)]
    let soHoje: Bool
    @State private var apontado: Date?

    private var mostraValores: Bool { serie.count <= 7 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Tempo economizado por dia").font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(legenda).font(.system(size: 12)).foregroundStyle(Color.apoio)
            }
            Chart(serie, id: \.data) { item in
                let minutos = item.resumo.minutosEconomizados
                BarMark(x: .value("Dia", item.data, unit: .day),
                        y: .value("Minutos economizados", minutos),
                        width: mostraValores ? .fixed(24) : .ratio(0.7))
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                    .foregroundStyle(Color.destaque.opacity(aceso(item.data) ? 1 : 0.35))
                    .annotation(position: .top, spacing: 4) {
                        if mostraValores, item.resumo.total.ditados > 0 {
                            Text(duracao(minutos)).font(.system(size: 11)).foregroundStyle(Color.apoio)
                        }
                    }
                    .accessibilityLabel(item.data.formatted(.dateTime.weekday(.wide).day().month().locale(ptBR)))
                    .accessibilityValue("\(duracao(minutos)) economizados, \(contagem(item.resumo.total.ditados, "ditado", "ditados"))")
            }
            .chartYAxis(.hidden)
            .chartYScale(domain: 0...max(1, serie.map(\.resumo.minutosEconomizados).max() ?? 1) * 1.15)   // folga para o rótulo da maior barra
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: mostraValores ? 1 : 7)) { _ in
                    AxisValueLabel(format: mostraValores ? .dateTime.weekday(.abbreviated).locale(ptBR)
                                                         : .dateTime.day().month(.abbreviated).locale(ptBR),
                                   centered: mostraValores)
                        .font(.system(size: 11)).foregroundStyle(Color.apoio)
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle().fill(.clear).contentShape(Rectangle())
                        .onContinuousHover { fase in
                            guard case .active(let ponto) = fase, let area = proxy.plotFrame else { apontado = nil; return }
                            apontado = proxy.value(atX: ponto.x - geo[area].origin.x, as: Date.self)
                                .map { Calendar(identifier: .gregorian).startOfDay(for: $0) }
                        }
                }
            }
        }
    }

    private func aceso(_ data: Date) -> Bool {
        if let apontado { return data == apontado }
        return !soHoje || data == serie.last?.data
    }

    private var legenda: String {
        guard let item = serie.first(where: { $0.data == apontado }) else { return "últimos \(serie.count) dias" }
        let dia = item.data.formatted(.dateTime.day().month(.abbreviated).locale(ptBR))
        return "\(dia): \(duracao(item.resumo.minutosEconomizados)), \(contagem(item.resumo.total.ditados, "ditado", "ditados"))"
    }
}

// MARK: - Apps

private struct AppsView: View {
    let apps: [(nome: String, ditados: Int)]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Onde você mais ditou").font(.system(size: 13, weight: .semibold))
            if apps.isEmpty {
                Text("Nenhum app neste período.")
                    .font(.system(size: 12)).foregroundStyle(Color.apoio)
            }
            ForEach(apps, id: \.nome) { app in
                HStack(spacing: 8) {
                    IconeDoApp(nome: app.nome)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Text(app.nome).lineLimit(1)
                            Spacer()
                            Text("\(app.ditados)").monospacedDigit().foregroundStyle(Color.apoio)
                        }
                        .font(.system(size: 12))
                        GeometryReader { geo in
                            Capsule().fill(Color.destaque)
                                .frame(width: geo.size.width * CGFloat(app.ditados) / CGFloat(apps[0].ditados))
                        }
                        .frame(height: 3)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(app.nome): \(contagem(app.ditados, "ditado", "ditados"))")
            }
        }
    }
}

private struct IconeDoApp: View {
    let nome: String

    var body: some View {
        Group {
            if let icone = Self.icone(nome) {
                Image(nsImage: icone).resizable()
            } else {
                Image(systemName: "app.dashed").resizable().foregroundStyle(Color.apoio)
            }
        }
        .frame(width: 20, height: 20)
        .accessibilityHidden(true)
    }

    @MainActor private static var achados: [String: NSImage?] = [:]   // nil guardado = já procurou e não achou

    /// O histórico guarda só o nome do app, então o ícone sai do app aberto ou das pastas de aplicativos.
    @MainActor private static func icone(_ nome: String) -> NSImage? {
        if let achado = achados[nome] { return achado }
        let pastas = ["/Applications", "/System/Applications", "/System/Applications/Utilities", NSHomeDirectory() + "/Applications"]
        let icone = NSWorkspace.shared.runningApplications.first { $0.localizedName == nome }?.icon
            ?? pastas.map { "\($0)/\(nome).app" }.first { FileManager.default.fileExists(atPath: $0) }
                .map { NSWorkspace.shared.icon(forFile: $0) }
        achados.updateValue(icone, forKey: nome)
        return icone
    }
}

// MARK: - Histórico

private struct HistoricoView: View {
    let state: StateManager
    let agora: Date
    @State private var busca = ""
    @State private var selecionado: UUID?
    @State private var copiado: UUID?
    @State private var confirmaApagar = false
    @FocusState private var listaFocada: Bool

    private var encontrados: [TranscriptionEntry] {
        let termo = busca.trimmingCharacters(in: .whitespaces)
        guard !termo.isEmpty else { return state.history }
        return state.history.filter { $0.text.localizedStandardContains(termo) || $0.app.localizedStandardContains(termo) }
    }

    private var porDia: [(dia: Date, itens: [TranscriptionEntry])] {
        Dictionary(grouping: encontrados) { Calendar.current.startOfDay(for: $0.date) }
            .map { (dia: $0.key, itens: $0.value) }
            .sorted { $0.dia > $1.dia }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Ditados recentes").font(.system(size: 13, weight: .semibold))
                Spacer()
                TextField("Buscar", text: $busca, prompt: Text("Buscar no texto ou no app"))
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 8)

            lista.frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()
            HStack {
                Text("Os textos somem em 72 horas. Os números ficam, só neste Mac.")
                    .font(.system(size: 12)).foregroundStyle(Color.apoio)
                Spacer()
                Button("Apagar…") { confirmaApagar = true }
                    .disabled(state.history.isEmpty && state.estatisticas.dias.isEmpty)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
        }
        .confirmationDialog("Apagar o que está guardado neste Mac?", isPresented: $confirmaApagar) {
            Button("Apagar textos", role: .destructive) { state.clearHistory() }
            Button("Apagar textos e números", role: .destructive) { state.clearHistory(); state.zerarEstatisticas() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("São \(contagem(state.history.count, "texto", "textos")) e os totais de uso. Não dá para desfazer.")
        }
    }

    @ViewBuilder private var lista: some View {
        if state.history.isEmpty {
            ContentUnavailableView("Nenhum texto guardado", systemImage: "waveform",
                                   description: Text("O que você ditar aparece aqui por 72 horas."))
        } else if encontrados.isEmpty {
            ContentUnavailableView("Nada com “\(busca)”", systemImage: "magnifyingglass",
                                   description: Text("Tente outra palavra ou o nome do app."))
        } else {
            List(selection: $selecionado) {
                ForEach(porDia, id: \.dia) { grupo in
                    Section {
                        ForEach(grupo.itens) { item in
                            LinhaView(item: item, aberta: selecionado == item.id, copiada: copiado == item.id) { copiar(item.id) }
                                .listRowSeparator(.hidden)
                        }
                    } header: {
                        Text(nomeDoDia(grupo.dia)).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.apoio)
                    }
                    .listSectionSeparator(.hidden)
                }
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, 8)
            .contextMenu(forSelectionType: UUID.self) { ids in
                if let id = ids.first {
                    Button("Copiar") { copiar(id) }
                    Button("Apagar", role: .destructive) { state.apagar(id) }
                }
            } primaryAction: { ids in
                if let id = ids.first { copiar(id) }
            }
            .focused($listaFocada)
            .onChange(of: selecionado) { listaFocada = true }   // sem o foco, setas e ⌘C não chegam na lista
            .onCopyCommand {
                guard let item = state.history.first(where: { $0.id == selecionado }) else { return [] }
                return [NSItemProvider(object: item.text as NSString)]
            }
        }
    }

    private func nomeDoDia(_ dia: Date) -> String {
        let hoje = Calendar.current.startOfDay(for: agora)
        if dia == hoje { return "Hoje" }
        if dia == Calendar.current.date(byAdding: .day, value: -1, to: hoje) { return "Ontem" }
        return dia.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(ptBR)).capitalizedFirst
    }

    private func copiar(_ id: UUID) {
        guard let item = state.history.first(where: { $0.id == id }) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.text, forType: .string)
        copiado = id
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if copiado == id { copiado = nil }
        }
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

private struct LinhaView: View {
    let item: TranscriptionEntry
    let aberta: Bool
    let copiada: Bool
    let copiar: () -> Void
    @State private var sobre = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            IconeDoApp(nome: item.app)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.text).font(.system(size: 13)).lineLimit(aberta ? nil : 2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detalhe).font(.system(size: 11)).foregroundStyle(aberta ? Color.texto : Color.apoio)
            }
            Spacer(minLength: 8)
            Button(action: copiar) {
                Label(copiada ? "Copiado" : "Copiar", systemImage: copiada ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .opacity(sobre || aberta || copiada ? 1 : 0)
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onHover { sobre = $0 }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Copiar", copiar)
    }

    private var detalhe: String {
        let hora = item.date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(ptBR))
        return [hora, item.app, duracao(item.durationSeconds / 60)].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}
