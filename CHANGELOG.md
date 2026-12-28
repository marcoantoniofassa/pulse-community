# Mudanças

## 1.8.0 · 28/12/2026

- Painel refeito e legível em qualquer aparência do macOS. No modo claro a lista saía branca com letra quase branca, e as abas e os botões sumiam no fundo escuro. A tela "Como usar" tinha o mesmo defeito e também foi corrigida.
- As estatísticas não somem mais em 72 horas: palavras, tempo, ditados e apps ficam somados por dia em `stats.json`, sem o texto ditado. A contagem começa com o que ainda está no histórico.
- Histórico com busca no texto e no app, separação por dia, texto inteiro ao clicar, copiar com um clique e apagar um ditado só. "Apagar…" deixa escolher entre só os textos ou textos e números.
- Texto vencido sai do disco ao abrir o app e a cada hora, não só no ditado seguinte.
- Tempo real volta a escrever enquanto você fala em apps Electron, Chrome e terminais. Desde a 1.7.0, com correções ou revisão, esses apps só recebiam texto no fim da frase, ou nada, porque não informam o campo em foco à Acessibilidade. Neles o Pulse digita tecla a tecla e para de mexer na frase se você trocar de app, digitar ou clicar.

## 1.7.0 · 11/12/2026

- Vocabulário que corrige frases: além de um termo por linha, aceita `ouvido => correto` (ex.: `eixo do GitHub => issue do GitHub`). A troca respeita limite de palavra e não desfaz termo composto já reconhecido. Arquivo novo vem com exemplos genéricos; o arquivo existente não muda.
- Menu **Editar vocabulário…** abre a lista direto.
- **Revisar frases** (opcional, desligado por padrão): pontuação e maiúsculas pelo Apple Intelligence no próprio Mac. Se a revisão trocar palavra ou número, fica a frase original.
- No tempo real com correções ou revisão, a frase provisória é substituída no campo pela Acessibilidade, só enquanto campo, texto e cursor continuam os mesmos.
- Corrigido travamento em "Não respondendo" ao parar a gravação, com perda do áudio.
- Cancelar logo após começar não deixa sessão do reconhecedor pendurada.
- O conversor de áudio é recriado quando o formato de entrada muda.

Fora desta edição: conferência por Whisper/WhisperKit e revisão via Ollama da versão original, porque dependem de modelo ou programa instalado à parte.

## 1.6.2 · 20/10/2026

Primeira distribuição comunitária, baseada na versão 1.6.1.

- Código e recursos próprios sob MIT; sons originais sintetizados.
- Conteúdo do ditado, clipboard e app de destino removidos dos diagnósticos.
- Vocabulário inicial sem termos específicos da empresa do autor; arquivos pessoais existentes permanecem intactos.
- Build e DMG sem instalação automática ou sobrescrita do app pessoal.
- Guia de uso, suporte público, canal privado para vulnerabilidades e verificações de distribuição.

Mantidos os atalhos: Option duas vezes / Option+S para gravar e colar; Option+Espaço para tempo real; Esc para cancelar. Requer macOS 26+ e Apple Silicon. Pacote sem notarização Apple.
