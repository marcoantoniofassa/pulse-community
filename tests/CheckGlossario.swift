import Foundation

@main struct CheckGlossario {
    static func main() {
        let g = Glossario(linhas: ["issue", "+ issue", "+ pull request", "eixo do caminhão", "eixo do GitHub => issue do GitHub",
                                   "git hub => GitHub", "Gitube => GitHub", "o eixo do GitHub => a issue do GitHub", "ACME => Acme", "a => b", "b => c"])
        // As regras deste teste incluem "a => b"; as frases de controle evitam esse artigo.
        precondition(g.corrigir("Abre o eixo do GitHub.") == "Abre a issue do GitHub.")
        precondition(g.corrigir("Abre o eixo do Gitube.") == "Abre a issue do GitHub.")
        precondition(g.corrigir("EIXO DO GITHUB!") == "issue do GitHub!")
        precondition(g.corrigir("eixo") == "eixo")
        precondition(g.corrigir("O eixo do caminhão está no relatório do GitHub.") == "O eixo do caminhão está no relatório do GitHub.")
        precondition(g.corrigir("git hub e ACME e ACME2") == "GitHub e Acme e ACME2")
        precondition(g.corrigir("a") == "b")
        precondition(g.termos.filter { $0 == "issue" }.count == 1)
        precondition(g.dica(para: "bom dia").hasPrefix("issue, pull request"))
        precondition(!g.termos.contains(where: { $0.contains("=>") }))
        let outra = "O GitHub abriu um eixo ontem"
        let candidatos = g.candidatos(outra, anterior: "")
        precondition(g.aceita("O GitHub abriu um issue ontem.", original: outra, candidatos: candidatos))
        precondition(!g.aceita("O GitHub fechou um issue ontem", original: outra, candidatos: candidatos))
        precondition(!g.aceita("O GitHub abriu um issue hoje", original: outra, candidatos: candidatos))
        let fisico = "Veja o eixo do caminhão no GitHub."
        precondition(!g.aceita("Veja o issue do caminhão no GitHub.", original: fisico, candidatos: g.candidatos(fisico, anterior: "")))
        precondition(g.candidatos("eixo", anterior: "Olhe no GitHub").isEmpty)
        precondition(!g.candidatos("Feche esse eixo", anterior: "Olhe no GitHub").isEmpty)
        precondition(!g.aceita("Manda amanhã", original: "Não manda amanhã", candidatos: []))
        precondition(!g.aceita("Marque 120", original: "Marque 12,0", candidatos: []))
        precondition(Glossario.preservarNegacao(da: "manda pro Pedro hoje não amanhã", em: "Manda para o Pedro hoje, dando uma manhã.") == "Manda para o Pedro hoje não amanhã.")
        precondition(Glossario.preservarNegacao(da: "não", em: "sim") == "não")
        precondition(Glossario.preservarNegacao(da: "o eixo", em: "o eixo.") == "o eixo.")
        print("Glossário, ambiguidade, limites de palavras, números e negação: OK")
    }
}
