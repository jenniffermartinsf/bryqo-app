<div align="center">

# 🦫 Bryqo

**Aprenda a pensar como programador, um conceito por vez.**

Versão iOS nativa do Bryqo, o app que ensina **fundamentos da ciência da computação** (lógica, algoritmos, estruturas de dados, Big O, redes e mais) com micro-lições gamificadas, em português. A versão Android está em [bryqo-android-app](https://github.com/jenniffermartinsf/bryqo-android-app).

<br/>

> **Status:** em preparação para a App Store. Lições, treino, Oficina do Brix, revisões, conta, backup na nuvem, exclusão de conta, a tela de assinatura, a ficha e as capturas da loja estão prontos; faltam a cobrança real e o envio. O projeto começou em julho de 2026.

[Política de privacidade](https://bryqo.com.br/privacidade/) · [Excluir conta](https://bryqo.com.br/excluir-conta/)

<br/>

[![CI](https://github.com/jenniffermartinsf/bryqo-app/actions/workflows/ci.yml/badge.svg)](https://github.com/jenniffermartinsf/bryqo-app/actions/workflows/ci.yml)
![Platform](https://img.shields.io/badge/Platform-iOS%2026.5-000000?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-SwiftUI%20%2B%20UIKit-F05138?logo=swift&logoColor=white)
![SwiftData](https://img.shields.io/badge/Persistence-SwiftData-blue)
![Firebase](https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black)
![Tests](https://img.shields.io/badge/Swift%20Testing-467%20testes-brightgreen)
![Fastlane](https://img.shields.io/badge/CI%2FCD-Fastlane%20%2B%20GitHub%20Actions-00F200?logo=fastlane&logoColor=white)

</div>

---

## 📑 Índice

- [Destaques técnicos](#-destaques-técnicos)
- [Sobre o projeto](#-sobre-o-projeto)
- [Screenshots](#-screenshots)
- [Funcionalidades](#-funcionalidades)
- [Tecnologias](#-tecnologias)
- [Arquitetura](#-arquitetura)
- [Conteúdo remoto (API)](#-conteúdo-remoto-api)
- [Navegação e deep links](#-navegação-e-deep-links)
- [Interoperabilidade com UIKit](#-interoperabilidade-com-uikit)
- [Design System](#-design-system)
- [Persistência e sincronização](#-persistência-e-sincronização)
- [Gamificação](#-gamificação)
- [Acessibilidade](#-acessibilidade)
- [Segurança e privacidade](#-segurança-e-privacidade)
- [Testes](#-testes)
- [CI/CD](#-cicd)
- [Estrutura de pastas](#-estrutura-de-pastas)
- [Como rodar](#-como-rodar)
- [Roadmap](#-roadmap)
- [Autoria](#-autoria)
- [Direitos autorais](#-direitos-autorais)

---

## ⚡ Destaques técnicos

Para quem quer avaliar o projeto rapidamente:

| Tema | O que tem no Bryqo |
|---|---|
| **Arquitetura** | MVVM com Observation (`@Observable`), organização por funcionalidade e um estado central como fonte única da verdade |
| **Modularização** | Regras de domínio puras em um **pacote Swift local** (`BryqoDomain`), testável com `swift test`, sem simulador |
| **Injeção de dependência** | Dependências passadas pelo inicializador; os testes usam um banco SwiftData em memória e datas/calendário injetados |
| **Navegação** | `AppRouter` com rotas tipadas por aba (`NavigationStack(path:)`), pilha preservada entre abas e deep links `bryqo://` |
| **UIKit + SwiftUI** | Tela de agenda em **View Code** (Auto Layout em código, `UICollectionView` com diffable data source) integrada via `UIViewControllerRepresentable` |
| **Persistência** | SwiftData offline-first com **migração de schema versionada** (V1 → V7), consultas com `#Predicate` e `@Query`, e sincronização com Firestore |
| **Testes** | **480 testes** com Swift Testing: regras de negócio, conteúdo, ViewModels, navegação, sincronização e exclusão de conta; mais 24 testes de interface |
| **CI/CD** | **Fastlane** (`test`, `build`, `ci`), executado pelo **GitHub Actions** a cada push e pull request |
| **Extensões** | Widget (WidgetKit) que lê um espelho do progresso via App Group e abre o app na lição ou nas revisões |
| **Acessibilidade** | Auditoria automática da Apple (0 problemas) em dois tamanhos de texto, layout testado em cinco tamanhos, VoiceOver, Reduce Motion e háptica |
| **Segurança** | Regras do Firestore versionadas no repositório (cada pessoa só lê e grava o próprio documento, com campos validados), nonce criptográfico no Sign in with Apple, coleta de uso só depois da confirmação de idade e exclusão de conta no app |

---

## 🎯 Sobre o projeto

O **Bryqo** é um app de aprendizado construído 100% de forma nativa para o ecossistema Apple. A proposta é ensinar **fundamentos antes de frameworks**: em vez de decorar sintaxe, a pessoa constrói uma base sólida de raciocínio computacional, guiada pelo mascote **Brix** em um "vale" que se completa conforme as lições avançam.

O conteúdo está organizado em **3 trilhas**, com **25 unidades** e **85 lições**: Base da programação, Pensar como engenheiro e Fundamentos de IA. Cada lição é dividida em passos curtos: história → conceito → exercício → resumo. Depois de concluída, a lição entra na **revisão espaçada** (algoritmo SM-2), que traz o conteúdo de volta no momento certo para fixar a memória.

| | |
|---|---|
| **Plataforma** | iOS 26.5+ (iPhone e iPad) |
| **Linguagem** | Swift, com concorrência moderna e isolamento padrão no `MainActor` |
| **UI** | SwiftUI declarativo, com uma tela em UIKit (View Code); sem Storyboards |
| **Conteúdo** | 3 trilhas · 25 unidades · 85 lições · 425 perguntas de treino · 40 desafios de código · pt-BR |
| **Público** | Maiores de 18 anos |
| **Código** | ~19 mil linhas de Swift no app, widget e pacote, mais ~8 mil linhas de testes |

---

## 📸 Screenshots

O app é sempre escuro: o Vale é uma cena noturna, e a interface acompanha.

### Vale, trilhas e lições

| Vale | Aprender | Mapa das trilhas |
|:---:|:---:|:---:|
| ![Vale](docs/screenshots/00-valley.png) | ![Aprender](docs/screenshots/02-learn.png) | ![Mapa das trilhas](docs/screenshots/03-trails.png) |

| Exercício | Resposta certa | Lição concluída |
|:---:|:---:|:---:|
| ![Exercício](docs/screenshots/04-exercise.png) | ![Resposta certa](docs/screenshots/05-feedback.png) | ![Lição concluída](docs/screenshots/06-completion.png) |

### Treino e Oficina do Brix

| Treino do dia | Oficina do Brix | Desafio de código |
|:---:|:---:|:---:|
| ![Treino do dia](docs/screenshots/11-training.png) | ![Oficina do Brix](docs/screenshots/12-workshop.png) | ![Desafio de código](docs/screenshots/13-challenge.png) |

### Progresso, perfil e revisão

| Conquistas | Perfil | Mochila |
|:---:|:---:|:---:|
| ![Conquistas](docs/screenshots/07-achievements.png) | ![Perfil](docs/screenshots/08-profile.png) | ![Mochila](docs/screenshots/10-backpack.png) |

| Agenda de revisões (UIKit) | Abertura do onboarding |
|:---:|:---:|
| ![Agenda de revisões](docs/screenshots/09-review-schedule.png) | ![Abertura do onboarding](docs/screenshots/01-onboarding.png) |

### Idade, assinatura e exclusão de conta

| Pergunta de idade | Assinatura | Exclusão de conta |
|:---:|:---:|:---:|
| ![Pergunta de idade](docs/screenshots/14-age.png) | ![Assinatura](docs/screenshots/16-paywall.png) | ![Exclusão de conta](docs/screenshots/15-delete-account.png) |

---

## ✨ Funcionalidades

- 🗺️ **Trilhas de aprendizado**: um mapa de rios para escolher entre três trilhas, e as lições de cada unidade lado a lado num rio à noite, desbloqueadas em sequência. Tocar numa delas mostra do que ela trata.
- 📚 **Lições multi-passo**: história, conceito, escolha única, verdadeiro/falso, ordenação, "pense como a máquina" (rastreio de variáveis) e um playground interativo de busca binária.
- 🔁 **Revisão espaçada (SM-2)**: lições concluídas voltam para revisão em intervalos crescentes, de acordo com o desempenho.
- ⚡ **Treino do dia**: quatro perguntas sobre o que a pessoa já estudou, escolhidas pela firmeza de cada conceito, e um desafio de código no fim (sem desafio aberto, entra a quinta pergunta); conta para a sequência.
- 🔨 **Oficina do Brix**: 40 desafios em que a pessoa monta uma função com blocos, executa e vê onde o resultado não bateu. Dica depois de duas falhas, solução depois de quatro, e o mesmo código em Python.
- 📅 **Agenda de revisões**: mostra o que pode ser revisado agora e quando cada lição volta.
- 🎮 **Gamificação completa**: XP, níveis, corações (vidas), sequência (streak), conquistas e materiais colecionáveis.
- 🔥 **Proteção de sequência** (streak freeze) e **regeneração de corações** ao longo do tempo.
- 🎯 **Meta diária** configurável (Casual · Regular · Sério · Intenso).
- 🦫 **Brix na trilha**: ele respira, salta de lição em lição, pensa junto em cada questão e comemora os acertos.
- 🏔️ **Vale animado**: a câmera passeia, a roda-d'água gira, a água corre, os vaga-lumes acendem e a obra cresce a cada lição concluída.
- 🎆 **Festa no fim da lição**: o Brix pula de alegria com fogos de artifício sobre o rio, e os primeiros se abrem como as chaves `{ }` de um bloco de código.
- 🧩 **Widget** com o vale, na tela de início e na tela de bloqueio: a represa ganha toras conforme a meta do dia, e o número da sequência fica vazado até a pessoa estudar. O toque abre a lição ou as revisões do dia.
- 🔗 **Deep links** (`bryqo://review`, `bryqo://learn`).
- 🦫 **Abertura animada**: o Brix aparece no primeiro instante, sobe, e o vale se constrói em volta dele.
- 👤 **Onboarding** em 10 passos: o Brix adivinha um número com busca binária, explica o que fez e monta um plano com as respostas da pessoa.
- ☁️ **Sincronização em nuvem** com **Sign in with Apple**, **Google** ou e-mail e senha; a conta é obrigatória e guarda o progresso.
- 🔞 **Pergunta de idade** antes de tudo: o app é para maiores de 18 anos e guarda só a resposta, nunca a data.
- 💳 **Assinatura** anual ou mensal, com preço, período e renovação visíveis antes da compra. Quem volta depois de vencer encontra o progresso guardado. Por enquanto, só com a loja de testes do Xcode.
- 🗂️ **Seus dados são seus**: baixar uma cópia em JSON e excluir a conta direto no Perfil.
- 🔔 **Lembrete diário** local às 19h, só quando a sequência está em risco. O Brix oferece uma vez, depois de uma lição.
- 🆕 **Aviso de versão nova** ao abrir o app, quando a App Store tem uma versão mais recente que aquele iPhone consegue instalar. Não obriga a atualizar.
- 📐 **Todos os tamanhos de tela**: em telas largas, a cena fica ao lado da página; em telas baixas, o rio dá lugar ao conteúdo.
- ♿ **Acessibilidade**: Dynamic Type, VoiceOver, Reduce Motion e háptica.

---

## 🛠 Tecnologias

| Camada | Tecnologia |
|---|---|
| **Linguagem** | Swift 6 (modo de linguagem com checagem estrita de concorrência) · `async/await`, `@MainActor` por padrão, `Mutex` |
| **Interface** | SwiftUI · UIKit (View Code, `UICollectionView`, diffable data source) |
| **Estado** | Observation framework (`@Observable`) |
| **Navegação** | `NavigationStack(path:)` com rotas tipadas · deep links por URL scheme |
| **Persistência local** | **SwiftData** (`@Model`, `ModelContainer`) com migração de schema versionada (V1 → V7), `#Predicate`, `@Query`, `#Unique` e `#Index` |
| **Backend / nuvem** | **Firebase**: Auth, Firestore, Analytics (sem identificador de anúncios), Crashlytics |
| **Autenticação** | Firebase Auth com **Sign in with Apple** (`AuthenticationServices` + `CryptoKit`), **Google Sign-In** (SPM `GoogleSignIn-iOS`) ou e-mail e senha |
| **Extensões** | WidgetKit (App Group para compartilhar dados com o app) |
| **Notificações** | `UserNotifications` (lembrete diário local) |
| **Dependências** | Swift Package Manager: `firebase-ios-sdk`, `GoogleSignIn-iOS` e o pacote local `BryqoDomain` |
| **Testes** | **Swift Testing** (`@Test`, `@Suite`, testes parametrizados) e **XCUITest** (auditoria de acessibilidade, fluxos de entrada e memória) |
| **CI/CD** | **Fastlane** + **GitHub Actions** |

---

## 🏗 Arquitetura

O Bryqo segue **MVVM** com uma **camada de estado central observável** (`BryqoAppState`) como fonte única da verdade. As regras de domínio que não dependem de UI nem de persistência vivem em um **pacote Swift separado**, e a navegação é coordenada por um **roteador** fora das Views.

```mermaid
flowchart TD
    subgraph UI["🖼️ Features (SwiftUI + UIKit)"]
        V["LearnView · LessonView · ReviewView · ProfileView …"]
        UK["ReviewScheduleViewController (UIKit · View Code)"]
    end
    subgraph APP["🧭 App"]
        R["AppRouter (@Observable)\naba + pilhas de navegação"]
        AS["BryqoAppState (@Observable)\nfonte única da verdade"]
        VM["ViewModels (@Observable)\nLessonViewModel …"]
    end
    subgraph PKG["📦 Pacote BryqoDomain (SPM)"]
        D["GamificationRules · SM2Scheduler\nPracticeSelector · Interpreter\nAccountSync · AgeRules"]
    end
    subgraph CORE["⚙️ Core"]
        FS["Firebase (Auth · Firestore · Analytics · Crashlytics)"]
        CO["Content (API · validação · cache)"]
        NO["Notifications"]
        DS["Design System"]
        SH["Shared (App Group · deep links)"]
    end
    subgraph STORE["💾 Armazenamento"]
        SD[("SwiftData")]
        FB[("Firestore")]
        WG["Widget (WidgetKit)"]
    end

    V --> R
    V --> AS
    V --> VM
    UK --> AS
    AS --> D
    VM --> D
    AS --> FS --> FB
    AS --> CO
    AS --> NO
    AS --> SD
    AS --> SH --> WG
    V --> DS
```

### Decisões arquiteturais

| Decisão | Por quê | Trade-off |
|---|---|---|
| **Estado central único** (`BryqoAppState`) | Coordena SwiftData ↔ Firestore, gamificação, streak e widget em um só lugar, com `@Observable` | O arquivo cresce; o próximo passo é extrair uma camada de repositório |
| **Um modelo por camada** | `UserProgress` (memória), `PersistedUserState` (`@Model`) e `UserDocument` (documento do Firestore) evoluem de forma independente | Exige mapeamento explícito entre os tipos |
| **Pacote `BryqoDomain`** | As regras do app (progresso, streak, revisão, desafios, união com a nuvem) são as mesmas do Android, compilam e são testadas sem simulador; o pacote não conhece SwiftUI, SwiftData nem Firebase | Tipos públicos exigem `public` e `Sendable` explícitos |
| **Roteador fora das Views** | A pilha de cada aba sobrevive à troca de abas, e deep links viram uma simples mudança de estado | Destinos centralizados em `LearnRoute` |
| **Injeção de dependência pelo inicializador** | `BryqoAppState(inMemory:)` e funções com `now`/`calendar` injetados deixam os testes determinísticos | Parâmetros a mais nas assinaturas |
| **Swift 6 com `MainActor` por padrão** | Data races viram erro de compilação; delegates e callbacks viram `async/await` com uma continuação que só retoma uma vez (`OneShotContinuation`) | Tipos usados fora da main thread (modelos de domínio, cores dinâmicas, monitor de rede) precisam ser marcados `nonisolated` |
| **Foto de perfil num `actor`** | `AvatarStore` é o único dono do arquivo; a redução (ImageIO, até 384 px) roda em uma função `@concurrent`, e `.task(id:)` cancela a foto anterior. 4,1 MB → menos de 100 KB no disco e −50 MB de memória no Perfil | Reentrância: o actor confere, depois do `await`, se uma foto mais nova não chegou antes de gravar |
| **Foto guardada na conta** | Uma cópia pequena vai no próprio documento `users/{uid}`, então volta em outro aparelho e some junto quando a conta é excluída, também pelo Android. O que a pessoa muda aqui vence e é reenviado até o servidor aceitar; fora isso, vale a da conta. Outra conta no mesmo aparelho nunca vê nem recebe a foto da anterior | A foto é baixada junto com o progresso a cada sincronização; por isso é pequena |
| **`ProfileModel` separado da `ProfileView`** | A View só desenha e repassa toques; conta, nome, foto, cópia dos dados e textos ficam num `@Observable` testável, com a conta (Firebase) atrás do protocolo `ProfileAccount`. 22 → 0 acessos ao estado global na View | Mais um arquivo por tela; vale quando a tela tem decisões, não para Views só de layout |
| **Folha de exclusão na raiz do app** | `BryqoAppState.accountDeletion` abre a folha a partir da `ContentView`. O Perfil some no meio da exclusão, junto com a conta, e deixava a folha presa na tela | Mais um estado no objeto central |
| **Máscara da data desenhada por cima do campo** | O campo de idade guarda só os números; as barras e o "dd/mm/aaaa" são um texto sobreposto. Um campo que se reescreve sozinho perdia dígitos de quem digita rápido | O texto do campo é transparente, então o cursor não aparece |
| **Loja atrás de um protocolo** | As telas só conhecem [`SubscriptionStore`](bryco-app/Core/Subscription/SubscriptionStore.swift). No desenvolvimento, o StoreKit 2 vende os produtos de `StoreKit/Bryqo.storekit`; os testes usam uma loja em memória. Quem abre o app é o estado da assinatura, não a resposta da compra | Até a cobrança real entrar, a versão de loja não vende nem libera nada |
| **Lembrete com dependências injetadas** | `BryqoNotificationManager` recebe o centro de notificações (protocolo `NotificationScheduling`), o calendário e o relógio; `BryqoAppState` recebe o `UserDefaults`. Os testes usam um centro falso e qualquer data, e acharam o bug do "dia 32": no último dia do mês o lembrete de amanhã nunca disparava | Mais parâmetros no `init`; todos têm o valor real como padrão, então o app não muda |
| **`TabView` do sistema no lugar da barra flutuante** | A cápsula feita à mão se esticava pelos 1032 pt do iPad, tinha rótulos de 10 pt que podiam encolher até 7,5 pt e exigia um `padding(.bottom, 96)` em todas as abas. A `TabView` com `.sidebarAdaptable` traz a barra do iOS no iPhone e a barra no topo, com sidebar, no iPad | Perde a animação própria de seleção; o visual da barra passa a ser o do sistema |
| **Coluna de leitura no iPad** | Telas e abas usam `.bryqoReadableWidth()` (até 640 pt). No iPhone a tela é mais estreita, então nada muda; no iPad, cards e botões deixam de ocupar a largura inteira | Sobra margem dos lados no iPad, preenchida pelo fundo do tema |
| **Abertura em duas partes, um desenho só** | O sistema só aceita uma imagem parada na abertura. Ela é a medalha do Brix no centro da tela, e a `SplashView` começa com a mesma medalha no mesmo ponto, então as duas parecem uma animação só. A splash fica por cima do app já montado, para um link do widget não se perder | Mudar a medalha pede refazer a imagem `LaunchBrix` |
| **Um tema só, escuro** | O Vale é uma cena noturna e o Android já era só escuro. Com um tema, cada cor tem um valor e um contraste para conferir, e as telas dos dois apps ficam iguais. A tela de abertura usa a mesma cor de fundo, então o app não pisca branco num iPhone em modo claro | Quem prefere o tema claro não tem essa opção |
| **Um rio só para lições e questões** | `RiverScene` desenha a cena e as paradas da trilha e também as etapas dentro da lição. A posição de cada parada sai de uma `Shape` testável (`RiverShape`), e o salto do Brix é um modificador `Animatable` sobre a mesma curva. Os nomes das lições ficam no detalhe, fora do desenho, então a cena é igual em qualquer tamanho de texto | Dentro da lição, nos tamanhos de acessibilidade, uma barra simples substitui a cena para sobrar espaço |
| **Imagens no tamanho em que aparecem** | O mascote `BrixNeutro` tinha 1536×1024 px e aparece com no máximo 96 pt (288 px a 3x); quatro imagens (`BrixCansado`, `BrixChateado`, `BryqoLogoV1`, `BryqoLogoV2`) não eram usadas. Num build de Release limpo, o `Assets.car` caiu de 6,09 MB para 3,54 MB e o app de 80,1 MB para 77,6 MB. [`PerformanceTests`](bryco-appUITests/PerformanceTests.swift) mede a memória com `XCTMemoryMetric`; a diferença ficou dentro da variação | Um mascote maior no futuro precisa de uma imagem nova, no tamanho dele |
| **Desbloqueio revelado no rio** | A lição é concluída com a trilha escondida atrás da tela final, então ela voltava já no estado novo. `BryqoAppState.justUnlockedLessonId` mantém a lição liberada trancada até a aba Aprender estar na tela; aí a água acende até ela e o Brix salta para lá, com háptica e anúncio ao VoiceOver. Com Reduzir Movimento, o estado muda sem animação | Um estado a mais entre o app e a tela |
| **Os quatro estados da foto do perfil** | `ProfileModel.avatarUpdate` (`idle`, `loading`, `failed`) mais a própria foto cobrem vazio, carregando, erro e sucesso. Antes, os dois `try?` em `usePhoto` engoliam qualquer falha: com uma foto do iCloud sem conexão, nada acontecia na tela. Só a escolha mais recente muda o estado, e o erro é anunciado ao VoiceOver | Três mensagens de erro para manter em português |
| **Vale desenhado num `Canvas`** | A cena usa as mesmas camadas e números do Android: `DioramaMotion` só calcula (testável sem tela) e `DioramaPainter` só desenha. Com Reduzir Movimento, a cena fica parada | Ajustar a cena exige mexer em coordenadas |
| **Sair da lição sempre pergunta** | A transição de zoom traz gestos próprios para fechar a tela, que pulariam o aviso "Sair da lição?". O SwiftUI não tem modificador para isso em telas empilhadas, então `.swipeBackLocked(_:)` desliga esses gestos enquanto há algo a perder | Uma ponte pequena com UIKit |
| **Corações cobrados pelo `LessonViewModel`** | O ViewModel recebe `loseHearts: (Int) -> Void` e informa quantos corações perdeu de uma vez. Antes, a `LessonView` repassava a perda num `onChange(of: hearts)`, que roda uma vez por mudança: um passo com 3 erros tirava 3 corações na lição e 1 no app | Uma closure a mais no `init`, com padrão vazio, então os testes antigos não mudam |
| **Meta diária zerada em qualquer começo de dia** | `startNewDayIfNeeded()` roda ao voltar para o app (`appBecameActive()`), a cada minuto com o app aberto e antes de uma revisão. Antes, só o `init` e a primeira lição do dia zeravam: com o app em memória durante a noite, a meta aparecia cumprida na manhã seguinte, e uma revisão somava no XP de ontem | Uma checagem de data a mais por minuto; ela só salva quando o dia realmente mudou |
| **UIKit onde faz sentido** | Listas com seções e atualizações animadas são naturais em `UICollectionView` com diffable data source | Exige uma ponte (`UIViewControllerRepresentable`) |

---

## 🌐 Conteúdo remoto (API)

As lições, as perguntas de treino e os desafios vêm de três arquivos JSON, os mesmos do app Android e servidos pelo repositório dele no GitHub. Assim, um conteúdo pode ser corrigido ou adicionado nos dois apps sem publicar uma versão nova nas lojas.

```
API (JSON) → HTTPClient (URLSession) → DTO Decodable → mapeamento + validação → LearningUnit/Lesson → ContentRepository (@Observable) → Views
```

- **`HTTPClient`**: protocolo com uma implementação em `URLSession` (async/await). Os testes usam um cliente falso, sem rede.
- **`ContentService`**: monta a requisição com tempo limite e `If-None-Match`, e trata cada resposta: `200` decodifica o catálogo, `304` significa "nada mudou", outro status é erro.
- **DTOs separados dos models**: os structs `Decodable` espelham o JSON; o mapeamento para os models do app valida o conteúdo. Uma lição com um passo inválido é descartada; tipos de passo desconhecidos (enviados por um servidor mais novo) não derrubam a decodificação.
- **Offline-first**: o app abre com o último catálogo salvo ou, se nunca houve conexão, com a cópia que vem dentro dele ([`Resources/Content`](bryco-app/Resources/Content)). A atualização roda em segundo plano na abertura e ao voltar para o primeiro plano, e nunca troca o conteúdo por uma versão mais antiga ou vazia.
- **Cache com ETag**: o catálogo e o ETag ficam em disco; se nada mudou, o servidor responde `304` e nada é baixado de novo.
- **Erros tratados por tipo** ([`NetworkFailure`](bryco-app/Core/Networking/NetworkFailure.swift)), nunca como "Erro ao carregar":

  | Falha | Nova tentativa | Quem fica sabendo |
  |---|---|---|
  | Sem internet | Quando a conexão volta (`NWPathMonitor`) | Ninguém: o app funciona offline |
  | Tempo esgotado | Sim, espera crescente (1 s, 2 s…) com variação aleatória | Ninguém, se recuperar |
  | 5xx, 408 | Sim, espera crescente | Crashlytics, se todas falharem |
  | 429 | Sim, respeitando o `Retry-After` | Crashlytics, se todas falharem |
  | 4xx | Não | Crashlytics |
  | JSON inválido | Não | Crashlytics |
  | Lição inválida no catálogo | — (só ela é descartada) | Crashlytics, com o id da lição |

  A única coisa que a pessoa vê é um aviso discreto na trilha se o app passar 7 dias sem conseguir falar com o servidor.
- **Atualizar a cópia do app**: o conteúdo é editado no repositório Android. Antes de uma versão nova, copie `catalog.json`, `exercises.json` e `challenges.json` de lá para `bryco-app/Resources/Content/` e rode os testes: eles validam cada item e resolvem todos os desafios com a solução de referência.

---

## 🧭 Navegação e deep links

A navegação vive no [`AppRouter`](bryco-app/App/AppRouter.swift), um objeto `@Observable` que guarda a aba selecionada e uma pilha de rotas tipadas ([`LearnRoute`](bryco-app/App/LearnRoute.swift)) para cada aba com navegação.

- **A pilha sobrevive à troca de abas**: como o estado não fica dentro das Views, a pessoa troca de aba e volta exatamente onde estava.
- **Barra de abas do sistema**: `TabView` com `.sidebarAdaptable`. No iPhone é a barra de abas do iOS; no iPad, uma barra no topo que vira sidebar.
- **A barra de abas some durante a lição, o treino e o desafio**: o roteador sabe quando uma dessas telas está no topo da pilha da aba visível, e a aba aplica `toolbarVisibility(.hidden, for: .tabBar)`.
- **Destinos centralizados**: `learnRouteDestinations(appState:)` registra todas as telas que podem ser empilhadas.

| Deep link | Efeito |
|---|---|
| `bryqo://review` | Seleciona a aba Aprender e abre a tela de revisão (usado pelo widget quando há revisões) |
| `bryqo://learn` | Seleciona a aba Aprender e volta a trilha para o início |

```bash
# testar no simulador
xcrun simctl openurl booted "bryqo://review"
```

---

## 🧱 Interoperabilidade com UIKit

A **Agenda de revisões** ([`ReviewScheduleViewController`](bryco-app/Features/Review/ReviewScheduleViewController.swift)) é escrita em **UIKit com View Code**:

- layout 100% em código com Auto Layout (`NSLayoutConstraint`), sem Storyboard nem XIB;
- `UICollectionView` com layout de lista composicional e **diffable data source**, que anima as mudanças de linhas;
- células configuradas com `UIListContentConfiguration` (suportam Dynamic Type automaticamente);
- estado vazio com `UIContentUnavailableConfiguration`;
- integração no `NavigationStack` do SwiftUI via `UIViewControllerRepresentable`.

A lógica que monta as seções ([`ReviewSchedule.make`](bryco-app/Features/Review/ReviewScheduleItem.swift)) é uma função pura, coberta por testes.

---

## 🎨 Design System

Todo o visual é centralizado em [`BryqoTheme`](bryco-app/Core/DesignSystem/BryqoTheme.swift), para manter as telas consistentes, inclusive a feita em UIKit.

### Tokens

| Token | Exemplos |
|---|---|
| **Cores** | `background`, `surface`, `primary` (verde, só na ação principal), `river` (azul, progresso), `sun` (XP), `coral` (sequência e corações) |
| **Espaçamento** | `Spacing.xs … xxxl` (4 → 40 pt) |
| **Raio** | `Radius.card` (20) · `Radius.button` (18) · `Radius.input` (16) |

### Componentes reutilizáveis

| Componente | Descrição |
|---|---|
| `BryqoPrimaryButton` | Botão 3D que "afunda" ao ser pressionado; desativado, diz o que falta |
| `BryqoTextButton` | Ação secundária, só texto |
| `HoldToConfirmButton` | Para o que não tem volta: enche enquanto a pessoa segura; com VoiceOver, vira um toque com confirmação |
| `BryqoTopicTitle` | Título grande das telas abertas |
| `BryqoAdaptiveStack` | Lado a lado no tamanho comum, empilhado nos tamanhos de acessibilidade |
| `.bryqoCard()` | Cartão padrão com borda e cantos contínuos |
| `.bryqoOptionBox(_:)` | Caixa das opções de resposta, com os estados parada, escolhida, certa e errada |
| `BrixAvatar` / `LivingBrix` | Mascote Brix, parado ou com respiração e saltos |
| `RiverScene` | O rio à noite, usado na trilha e dentro da lição |
| `.bryqoReadableWidth()` | Coluna de no máximo 640 pt (`BryqoTheme.Layout.readableWidth`): não muda nada no iPhone e deixa o conteúdo legível no iPad |
| `.bryqoFont(_:relativeTo:…)` | Fonte de tamanho fixo que **escala com Dynamic Type** (`@ScaledMetric`) |

---

## 💾 Persistência e sincronização

O Bryqo é **offline-first**: depois de entrar na conta, tudo funciona sem rede via SwiftData, e a nuvem guarda o backup e leva o progresso para outros aparelhos.

```mermaid
sequenceDiagram
    participant App as BryqoAppState
    participant Local as SwiftData
    participant Cloud as Firestore

    App->>Local: carrega progresso (na inicialização)
    Note over App: usuário estuda offline ✅
    App->>Local: salva a cada ação
    App->>Cloud: lê o backup da conta (só a resposta do servidor vale)
    Cloud-->>App: encontrado, não existe ou indisponível
    App->>App: AccountSync.reconcile() — mesma conta soma,\noutra conta troca
    App->>Local: salva o resultado
    App->>Cloud: grava o resultado
```

- **Modelos `@Model`**: `PersistedUserState` (progresso, histórico de estudo e perfil, um registro por aparelho), `LessonReview` (um registro por lição em revisão espaçada, com `#Unique` em `lessonId` e `#Index` em `nextReviewAt`) e as tabelas de treino: respostas, firmeza de cada conceito, desafios e treinos por dia. Veja [`BryqoSchemaV7.swift`](bryco-app/Core/Persistence/BryqoSchemaV7.swift).
- **Consultas no banco**: as revisões vencidas vêm de um `FetchDescriptor` com `#Predicate` (`nextReviewAt <= agora`) e `SortDescriptor`; o aviso da trilha usa `fetchCount`, sem carregar as linhas; as telas de Revisão e Agenda usam `@Query`, sobre o mesmo `mainContext` do app.
- **Migração de schema versionada**: 7 versões (`BryqoSchemaV1…V7`). Os estágios até a V5 são *lightweight*; a V6 transforma as revisões guardadas como JSON em linhas `LessonReview`; a V7 troca a última data de estudo por dias ISO, monta o histórico a partir da sequência atual e converte os textos do onboarding em códigos. As duas etapas são testadas com bancos reais gravados em disco.
- **União por conta**: na mesma conta, o progresso do aparelho e o do backup se somam sem perder nada. Em outra conta, o progresso anterior sai do aparelho e nunca vai para a conta nova. O que vem da nuvem é tratado como entrada: tipos errados viram o valor padrão e números ficam nos limites das regras.
- **Mesmo documento do Android**: [`UserDocument`](bryco-app/Core/Cloud/UserDocument.swift) grava os mesmos campos, então a mesma conta tem o mesmo progresso no iPhone e no Android.
- **Conta obrigatória, rede não**: entrar ou criar a conta pede internet. Depois disso, a sessão fica no aparelho e o app abre e funciona offline.
- **Exclusão completa**: apagar a conta remove o documento e o registro das lições no Firestore, o login e os dados do aparelho, nessa ordem. Durante a exclusão, nenhuma gravação ou sincronização roda, para o backup não voltar.
- **Voltar para a rede sem destruir nada**: a leitura do backup distingue três casos (encontrado, não existe e "não deu para saber"). Só um "não existe" confirmado pelo servidor cria o backup a partir do progresso local, e o app só espelha gravações na nuvem depois de se reconciliar com ela na sessão. Assim, um app reinstalado e aberto sem internet nunca sobrescreve o backup com progresso vazio. A sincronização roda na abertura e sempre que o app volta ao primeiro plano.
- **Falhas nunca são silenciosas**: erros ao abrir, ler ou salvar o banco são registrados no Crashlytics (que só envia depois da confirmação de idade). Se o banco não abrir (por exemplo, numa migração com erro), o app continua usável num armazenamento temporário e mostra um aviso de que o progresso não será guardado ao fechar.
- **Widget**: a cada mudança de progresso, o app grava um espelho pequeno (`BryqoWidgetSnapshot`) no App Group; o widget lê só esse espelho, nunca o SwiftData ou o Firestore.

---

## 🎮 Gamificação

| Sistema | Regra |
|---|---|
| **XP e níveis** | 10 níveis, com limiares `[0, 100, 250, 500, 1000, …, 10000]`; nomes por nível: Aprendiz → Estudante → Desenvolvedor → Arquiteto → Engenheiro |
| **Corações (vidas)** | Máximo de 5; erro consome 1; **regenera +1 a cada 30 min**; lição perfeita devolve 1 |
| **XP da prática** | Revisão: 5; treino: 3 por acerto, em até 4 treinos por dia; desafio: 10, só na primeira vez |
| **Sequência (streak)** | +1 por dia consecutivo; marcos em 7/30/100 dias; **streak freeze** protege 1 dia perdido automaticamente |
| **Revisão espaçada** | SM-2: 0 erros → qualidade 5; 3+ erros → a lição volta no dia seguinte; intervalos crescem com o fator de facilidade |
| **Conquistas** | 10 conquistas (comum · rara · épica) por lições, XP, streak e perfeição |
| **Meta diária** | Casual (15 XP) · Regular (30) · Sério (50) · Intenso (75) |

---

## ♿ Acessibilidade

O app foi auditado com base nas **Human Interface Guidelines** da Apple:

- **Layout em toda a faixa de tamanhos**: [`DynamicTypeLayoutTests`](bryco-appUITests/DynamicTypeLayoutTests.swift) abre uma lição em cinco tamanhos, do XS ao maior, e confere que a barra de progresso mantém pelo menos um terço da tela e que os corações cabem.
- **Auditoria automática**: [`AccessibilityAuditTests`](bryco-appUITests/AccessibilityAuditTests.swift) roda o `performAccessibilityAudit()` da Apple em todas as abas, no treino, na Oficina, na assinatura, na exclusão de conta e numa lição inteira, da primeira etapa à tela final, no tamanho de texto padrão e no maior tamanho de acessibilidade. Na primeira execução encontrou 66 problemas; hoje encontra 0. Na lição, a cena do vale fica parada durante o teste (`-BryqoStillScene`), porque a auditoria compara duas imagens e o movimento mudava o resultado.
- **Contraste (WCAG AA)**: textos ficam acima de 4,5:1.
- **Dynamic Type**: todo texto escala com a preferência do usuário com os estilos de texto do sistema ou, em tamanhos próprios, `.bryqoFont` e `@ScaledMetric`. Nos tamanhos de acessibilidade, o que fica lado a lado passa a empilhar (`BryqoAdaptiveStack`; o cabeçalho do Vale e as métricas empilham já no XXXL, onde quebravam antes).
- **Áreas de toque de 44 pt** em botões de ícone.
- **VoiceOver**: rótulos em botões de ícone e imagens; corações anunciados como "Vidas: N de 5"; imagens decorativas ocultas.
- **Reduce Motion**: animações contínuas (confete, fogos, Brix, cena do vale) são desativadas quando o usuário pede menos movimento.
- **Háptica**: `.sensoryFeedback` em acertos, erros, conclusão de lição e marcos de sequência.
- **Diferenciação sem depender só de cor**: estados de certo/errado sempre combinam cor com ícone e texto.

---

## 🔒 Segurança e privacidade

O repositório é público e o app fala com o Firebase, então a revisão de segurança partiu de uma pergunta: o que alguém consegue fazer só com o que está aqui?

- **Regras do Firestore no repositório** ([`firestore.rules`](firestore.rules)): cada pessoa lê e grava só `users/{seu uid}` e a subcoleção `lessonProgress`; os campos aceitos são exatamente os que o app grava, com tipos e limites (corações de 0 a 5, nome com até 60 caracteres, listas de ids com até 500 itens, foto com até 300 KB); só a própria pessoa apaga os dados dela, e qualquer outro caminho é negado. O arquivo é o mesmo do app Android, que usa o mesmo projeto, e as mudanças começam por lá. A chave de API do Firebase vai dentro de todo app iOS e qualquer pessoa pode extraí-la, então são as regras, não a chave, que protegem os dados. Publique com `firebase deploy --only firestore:rules`.
- **`GoogleService-Info.plist` fora do git**: o arquivo real fica só na máquina (está no `.gitignore`); o CI usa um placeholder em `ci/`.
- **Sign in with Apple com nonce**: um valor aleatório de 32 bytes (`SecRandomCopyBytes`), enviado à Apple como SHA-256 e conferido pelo Firebase, para que um token capturado não possa ser reutilizado. Se o sistema não gerar bytes aleatórios, o login falha em vez de seguir com um nonce previsível.
- **Dados mínimos**: o login com Apple pede só o nome, não o e-mail; o Analytics recebe ids de lição e números, nunca nome ou e-mail; o Crashlytics usa o `uid` do Firebase. Builds de desenvolvimento não enviam nada.
- **Coleta só depois da idade**: Analytics e Crashlytics nascem desligados e só ligam quando a pessoa confirma ser maior de 18 anos. O pacote usado é o `FirebaseAnalyticsCore`, sem identificador de anúncios. A data de nascimento não é guardada nem enviada.
- **Loja de testes fora da versão pública**: o código que simula compras só existe em Debug. Sem a cobrança real configurada, a versão Release fica fechada no paywall, em vez de abrir de graça.
- **Excluir conta**: a pessoa confirma quem é (senha, Google ou Apple) e segura um botão até ele encher. O app apaga a nuvem, depois o login e por último o aparelho; se um passo falha, os seguintes não rodam e a tela avisa.
- **Entrada validada**: o catálogo de lições baixado da rede é validado lição por lição (uma lição quebrada é descartada, um catálogo vazio é ignorado) e nenhum texto vindo dele é interpretado como Markdown ou link; o nome digitado é limitado a 40 caracteres, dentro do que as regras aceitam; deep links só aceitam `bryqo://learn` e `bryqo://review`.
- **Atalhos de teste só em Debug**: os argumentos `-BryqoSkipOnboarding`, `-BryqoFreshOnboarding` e `-BryqoSampleProgress` estão dentro de `#if DEBUG` e não existem no build de Release.
- **Catálogo remoto com limites**: além dos passos, cada lição precisa de um id válido como documento do Firestore (sem `/`, até 100 caracteres) e de XP e duração dentro de faixas razoáveis; uma lição fora disso é descartada em vez de derrubar o app ou estourar o total de XP.

**Pendência conhecida**, a resolver antes da publicação:

- **Chave do Firebase no histórico do git**: o `GoogleService-Info.plist` real esteve no repositório de julho a outubro. A chave não dá acesso sozinha (veja as regras acima), mas o recomendado é restringi-la no Google Cloud Console ao bundle id do app e ativar o App Check.

---

## 🧪 Testes

**480 testes** escritos com **Swift Testing** (`@Test`, `@Suite`, testes parametrizados): 360 no app e 120 no pacote `BryqoDomain`. Outros **24 testes de interface** (XCUITest) percorrem a idade, o onboarding, a assinatura, uma lição, a oferta do lembrete, o aviso de versão nova, o treino, a Oficina e a exclusão de conta; eles rodam no Xcode, não no CI.

| Suite | Cobre |
|---|---|
| `SM-2 scheduler` *(pacote)* | Mapeamento de erros para qualidade, intervalos 1 → 6 → n dias, lapsos e piso do fator de facilidade |
| `Binary search engine` *(pacote)* | Cálculo do meio, estreitamento da janela, alvo encontrado e janela esgotada |
| Demais suites *(pacote)* | Progresso, streak, níveis, conquistas, treino, desafios, regras de conta e idade, e a união do progresso local com o da conta |
| `BryqoAppState gamification` | Streak (incremento, decay, freeze), regeneração de corações e níveis |
| `Review scheduling` | Agendamento após a lição, uma linha por lição, revisões vencidas ordenadas no banco e exclusão |
| `Store migration` · `Old onboarding texts` | Bancos V5 e V6 reais em disco abertos na versão atual: revisões viram linhas, a sequência vira histórico e os textos antigos viram códigos |
| `Practice` | Treino e revisão: escolha das questões, firmeza que só sobe uma vez por dia, XP, sequência e treino guardado uma vez só |
| `Workspace` · `Challenge` | Blocos, lacunas, recuo e ordem das linhas; execução, dica, solução, rascunho ao sair e XP uma vez por desafio |
| `Review agenda` | Revisões separadas por prazo, tempo e XP previstos, datas por extenso e lições que saíram do catálogo |
| `Review schedule` | Seções "agora" e "próximas", ordenação e rótulos de data da agenda |
| `Paywall model` | Plano escolhido, preço e termos, recusa e desistência, pagamento pendente, restauração, assinatura vencida e a versão sem cobrança configurada |
| `App router` | Deep links, URLs desconhecidas, pilha preservada entre abas e visibilidade da barra de abas |
| `LessonViewModel` · `BinarySearchViewModel` · `VariableTraceViewModel` | Seleção, verificação, corações, XP e progressão de passos |
| `Persistence health` | Banco que não abre (fallback em memória com aviso e registro do erro) e mensagens do aviso |
| `Cloud sync` · `User document` | Backup indisponível não grava nada, backup ausente é criado, a mesma conta soma, outra conta troca sem misturar; só campos aceitos pelas regras, limites, ida e volta e tipos errados |
| `LessonCatalog` · `QuestionSet` · `ChallengeSet` · `Content service` · `Remote content` · `Network error handling` | Validação de lições, perguntas e desafios (todos resolvidos pela solução de referência), status 200/304/erro, ETag, cache, fallback offline, backoff, Retry-After, espera pela conexão e o que é reportado |
| `Profile model` · `Milestones` · `Unit notes` | Nome, e-mail e saída da conta, reenvio da confirmação, a cópia dos dados pessoais, quanto falta para cada marco e as notas das lições concluídas |
| `Age` · `Delete account` | Máscara da data, datas impossíveis, confirmação antes de bloquear; ordem da exclusão, senha errada, outra conta, falha na nuvem ou no login e sincronização que não ressuscita o backup |
| `Daily reminder` | Lembrete às 19h, "amanhã" na virada de mês, ano e 29 de fevereiro, sem lembrete duplicado, permissão negada desliga o toggle e aviso só com a sequência em risco |
| `Valley moment` · `Widget state` | O que o widget mostra em cada situação: meta do dia, sequência em risco ou perdida, revisões vencidas, dia novo sem abrir o app e o texto lido pelo VoiceOver |
| `Screens in every size` · `Store pictures` | Desenham cada tela em iPhones, iPhone Duo e iPads, e as capturas da App Store. Só rodam se existir a pasta `.capturas/` na raiz |
| `Lesson hearts` | Acerto não cobra coração; cada erro cobra um; um "Pense como a máquina" com vários erros cobra todos de uma vez; a lição para sem corações só depois do feedback; o app termina com os mesmos corações que a lição mostra |
| `Daily goal` | A meta diária volta a zero num dia novo: ao voltar para o app, com o app aberto na virada da meia-noite e numa revisão; no mesmo dia, o XP continua somando |
| `Lesson unlock` | Qual lição uma conclusão libera: a próxima da unidade, a primeira da unidade seguinte; nenhuma ao repetir uma lição ou fazer uma revisão; a revelação acontece uma vez só |
| `Avatar update` | Foto do perfil: indicador enquanto carrega, mensagem para foto que não chega da galeria e para arquivo que não é imagem, nova foto em caso de sucesso, nenhum indicador preso ao sair da tela no meio |
| `Avatar sync` · `Valley photo` | A foto sobe para a conta, volta num aparelho novo, é reenviada depois de uma falha, sai dos dois lados ao ser removida e nunca passa para outra conta; a tela Vale mostra a foto escolhida |
| `Learn trail` · `Lesson outcome` · `Firework` · `Valley project` · `Diorama motion` | Trilha atual e as que ainda vão abrir, estado de cada lição, onde o Brix espera, posição das paradas no rio, o que uma lição construiu, obra atual do Vale e o movimento da cena (câmera, vaga-lumes, estágio da obra); e os fogos da lição concluída |
| `Display name` | Nome longo cortado no limite das regras, contado em escalares Unicode (um emoji pode valer vários); espaços aparados e nome vazio com valor padrão |
| `Number guess` · `Onboarding steps` | Qualquer número de 1 a 100 em até 7 palpites, respostas que se contradizem, o que cada passo exige para continuar e as contas do plano |
| `Onboarding outcome` · `Profile stats` | Resultado do onboarding, níveis, contagem de lições e streak em risco |

Os testes usam um **banco SwiftData em memória** (`BryqoAppState(inMemory:)`) e datas/calendário injetados, então cada caso parte de um estado limpo e é determinístico.

```bash
# pacote de domínio (rápido, sem simulador)
cd Modules/BryqoDomain && swift test

# testes do app
xcodebuild test \
  -project bryco-app.xcodeproj \
  -scheme bryco-app \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:bryco-appTests

# tudo de uma vez, como no CI
bundle exec fastlane test
```

---

## 🚦 CI/CD

O pipeline é definido no [`Fastfile`](fastlane/Fastfile) e executado pelo [GitHub Actions](.github/workflows/ci.yml) a cada push na `main` e em todo pull request.

| Lane | O que faz |
|---|---|
| `fastlane test` | Roda `swift test` no pacote `BryqoDomain` e os testes unitários do app no simulador (gera relatório JUnit e `.xcresult`) |
| `fastlane build` | Compila o app para o simulador, sem assinatura de código |
| `fastlane ci` | `test` + `build`, o que o GitHub Actions executa |
| `fastlane beta` | Gera a versão assinada e envia ao TestFlight (só à mão, com a chave da App Store Connect) |
| `fastlane ficha` | Envia textos e capturas da App Store, sem pedir revisão (só à mão) |

- O roteiro de envio está em [`docs/APP_STORE.md`](docs/APP_STORE.md).
- A versão do Fastlane é fixada pelo `Gemfile.lock`.
- O `GoogleService-Info.plist` real fica fora do Git. No CI, o workflow usa um [arquivo de exemplo](ci/GoogleService-Info.plist) com valores falsos, só para o app iniciar durante os testes.
- Os resultados dos testes ficam disponíveis como artefato de cada execução.

---

## 📁 Estrutura de pastas

```
bryco-app/
├── App/                    # Entrada do app, MainTabView, BryqoAppState, AppRouter, LearnRoute
├── Core/                   # O que as telas compartilham
│   ├── DesignSystem/       # Tema, botões, rio, Brix e Dynamic Type
│   ├── Cloud/              # Backup no Firestore: documento e gravações
│   ├── Content/            # Lições, perguntas e desafios: leitura, validação e cache
│   ├── Firebase/           # Auth e Analytics
│   ├── Networking/         # HTTPClient, conexão e tipos de falha
│   ├── Notifications/      # Lembrete diário local
│   ├── Persistence/        # Modelos SwiftData, versões do banco e migração
│   ├── Subscription/       # Loja da assinatura: protocolo e versão do StoreKit para Debug
│   └── Shared/             # Código compartilhado com o widget (snapshot, deep links)
├── Features/               # Uma pasta por tela
│   ├── Splash/  Age/  Onboarding/  Entry/  Paywall/  Valley/  LearningPath/  Lesson/
│   ├── Practice/  Workshop/  Review/  Backpack/  Achievements/  Profile/
└── Resources/
    └── Content/            # Cópia dos JSON de lições, perguntas e desafios
StoreKit/                   # Produtos da loja de testes do Xcode
BryqoWidget/                # Extensão WidgetKit
Modules/
└── BryqoDomain/            # Pacote SPM local: regras do app em Swift puro, com testes próprios
bryco-appTests/             # Suites Swift Testing do app
bryco-appUITests/           # Acessibilidade, idade, onboarding, assinatura, exclusão de conta e memória
content/                    # Catálogo antigo; o app lê o do repositório Android
firestore.rules             # Regras de segurança do Firestore (publicadas com o Firebase CLI)
firebase.json, .firebaserc  # Configuração do Firebase CLI: arquivo de regras e projeto padrão
fastlane/                   # Lanes, ficha e capturas da App Store
.github/workflows/          # Pipeline do GitHub Actions
ci/                         # Configuração de exemplo usada no CI
docs/APP_STORE.md           # Roteiro de envio à App Store
docs/screenshots/           # Capturas de tela
```

---

## 🚀 Como rodar

### Pré-requisitos

- macOS com **Xcode 27+**
- Simulador ou dispositivo com **iOS 26.5+**
- Ruby + Bundler (apenas para as lanes do Fastlane)

### Passos

```bash
# 1. Clonar
git clone https://github.com/jenniffermartinsf/bryqo-app.git
cd bryqo-app

# 2. Configurar o Firebase (escolha uma opção)
#    a) com seu projeto Firebase: copie o seu GoogleService-Info.plist para bryco-app/
#    b) sem Firebase: use o arquivo de exemplo (veja abaixo como abrir com uma conta de exemplo)
cp ci/GoogleService-Info.plist bryco-app/GoogleService-Info.plist

# 3. Abrir no Xcode (as dependências SPM resolvem automaticamente)
open bryco-app.xcodeproj
```

4. Selecione o scheme **bryco-app** e um simulador, e rode com **⌘R**.

> **Sem um projeto Firebase**, não dá para criar conta, e a conta é obrigatória. Para ver o app mesmo assim, adicione `-BryqoSkipOnboarding` e `-BryqoSampleProgress` em **Product > Scheme > Edit Scheme > Run > Arguments**. Ele abre direto nas abas, com uma conta e um progresso de exemplo que ficam só na memória.

> **Assinatura no desenvolvimento:** rodando pelo Xcode, a compra abre a folha de testes da Apple e nada é cobrado. Para cancelar, vencer ou reembolsar, use **Debug > StoreKit > Manage Transactions**. Para ver o paywall com a conta de exemplo, acrescente `-BryqoSubscription inactive` (ou `expired`, `pending`) aos argumentos acima.

> Para usar a nuvem, habilite no Firebase Console **Authentication** (E-mail/senha, Apple e Google), crie o banco do **Firestore** e publique as regras do repositório com `firebase deploy --only firestore:rules` (num projeto seu, acrescente `--project <id-do-projeto>`; veja [Segurança e privacidade](#-segurança-e-privacidade)). O login com Google também precisa do `REVERSED_CLIENT_ID` do seu `GoogleService-Info.plist` como URL scheme em `bryco-app-Info.plist`.

Para rodar as lanes do Fastlane:

```bash
bundle install
bundle exec fastlane ci
```

---

## 🗺 Roadmap

- [x] Widget de sequência (WidgetKit)
- [x] Revisão espaçada (SM-2) e agenda de revisões
- [x] Treino do dia e Oficina do Brix, com um interpretador próprio no pacote de domínio
- [x] Navegação com roteador, pilhas por aba e deep links
- [x] Pacote de domínio (SPM) e pipeline de CI com Fastlane
- [x] Onboarding em 10 passos, com o fluxo testado fora da tela
- [x] Conta obrigatória com Apple, Google ou e-mail, e backup compartilhado com o Android
- [x] Pergunta de idade, cópia dos dados e exclusão de conta no app
- [x] Testes de UI de acessibilidade em dois tamanhos de texto
- [x] Paywall, plano no Perfil e loja de testes (StoreKit 2)
- [ ] Cobrança real na App Store
- [x] Telas adaptadas a iPhones pequenos e Pro, iPad e iPhone Duo, em pé e deitados
- [x] Manifesto de privacidade, ficha e capturas da loja
- [ ] Conferência em aparelhos de verdade
- [ ] Distribuição pelo TestFlight
- [ ] Publicação na App Store
- [ ] Extrair uma camada de repositório do `BryqoAppState`
- [ ] **Versão 2:** Brix animado e ranking

---

## 👩‍💻 Autoria

Desenvolvido por **Jenniffer Martins** · [LinkedIn](https://www.linkedin.com/in/jennifferlinof) · [GitHub](https://github.com/jenniffermartinsf)

Mascote **Brix** 🦫 e identidade visual **Bryqo**: construindo fundamentos, um bloco por vez.

---

## © Direitos autorais

© 2026-2027 Jenniffer Martins. Todos os direitos reservados.

Este projeto **não é de código aberto**: ele usa uma [licença proprietária](LICENSE). O código está visível apenas para consulta e avaliação. Não é permitido copiar, modificar ou distribuir o app, as lições ou a identidade visual sem autorização.
