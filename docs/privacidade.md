# Privacidade

O Pulse usa SpeechAnalyzer/SpeechTranscriber da Apple, em pt-BR no aparelho. Não implementa conta, analytics, telemetria ou envio do áudio a um servidor do Pulse. O macOS pode usar internet para obter os modelos e recursos do sistema; “local” não significa que o computador nunca usa internet.

- Histórico: texto, data, duração e nome do aplicativo em `~/Library/Application Support/Pulse/history.json`. Entradas anteriores a 72 horas são removidas ao abrir o app, ao salvar um ditado e a cada hora com o app aberto. Com o Pulse fechado, elas esperam a próxima abertura.
- Estatísticas: `stats.json` na mesma pasta, com totais por dia de palavras, segundos e ditados, e a contagem por nome de aplicativo. Não contém o texto ditado e não expira. O botão **Apagar…** do painel remove só os textos ou os textos e os números.
- Vocabulário: `vocabulario.txt` na mesma pasta, com termos e correções `ouvido => correto`. Pode conter termos pessoais; não o anexe ao suporte.
- Revisar frases (opcional, desligado por padrão): usa o modelo do Apple Intelligence no próprio Mac, pelo framework FoundationModels. O Pulse não envia a frase a servidor próprio.
- Acessibilidade no tempo real: com correções no vocabulário ou revisão ligada, o Pulse substitui no campo a frase que ele mesmo escreveu. Antes de trocar, lê pela Acessibilidade apenas esse trecho para conferir que você não o editou; se o campo, o texto ou o cursor mudaram, ele para de mexer.
- Clipboard: o ditado concluído substitui o conteúdo da área de transferência. Outros apps com acesso ao clipboard podem lê-lo.
- Diagnóstico: esta edição remove texto, caracteres ditados, conteúdo do clipboard e nome do app de destino dos logs de transcrição/colagem. Há diagnósticos técnicos locais em `/tmp/pulse-transcriber.log`, `/tmp/pulse-paste.log` e `/tmp/pulse-keystroke.log`. Erros do sistema podem conter caminhos locais. Não envie arquivos brutos.
- Áudio: no caminho nativo, os buffers seguem ao motor em memória. O código legado ainda pode criar arquivos WAV temporários vazios; versões anteriores podem ter deixado gravações no diretório temporário do usuário. Esta atualização não apaga arquivos pessoais preexistentes.

O histórico é um arquivo local sem criptografia própria; a proteção depende da conta e do armazenamento do macOS. Use frases fictícias para reproduzir problemas. Para apagar os dados, siga o guia de instalação.
