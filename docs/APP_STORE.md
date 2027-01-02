# Envio do Bryqo à App Store

Roteiro para enviar o app. As respostas abaixo são sugestões, com base no código e na [política de privacidade](https://bryqo.com.br/privacidade/). Quem confirma e envia é a responsável pela conta.

## 1. Antes do primeiro envio

- [ ] Conta paga no Apple Developer Program, com contratos, impostos e dados bancários ativos.
- [ ] App criado no App Store Connect com o identificador `com.jenniffermartinsf.bryqo`.
- [ ] Assinaturas `bryqo_anual` e `bryqo_mensal` no mesmo grupo, com preço, nome, descrição e captura do paywall.
- [ ] Cobrança real ligada no app. **Sem ela, a versão de loja para no paywall e não pode ser enviada.**
- [ ] Chave do login com Apple cadastrada no Firebase.
- [ ] Conta de teste com assinatura liberada, sem dados pessoais reais. A senha é digitada direto no App Store Connect.
- [ ] Teste num iPhone de verdade, pelo TestFlight: login, notificação, widget, compra, restauração e exclusão de conta.
- [ ] Site: a política ainda diz que a foto de perfil fica só no aparelho. Mudar **antes** de publicar a regra do Firestore que aceita a foto.
- [ ] Regras do Firestore publicadas com o campo `photo`. Sem elas, a foto fica só no aparelho.
- [ ] Site: a política e os termos ainda dizem que a versão para iPhone "não foi lançada". Ajustar no lançamento.

## 2. Privacidade do app

O app não rastreia ninguém: responda **não** à pergunta sobre rastreamento. Nenhum dado é usado para publicidade.

| Dado (nome na Apple) | Para quê | Ligado à pessoa |
|---|---|---|
| Nome | Funcionamento do app | Sim |
| Endereço de e-mail | Funcionamento do app | Sim |
| ID do usuário | Funcionamento do app | Sim |
| Fotos ou vídeos (só a foto de perfil escolhida) | Funcionamento do app | Sim |
| Interação com o produto (progresso e uso) | Funcionamento do app e análise | Sim |
| Dados de falhas | Funcionamento do app | Sim |
| ID do dispositivo (código do app instalado, do Firebase) | Análise | Não |
| Localização aproximada (região indicada pelo IP, no Analytics) | Análise | Não |
| Histórico de compras | Funcionamento do app | Sim, **quando a cobrança real entrar** |

- As seis primeiras linhas estão no manifesto do app (`bryco-app/PrivacyInfo.xcprivacy`). As bibliotecas do Google trazem os próprios manifestos.
- Ao ligar a cobrança real, incluir o histórico de compras no manifesto e revisar esta tabela com o que o serviço de assinatura coleta.
- A data de nascimento é só conferida no aparelho: não é guardada nem enviada, então não entra na tabela.

## 3. Classificação etária

- Responda **não** ou **nenhum** para violência, conteúdo sexual, drogas, jogos de azar, conteúdo de usuários, mensagens e publicidade. O navegador do app também não é livre: os links abrem páginas fixas.
- Depois, use a opção de aumentar a idade mínima e escolha **18+**, porque os termos só aceitam maiores de 18 anos.

## 4. Outras respostas

| Campo | Resposta |
|---|---|
| Categoria | Educação |
| Preço do app | Gratuito, com assinatura |
| Países | Brasil |
| Criptografia | Só a isenta (HTTPS do sistema). Já declarada no app |
| Direitos do conteúdo | Não usa conteúdo de terceiros |
| Lançamento | Manual, para escolher o dia |

## 5. Ficha e capturas

Os textos ficam em `fastlane/metadata/` e as capturas em `fastlane/screenshots/pt-BR/`. Para refazer as capturas, crie a pasta `.capturas/` na raiz e rode `StoreCaptureTests` no Xcode: elas são desenhadas com as telas reais do app e dados de exemplo.

## 6. Enviar

Os dois comandos **publicam de verdade**. Eles pedem uma chave da App Store Connect, que nunca entra no repositório:

```bash
export ASC_KEY_ID="…" ASC_ISSUER_ID="…" ASC_KEY_PATH="/caminho/AuthKey.p8"
```

| Comando | O que faz |
|---|---|
| `bundle exec fastlane beta` | Gera a versão assinada, com o próximo número, e envia ao TestFlight |
| `bundle exec fastlane ficha` | Envia textos e capturas. Não envia versão nem pede revisão |

O pedido de revisão é feito à mão, no App Store Connect.

## 7. Gravação para o revisor

A Apple pode pedir um vídeo. Grave num iPhone de verdade, com a versão enviada e sem dados pessoais na tela:

1. Instalar e abrir pela primeira vez: idade e onboarding.
2. Entrar com a conta de teste.
3. Paywall com os preços e uma compra de teste.
4. Uma lição inteira e um desafio da Oficina.
5. A oferta do lembrete e o pedido de permissão.
6. Perfil, "Baixar meus dados" e "Excluir conta".
