# Arthur Vance — Caso do Desfalque

Jogo de investigação acessível, feito para ser jogado com o **TalkBack** (leitor de tela do Android) ou tocando na tela.

Você é o detetive **Arthur Vance**. Um esquema de desvio de verbas foi descoberto em um edifício da cidade. Sua missão: encontrar provas, infiltrar-se, resgatar o refém e encerrar o caso.

## Como jogar

O jogo tem 3 fases:

1. **Saguão do prédio** — ande pelo saguão, pegue o crachá no balcão, leia a lista de moradores, passe pelo segurança e suba de elevador para a Sala 402.
2. **Sala 402 e galpão abandonado** — descriptografe os arquivos do pendrive (a pista da senha está no bilhete sobre a mesa) e investigue o galpão.
3. **Porto da cidade** — escolha sua abordagem e resgate o refém.

### Jogando com TalkBack

- Todos os botões têm nome e dica de uso.
- No saguão, use os botões **"Ir até..."** para andar até cada ponto.
- O botão **"Orientar-me"** fala onde fica o próximo ponto: direção, distância e quantos passos faltam.
- Tudo o que acontece no jogo é anunciado em voz alta: itens pegos, pistas, bloqueios e troca de fase.
- O botão **"Pistas e inventário"** revisa tudo o que você já coletou.
- Vibrações confirmam as ações: vibração média ao pegar um item, vibração forte quando algo bloqueia seu caminho.

### Jogando pelo toque

No saguão, toque em qualquer lugar do mapa para o Arthur andar até lá, ou toque direto nos pontos coloridos.

## Tecnologia

- **Flutter** (Dart), um único arquivo principal em `lib/main.dart`.
- Tema escuro de alto contraste e fontes grandes, pensado também para baixa visão.

## Como rodar

```bash
flutter pub get
flutter run
```
