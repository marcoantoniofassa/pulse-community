import Foundation

/// Exemplos editáveis de como um termo foi ouvido e de como deve ser escrito.
struct Glossario {
    struct Exemplo {
        let ouvido: String
        let correto: String
        let padrao: NSRegularExpression
        let origem: [String]
        let destino: [String]
        let grafia: String
        let pistas: [String]
    }

    let termos: [String]
    let exemplos: [Exemplo]
    let prioritarios: [String]

    init(linhas: [String]) {
        var termos = [String]()
        var exemplos = [Exemplo]()
        var prioritarios = [String]()
        for linha in linhas {
            let lados = linha.components(separatedBy: "=>").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard let primeiro = lados.first, !primeiro.isEmpty, !primeiro.hasPrefix("#") else { continue }
            if lados.count == 1 {
                if primeiro.hasPrefix("+ ") {
                    let termo = String(primeiro.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                    if !termo.isEmpty { termos.append(termo); prioritarios.append(termo) }
                } else { termos.append(primeiro) }
                continue
            }
            guard lados.count == 2, !lados[1].isEmpty else { continue }
            let certo = lados[1]
            let palavras = primeiro.split(whereSeparator: { $0.isWhitespace }).map { NSRegularExpression.escapedPattern(for: String($0)) }
            let expressao = #"(?<![\p{L}\p{M}\p{N}_])"# + palavras.joined(separator: #"\s+"#) + #"(?![\p{L}\p{M}\p{N}_])"#
            guard let padrao = try? NSRegularExpression(pattern: expressao, options: .caseInsensitive) else { continue }
            let a = Self.tokens(primeiro), b = Self.tokens(certo)
            var prefixo = 0, sufixo = 0
            while prefixo < min(a.count,b.count), a[prefixo] == b[prefixo] { prefixo += 1 }
            while sufixo < min(a.count,b.count) - prefixo, a[a.count-1-sufixo] == b[b.count-1-sufixo] { sufixo += 1 }
            let partes = Self.tokenizador.matches(in: certo, range: NSRange(certo.startIndex..., in: certo))
            let alteradas = partes[prefixo..<b.count-sufixo]
            let grafia: String
            if let primeiro = alteradas.first, let ultimo = alteradas.last {
                grafia = (certo as NSString).substring(with: NSUnionRange(primeiro.range, ultimo.range))
            } else { grafia = "" }
            exemplos.append(Exemplo(ouvido: primeiro, correto: certo, padrao: padrao,
                origem: Array(a[prefixo..<a.count-sufixo]), destino: Array(b[prefixo..<b.count-sufixo]), grafia: grafia,
                pistas: (Array(b.prefix(prefixo)) + Array(b.suffix(sufixo))).filter { $0.count > 3 }))
            termos.append(certo)
        }
        var vistos = Set<String>()
        self.termos = termos.filter { vistos.insert($0.lowercased()).inserted }
        self.prioritarios = prioritarios
        self.exemplos = exemplos.sorted { $0.ouvido.count > $1.ouvido.count }
    }

    /// Primeiro normaliza nomes como "Git Hub". Depois aplica o exemplo da frase.
    /// Cada grupo passa uma única vez para impedir ciclos nas regras do usuário.
    func corrigir(_ texto: String) -> String {
        let normalizado = aplicar(exemplos.filter { !$0.correto.contains(where: { $0.isWhitespace }) }, em: texto)
        return aplicar(exemplos.filter { $0.correto.contains(where: { $0.isWhitespace }) }, em: normalizado)
    }

    private func aplicar(_ regras: [Exemplo], em texto: String) -> String {
        let ns = texto as NSString
        let total = NSRange(location: 0, length: ns.length)
        var trocas = [(NSRange, String)]()
        for exemplo in regras {
            for match in exemplo.padrao.matches(in: texto, range: total) {
                if trocas.allSatisfy({ NSIntersectionRange($0.0, match.range).length == 0 }) {
                    trocas.append((match.range, exemplo.correto))
                }
            }
        }
        let resultado = NSMutableString(string: texto)
        for (range, termo) in trocas.sorted(by: { $0.0.location > $1.0.location }) {
            resultado.replaceCharacters(in: range, with: termo)
        }
        return String(resultado)
    }

    /// Só sugere a grafia de termos pertinentes à prévia, para não induzir jargão em toda frase.
    func dica(para previa: String) -> String {
        let mencoes = Set(Self.tokens(corrigir(previa)))
        let relevantes = termos.filter { termo in
            let partes = Self.tokens(termo)
            return !partes.isEmpty && partes.allSatisfy(mencoes.contains) && termo.count > 2
        }
        var unicos = Set<String>()
        let termos = (prioritarios + relevantes).filter { unicos.insert($0.lowercased()).inserted }
        return String(termos.prefix(12).joined(separator: ", ").prefix(240))
    }

    static func tokens(_ texto: String) -> [String] {
        // Preserve números, símbolos e separadores numéricos mesmo na revisão por IA.
        let r = NSRange(texto.startIndex..., in: texto)
        return tokenizador.matches(in: texto, range: r).map { (texto as NSString).substring(with: $0.range).lowercased() }
    }
    private static let tokenizador = try! NSRegularExpression(pattern: #"[\p{L}\p{M}\p{N}]+|[^\s\p{L}\p{M}\p{N}.,!?;:]|[.,:](?=\p{N})|(?<=\p{N})!"#)

    /// Em caso de discordância, conserva a negação da prévia entre palavras que os dois motores ouviram.
    static func preservarNegacao(da previa: String, em revisao: String) -> String {
        let a = tokens(previa), b = tokens(revisao)
        let negacoes = a.indices.filter { a[$0] == "não" }
        guard negacoes.count > b.filter({ $0 == "não" }).count else { return revisao }
        guard negacoes.count == 1, let negacao = negacoes.first else { return previa }
        let origem = previa as NSString, destino = revisao as NSString
        let ma = tokenizador.matches(in: previa, range: NSRange(location: 0, length: origem.length))
        let mb = tokenizador.matches(in: revisao, range: NSRange(location: 0, length: destino.length))
        func ancora(_ indices: [Int]) -> (Int, Int)? {
            for i in indices.prefix(5) where a[i].count >= 3 && a.filter({ $0 == a[i] }).count == 1 {
                let j = b.indices.filter { b[$0] == a[i] }
                if j.count == 1 { return (i, j[0]) }
            }
            return nil
        }
        let esq = ancora(Array(a.indices.prefix(negacao).reversed()))
        let dir = ancora(Array(a.indices.dropFirst(negacao + 1)))
        guard esq != nil || dir != nil,
              esq != nil || negacao <= 3,
              dir != nil || a.count - negacao <= 4 else { return previa }
        let inicioA = esq.map { NSMaxRange(ma[$0.0].range) } ?? 0
        let inicioB = esq.map { NSMaxRange(mb[$0.1].range) } ?? 0
        let fimA = dir.map { ma[$0.0].range.location } ?? NSMaxRange(ma.last!.range)
        let fimB = dir.map { mb[$0.1].range.location } ?? NSMaxRange(mb.last!.range)
        guard inicioB <= fimB else { return previa }
        let original = origem.substring(with: NSRange(location: inicioA, length: fimA - inicioA))
        return destino.replacingCharacters(in: NSRange(location: inicioB, length: fimB - inicioB), with: original)
    }

    /// A IA só pode propor a troca ilustrada quando há uma pista do exemplo no ditado.
    func candidatos(_ texto: String, anterior: String) -> [Exemplo] {
        let palavras = Self.tokens(texto)
        guard palavras.count > 1 else { return [] }
        let assunto = Set(palavras + Self.tokens(anterior))
        return exemplos.filter { e in
            guard !e.origem.isEmpty, !e.destino.isEmpty, !e.pistas.isEmpty,
                  !assunto.isDisjoint(with: e.pistas), palavras.count >= e.origem.count else { return false }
            return (0...palavras.count-e.origem.count).contains { palavras[$0..<$0+e.origem.count].elementsEqual(e.origem) }
        }
    }

    func alternativas(para texto: String, candidatos: [Exemplo]) -> [String] {
        let ns = texto as NSString
        let matches = Self.tokenizador.matches(in: texto, range: NSRange(location: 0, length: ns.length))
        let palavras = matches.map { ns.substring(with: $0.range).lowercased() }
        var opcoes = [texto]
        for e in candidatos where !e.origem.isEmpty && palavras.count >= e.origem.count {
            for i in 0...palavras.count-e.origem.count where palavras[i..<i+e.origem.count].elementsEqual(e.origem) {
                let range = NSUnionRange(matches[i].range, matches[i+e.origem.count-1].range)
                let proposta = ns.replacingCharacters(in: range, with: e.grafia)
                if !opcoes.contains(proposta), aceita(proposta, original: texto, candidatos: [e]) {
                    opcoes.append(proposta)
                }
                if opcoes.count == 5 { return opcoes }
            }
        }
        return opcoes
    }

    /// Aceita pontuação e caixa, ou uma única substituição de vocabulário autorizada.
    func aceita(_ proposta: String, original: String, candidatos: [Exemplo]) -> Bool {
        let a = Self.tokens(original), b = Self.tokens(proposta)
        if a == b { return true }
        // Um termo composto já reconhecido, como "eixo do caminhão", fica protegido.
        func ocorrencias(_ termo: [String], em frase: [String]) -> Int {
            guard frase.count >= termo.count else { return 0 }
            return (0...frase.count-termo.count).filter { frase[$0..<$0+termo.count].elementsEqual(termo) }.count
        }
        for termo in termos {
            let t = Self.tokens(termo)
            if t.count > 1, ocorrencias(t, em: a) > ocorrencias(t, em: b) { return false }
        }
        for e in candidatos where a.count >= e.origem.count {
            for i in 0...a.count-e.origem.count where a[i..<i+e.origem.count].elementsEqual(e.origem) {
                var alternativa = a
                alternativa.replaceSubrange(i..<i+e.origem.count, with: e.destino)
                if alternativa == b { return true }
            }
        }
        return false
    }
}
