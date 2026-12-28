import Foundation

/// Totais de um dia. Nunca guarda o texto ditado: o texto some em 72 h, estes números ficam.
struct DiaDeUso: Codable, Equatable {
    var palavras = 0
    var segundos = 0.0
    var ditados = 0
    var apps: [String: Int] = [:]
}

struct ResumoDeUso {
    /// Ritmo médio de quem digita, base da comparação do painel.
    static let palavrasPorMinutoDigitando = 40.0

    var total = DiaDeUso()

    var minutosFalando: Double { total.segundos / 60 }
    var minutosDigitando: Double { Double(total.palavras) / Self.palavrasPorMinutoDigitando }
    var minutosEconomizados: Double { max(0, minutosDigitando - minutosFalando) }
    var palavrasPorMinuto: Double { minutosFalando > 0 ? Double(total.palavras) / minutosFalando : 0 }
    var appsMaisUsados: [(nome: String, ditados: Int)] {
        total.apps.map { (nome: $0.key, ditados: $0.value) }.sorted { a, b in
            if a.ditados != b.ditados { return a.ditados > b.ditados }
            return a.nome.localizedCaseInsensitiveCompare(b.nome) == .orderedAscending
        }
    }
}

struct Estatisticas: Codable, Equatable {
    /// Chave "aaaa-mm-dd" no fuso do Mac.
    private(set) var dias: [String: DiaDeUso] = [:]

    static func chave(_ data: Date, _ calendario: Calendar = .init(identifier: .gregorian)) -> String {
        let c = calendario.dateComponents([.year, .month, .day], from: data)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    mutating func registrar(texto: String, segundos: Double, app: String, em data: Date) {
        var dia = dias[Self.chave(data)] ?? DiaDeUso()
        dia.palavras += texto.split(whereSeparator: \.isWhitespace).count
        dia.segundos += segundos
        dia.ditados += 1
        if !app.isEmpty { dia.apps[app, default: 0] += 1 }
        dias[Self.chave(data)] = dia
    }

    /// Um item por dia, do mais antigo até `ate`, inclusive os dias sem ditado.
    func porDia(ultimos quantidade: Int, ate: Date) -> [(data: Date, resumo: ResumoDeUso)] {
        let calendario = Calendar(identifier: .gregorian)
        let hoje = calendario.startOfDay(for: ate)
        return (0..<quantidade).reversed().compactMap { atras in
            guard let data = calendario.date(byAdding: .day, value: -atras, to: hoje) else { return nil }
            return (data, ResumoDeUso(total: dias[Self.chave(data)] ?? DiaDeUso()))
        }
    }

    /// `ultimos` nil soma tudo.
    func resumo(ultimos quantidade: Int?, ate: Date) -> ResumoDeUso {
        let escolhidos = quantidade.map { porDia(ultimos: $0, ate: ate).map(\.resumo.total) } ?? Array(dias.values)
        return ResumoDeUso(total: escolhidos.reduce(into: DiaDeUso()) { soma, dia in
            soma.palavras += dia.palavras
            soma.segundos += dia.segundos
            soma.ditados += dia.ditados
            soma.apps.merge(dia.apps, uniquingKeysWith: +)
        })
    }
}
