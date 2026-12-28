import Foundation

// swiftc -parse-as-library tests/CheckEstatisticas.swift Sources/Pulse/Estatisticas.swift -o /tmp/check-estatisticas && /tmp/check-estatisticas
@main struct CheckEstatisticas {
    static func main() throws {
        let calendario = Calendar(identifier: .gregorian)
        let hoje = calendario.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 0, minute: 5))!
        func ha(_ dias: Int) -> Date { calendario.date(byAdding: .day, value: -dias, to: hoje)! }

        var uso = Estatisticas()
        uso.registrar(texto: "um dois  três\nquatro", segundos: 3, app: "Notas", em: hoje)
        uso.registrar(texto: Array(repeating: "a", count: 76).joined(separator: " "), segundos: 27, app: "Mail", em: ha(6))
        uso.registrar(texto: "fora da semana", segundos: 60, app: "Notas", em: ha(7))

        let dia = uso.resumo(ultimos: 1, ate: hoje)
        precondition(dia.total == DiaDeUso(palavras: 4, segundos: 3, ditados: 1, apps: ["Notas": 1]))

        let semana = uso.resumo(ultimos: 7, ate: hoje)
        precondition(semana.total.palavras == 80 && semana.total.ditados == 2)
        precondition(semana.minutosEconomizados == 1.5 && semana.palavrasPorMinuto == 160)

        let tudo = uso.resumo(ultimos: nil, ate: hoje)
        precondition(tudo.total.ditados == 3)
        precondition(tudo.appsMaisUsados.map(\.nome) == ["Notas", "Mail"])
        precondition(ResumoDeUso(total: DiaDeUso(palavras: 1, segundos: 600)).minutosEconomizados == 0)

        let serie = uso.porDia(ultimos: 7, ate: hoje)
        precondition(serie.count == 7 && serie.first!.resumo.total.ditados == 1 && serie[3].resumo.total.ditados == 0)

        let gravado = try JSONEncoder().encode(uso)
        let lido = try JSONDecoder().decode(Estatisticas.self, from: gravado)
        precondition(lido == uso)
        precondition(!String(decoding: gravado, as: UTF8.self).contains("semana"), "texto ditado não pode ir para o arquivo")
        print("Estatísticas ok")
    }
}
