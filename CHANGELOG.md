# Changelog

Mudanças notáveis do GesCon.

## [Não lançado]

Refatoração sobre o AdvPP 4.8.x, etapas 1 (bugs e segurança), 2 (login),
3 (interface) e 4 (reforma tributária). Exige o AdvPP 4.8.7.

### Manual do usuário

- `MANUAL_USUARIO.md` reescrito como passo a passo de todas as telas, com 38
  capturas reais anotadas (moldura numerada e balão no menu, campo ou botão
  a usar), roteiros completos (implantar condomínio, fechar o mês, atender
  condômino) e perguntas frequentes; também em `MANUAL_USUARIO.pdf`.
- Corrigido: o token emitido em Comunicação > Portal do condômino não
  aparecia na tela (componente criado depois de a página montada); a
  administração não tinha como copiá-lo. Achado ao produzir o manual.

### Reforma tributária (etapa 4)

Base conferida no texto: LC 214/2025, art. 26 (redação da LC 227/2026);
Decreto 12.955/2026, arts. 25 e 115; Ato Conjunto RFB/CGIBS 4/2026 alterado
pelo 7/2026; NT SE/CGNFS-e 009 v1.01; tabela cClassTrib do portal DF-e.

- **Dados fiscais do condomínio** (tela Reforma tributária): regime do IBS e
  da CBS (não optante, a regra da lei, ou optante pelo regime regular com
  data da opção; renúncia só depois de 12 meses e com efeito em 1º de
  janeiro do ano seguinte), município (IBGE), ambiente e série da NFS-e,
  certificado A1. A senha do certificado não é gravada.
- **Teste dos 80%** (art. 26, § 2º, II): taxas e demais valores cobrados dos
  condôminos sobre a receita total do período, com a situação explicada. A
  tela **Receitas** registra o que entra fora do fechamento (terceiros,
  financeiras, outras dos condôminos).
- **NFS-e de padrão nacional das cobranças** (obrigatória a partir de
  01/01/2027): DPS com o código 99.05.01 e o grupo `condominios`, CST 410 /
  cClassTrib 410012 (não optante) ou 200 / 200046 (optante), assinada com o
  A1 e enviada à Sefin Nacional; chave de acesso ou motivo da rejeição
  gravados por cobrança. Numeração não se perde com senha errada; DPS
  rejeitada reaproveita o número.
- Verificação independente (`scripts/check-nfse.py`, roda no `test.sh`): XSD
  oficial da DPS, assinatura conferida com lxml e cryptography, envio a uma
  Sefin simulada que exige certificado de cliente.

### Interface nova (etapa 3)

- **Interface web X-Polio** no lugar do menu de diálogos e das grades
  genéricas: entrada com login e acesso do condômino, menu só com o que o
  perfil pode, Início com indicadores, cadastros com tabela e formulário,
  fechamento, cobranças com boleto, comunicação, relatórios, contabilidade,
  auditoria, usuários e condomínios. Sessão encerrada após 30 minutos sem uso.
- **Portal do condômino** lê cobranças e avisos direto da consulta, filtrados
  pela unidade do token. As tabelas de rascunho `RPT_*` (relatórios e portal)
  eram compartilhadas por condomínio: na web, um condômino podia ver a
  cobrança de outra unidade. Boleto só da própria unidade.
- **Cadastros validados** (antes a grade gravava qualquer coisa): fração entre
  0 e 1, condômino existente, competência fechada não muda despesa, CPF/CNPJ
  pelo dígito, inclusive o CNPJ alfanumérico (julho de 2026).
- **Distribuição**: iniciador que sobe o servidor em 127.0.0.1 e abre o
  navegador, gera a senha inicial do administrador e a mostra uma vez;
  pacotes para Windows, Linux e macOS e instalador Windows por usuário
  (desinstalar não apaga os dados). A janela nativa (Fyne) saiu: ela não
  mostra a interface X-Polio.
- Balancete por conta com saldo pela natureza da conta (o antigo só somava as
  faixas 3000 e 4000); abertura de exercício recusa fim antes do início.
- "Lançar despesa com rateio" (taxa extra) saiu da interface: gerava
  vencimento em 31/02 e colidia com a regra de uma cobrança por unidade e
  competência. Volta com um tipo de cobrança próprio. Detalhes
e o que fica para as etapas de login, interface e reforma tributária em
`docs/superpowers/specs/2026-11-21-refatoracao-advpp485-achados.md`.

### Corrigido

- **Boleto não pagável** (crítico): fator de vencimento com data base errada
  (07/09/1997 em vez de 07/10/1997) e travado em 9999 -- desde 22/02/2025 o
  fator volta a 1000, então todo boleto saía com vencimento 21/02/2025;
  valor com 8 dígitos e arredondado para cima; código de barras de 43
  posições com DVs a mais; campo livre fora do layout do Itaú e do
  Bradesco; vencimento gravado pelo Fechamento lido como data vazia.
  Reescrito pelos manuais CNAB 400 do Itaú (jan/2017) e do Bradesco
  (abr/2022), com teste contra os exemplos numéricos dos manuais.
- **Fechamento Mensal**: frações ideais fora de 100% rateavam errado em
  silêncio (com 120% cobrava 20% a mais); competência inválida gerava
  vencimento inválido; cobranças gravadas uma a uma (queda no meio deixava
  unidades sem cobrança) -- agora num único comando; índice único de
  cobrança por condomínio/competência/unidade.
- **Token do condômino**: previsível (data + hora + `Random()`); agora 64
  hexadecimais de `UUIDRandom()`. Dois acessos simultâneos passavam com o
  mesmo token de uso único; agora consumo num único `UPDATE ... RETURNING`.
  O emissor gravado era o usuário do sistema operacional do servidor.
- **Contabilidade**: todo lançamento manual gravava `TEST_USER` como
  usuário; lançamentos automáticos do Fechamento podiam ser editados e
  excluídos à mão; valor sem arredondamento.
- **Registrar Pagamento**: data inexistente ou futura aceita; confirmava
  "registrado" mesmo sem alterar a cobrança; regravava data de cobrança já
  paga.
- **Avisos**: "Arquivar Aviso" listava avisos de todos os condomínios.
- **Mala direta**: valor e datas sem formatação; e-mail não validado antes
  do cabeçalho (um endereço com quebra de linha injetava cabeçalho).

- **Escalada de privilégio por login repetido** (crítico): um síndico
  criava outro usuário com o login de um super administrador e a senha que
  quisesse; ao entrar, o perfil lido pelo login era o do super. Login agora
  é único (sem diferenciar maiúsculas), com índice único no banco.
- **Síndico vinculava usuário a condomínio alheio**: a criação de síndico
  listava todos os condomínios; agora só os do síndico que cria.
- **Primeiro acesso**: com a tabela de usuários vazia, qualquer visitante
  criava o super administrador pela tela. Agora o administrador só nasce
  com a senha de `GESCON_ADMIN_SENHA` (ambiente do servidor), com troca
  obrigatória no primeiro login; o deploy gera essa senha em
  `/etc/gescon/gescon.env` (0600).
- **Senha**: SHA-256 sem salt trocado por Argon2id com salt por usuário
  (hashes antigos são regravados no primeiro login); política de senha
  (10+ caracteres, maiúscula, minúscula, número, especial, sem o login);
  5 erros seguidos bloqueiam o usuário por 15 minutos; usuário inexistente
  e senha errada dão a mesma resposta; "Trocar Senha" troca só a do usuário
  logado (antes pedia o login e trocava a de qualquer um de quem se
  soubesse a senha atual).
- Segredos do SMTP saíram da unidade systemd (`systemctl show` mostrava a
  todos) para o arquivo 0600; `ADVPP_WEBUI_HIDE_LOG=1` no serviço.

### Alterado

- AdvPP 4.8.6 fixado em `ADVPP_VERSION` (a 4.8.6 saiu deste trabalho: erro de
  SQL volta para o programa em vez de encerrá-lo; o Fechamento passa a avisar
  quando a gravação das cobranças falha, sem gravar nenhuma), lido pela CI de testes (antes
  compilava o AdvPP do master), pelo release e pelo deploy (que instalava
  o 3.0.0 do pacote que não roda no Debian 12; agora `advpp-cli`).
- `scripts/check-filial.sh` checa comando a comando, incluindo
  `gescon.prw` (antes bastava a palavra FILIAL aparecer no arquivo).

## [1.2.1] — 2026-10-10

Terceira rodada de QA do Wilson Kraft (relatório
`Wilson/Relatorio_QA_GesCon_v1.2.0_20261010.md`, testes da v1.2.0 em
AdvPP 4.4.6 sobre um banco anterior à v1.1.0). Dos 9 itens da v1.2.0, 8
passaram; os bugs abaixo só aparecem em **banco que já existia** — por isso
os testes automatizados (banco novo) não os pegavam, e agora
`scripts/check-migracao-filial.sh` cobre os dois cenários. Obrigado de novo,
Wilson: diagnóstico, correção sugerida e validação em cópia de treino
estavam prontos; só precisei integrar e blindar.

### Corrigido

- **A1 (crítico) — migração multi-condomínio travava o sistema para
  sempre** em base pré-v1.1.0 com unidade vinculada a condômino. A
  restauração de `UNI_OLD` rodava antes do saneamento de `CON.FILIAL`, e a
  trigger da `UNI` nova (que exige `CON.FILIAL = UNI.FILIAL`) abortava;
  nos boots seguintes o saneamento nunca mais rodava. Agora sanea antes de
  restaurar, **e também quando sobrou uma `_OLD`** — bancos que já
  travaram se recuperam sozinhos no próximo boot. Risco residual apontado
  pelo Wilson tratado: unidade ligada a condômino excluído/inexistente é
  restaurada sem o vínculo, em vez de abortar a migração.
- **A2 (crítico) — `DES_LANCADO_CONTABIL` não era criada em banco
  atualizado** (`CREATE TABLE IF NOT EXISTS` não acrescenta coluna), o
  Fechamento quebrava no meio e duplicava lançamentos a cada tentativa.
  Nova `GcAdicionarColunaSeFaltar` (mesmo padrão de `FILIAL`) no boot.
  Além disso a contabilização ficou **idempotente e transacional**
  (`GcContabilizarCompetencia`): despesa só entra se a flag é `0`,
  lançamento + flag na mesma transação, rateio por unidade só se ainda não
  existe.
- **A3 — a flag anti-duplicidade agora é lida.** "Lançar Despesa com
  Rateio" recusa despesa idêntica (descrição, valor, competência) já
  contabilizada, e registra a despesa em `DES` já com a flag `1`, de modo
  que a proteção vale nos dois sentidos.
- **A4 — `DES_COMPET` em `MM/AAAA`** é normalizada para `AAAA-MM` (no boot
  e a cada Fechamento; o prompt do Fechamento também aceita `MM/AAAA`).
  Antes a despesa era ignorada em silêncio.
- **A5 — Fechamento sem exercício aberto**: agora pergunta **antes** de
  gravar ("Continuar mesmo assim?") em vez de avisar depois. Se a
  competência já foi fechada sem contabilizar, fechar de novo depois de
  abrir o exercício oferece **contabilizar** (antes: beco sem saída, com a
  mensagem "já fechada ou sem unidade"). As recusas agora dizem a causa
  real: já fechada / sem unidade / cancelada.
- **A6 — resíduo de arredondamento do rateio**: a diferença (ex.: 100,01
  em 20 × 5,00) vai para a unidade de maior fração; a soma das cobranças
  fecha exata no total, no Fechamento e no rateio manual.
- **A7 — cobranças antigas com dízima** (`25.000500000000002`) são
  arredondadas a 2 casas na migração, em `COB`, `LANCAMENTOS`,
  `RATEIO_DETALHE` e snapshots do Portal. (`COB_VALOR` é travada por
  trigger: o saneamento a derruba e o schema a recria no mesmo Exec.)
- **A8 — "Lançado Contábil" editável**: a flag saiu do SX3 (é interna), então
  não aparece mais no formulário de Despesas.
- **Validade do token 3h à frente** (ponto em aberto do relatório): o
  "Válido até" mostrava UTC; passa a mostrar hora local. O valor gravado
  continua em UTC, que é o que o Portal compara.

### Compilador

- Binários da release compilados com o **AdvPP 4.4.6** (`ADVPP_VERSION`,
  antes fixado em 2.0.22) — a mesma linha em que o Wilson testou e que roda
  em produção (4.4.x). `check.sh`, as 15 suítes e `check-migracao-filial.sh`
  passam com ele.

### Não alterado (registrado)

- **M1 — renderer web do AdvPP** (`Chr(10)` ignorado nos diálogos, prompt
  do `FWGetText` no título do modal, casas decimais do SX3 na grade): são do
  motor (`advplc serve`), não do GesCon — encaminhar ao repositório AdvPP.
- **Conta diferente entre os dois caminhos** (manual debita 4000; Fechamento
  usa `CATEG_CONTA`): o formulário manual ainda não pede categoria.
- Tela para cadastrar `CATEG_CONTA`: ainda não existe (cadastro via SQL).
- Mensagens de console em inglês do lançamento manual (só `ConOut`).
- Despesas fechadas antes da v1.2.0 ficam com a flag `0` (sem retroativo).
- Oferta do Wilson de portar `SetColumnReadOnly`/`SetColumnCombo`/
  `AddBitmapColumn` do `FWMBrowse` para a v4: bem-vinda, vai para o AdvPP.

## [1.2.0] — 2026-08-23

Segunda rodada do QA do Wilson Kraft: três relatórios (sessões de 15, 16,
22 e 23/08) consolidando bugs novos, uma proposta formal de integração
Contábil × Condominial, e o fechamento do ciclo de teste do Portal do
Condômino (autenticação por token, sem falhas de segurança). Obrigado de
novo, Wilson — a proposta escrita deu o desenho certo pra esta versão.

### Adicionado

- **Conta de despesa por categoria no Fechamento Mensal.** Nova tabela
  `CATEG_CONTA` mapeia `DES_CATEG` (categoria da despesa) para a conta
  contábil correspondente do Plano de Contas — `GcFecharMes` debita a
  conta certa por despesa (ex: 4500 Manutenção) em vez de sempre 4000.
  Sem categoria ou sem mapeamento cadastrado, cai no fallback histórico
  (4000). Proposta do Wilson Kraft, que notou o Plano de Contas já ter
  4500/4600/4700 sem nenhuma despesa nunca cair lá.
- **Flag anti-duplicidade em `DES`.** `DES_LANCADO_CONTABIL` é marcado
  pelo Fechamento Mensal em cada despesa contabilizada, dando
  rastreabilidade de que aquela despesa já gerou lançamento — evita que a
  mesma despesa seja lançada de novo manualmente por "Lançar Despesa com
  Rateio".

### Corrigido

- **Fechamento sem exercício aberto falhava em silêncio.** `GcFecharMes`
  só avisava via `ConOut` (console) quando não achava um exercício pra
  competência — o síndico não via nada na tela, só o Balancete
  misteriosamente não batia depois. Agora é `MsgAlert` visível.
- **`COB_VENCTO`/`COB_STATUS` em formatos diferentes conforme a origem.**
  "Lançar Despesa com Rateio" (`GcLancarDespesaContabil`) gravava
  vencimento sem traços (`20260910`) e status maiúsculo (`PENDENTE`),
  enquanto o Fechamento Mensal grava com traços (`2026-09-10`) e
  minúsculo (`pendente`) — a mesma unidade podia acumular cobranças em
  dois formatos distintos. Unificado no padrão do Fechamento Mensal.
- **Resíduo de ponto flutuante no rateio.** `nValor * nFracao` sem
  `Round()` produzia valores como `25.000500000000002` — achado desde
  15/08, causa raiz agora corrigida em `GcCalcularRateio` (rateio manual)
  e em `GcFecharMes` (fechamento em lote): ambos arredondam para 2 casas.
- **Mensagem genérica ao lançar rateio FIXO/METRAGEM.** Esses tipos
  aparecem selecionáveis no menu mas nunca foram implementados (só
  FRACAO) — a mensagem de erro agora diz isso explicitamente, em vez de
  "Não foi possível lançar a despesa" sem contexto.
- **`"\n"` literal nos prompts de Gerar/Revogar Token.** X-Polio/AdvPP não
  interpreta `"\n"` como escape de quebra de linha — trocado por
  `Chr(10)`, consistente com o resto da função.
- **Login pré-preenchido com "admin2" em Criar Usuário.** Resíduo de
  teste do próprio desenvolvimento; default trocado para vazio.
- **Portal do Condômino sem restrição de leitura.** O comentário do
  código promete acesso "read-only", mas a tela expunha
  Incluir/Editar/Excluir sem nenhuma restrição — `FWMBrowse` (AdvPP) não
  tem modo read-only. Sem risco de persistência real (o snapshot é
  recriado do zero a cada login), mas a janela de exposição de um dado
  forjado durante a sessão foi reduzida: `GcPortalBrowse` agora recalcula
  o snapshot de novo assim que a tela fecha. Ver `docs/ARQUITETURA.md`
  para a lacuna completa (correção definitiva depende do compilador).

### Testado sem bugs (Wilson Kraft, sessões de 16 e 22-23/08)

Boletos (configuração e geração), Avisos (consultar/criar/arquivar),
Fechar Período/Exercícios, Inadimplência, Extrato por Unidade, e o ciclo
completo de autenticação do Portal do Condômino (geração de token, login
com token válido, rejeição de token inválido/reutilizado — nenhuma falha
de segurança encontrada).

## [1.1.2] — 2026-08-21

### Adicionado

- **Fechamento Mensal agora alimenta o Balancete.** Mais um achado do QA
  do Wilson Kraft: `GcFecharMes` (Despesas → Fechamento → Cobranças) só
  gravava `DES`/`COB`, nunca `LANCAMENTOS` — a Contabilidade formal ficava
  cega pro fluxo operacional real, e fechar um mês inteiro de despesas
  deixava o Balancete zerado. Agora, quando existe um exercício aberto
  para a competência fechada, `GcFecharMes` também grava os lançamentos
  (débito Despesa Comum/crédito Caixa por despesa, débito Contas a
  Receber/crédito Receita por unidade rateada), reaproveitando o mesmo
  padrão contábil que "Lançar Despesa com Rateio" já usava para despesas
  avulsas. Sem exercício aberto pra competência, o fechamento segue
  gerando só as Cobranças, como sempre — nada quebra.

## [1.1.1] — 2026-08-21

QA cirúrgico do Wilson Kraft: rodou a base de testes dele, achou três bugs
reais em produção que os testes automatizados não cobriam, e apontou o
diagnóstico exato de cada um. Obrigado, Wilson — parceria como essa é o que
mantém o sistema honesto.

### Corrigido

- **Balancete contava rateio (5000) como despesa, dobrando o valor.**
  `GcGerarBalancetePeriodo` somava receita com `LAN_CONTA_CRED >= '3000'` e
  despesa com `LAN_CONTA_DEB >= '4000'`, sem teto — qualquer conta acima de
  4000 (inclusive 5000, Contas a Receber, usada no lançamento de rateio)
  entrava como despesa. Agora as faixas são fechadas: receita 3000-3999,
  despesa 4000-4999.

- **"Novo Lançamento" aceitava qualquer data, mesmo fora do exercício
  ativo.** Sem aviso nenhum, um lançamento com data de outro período
  distorcia o balancete do exercício errado. Nova validação
  (`GcDataNoExercicio`) compara a data informada contra `EXE_INICIO`/
  `EXE_FIM` do exercício e rejeita fora do intervalo — vale tanto pro
  formulário quanto para `GcCriarLancamentoManualDireto` (usada por scripts
  e testes).

- **Auditoria anunciava "1 cobrança órfã" mesmo com zero órfãs.** A
  mensagem final de `GcAuditoriaFecharPeriodo` usava a variável de controle
  do `FOR` (`nI`) para contar cobranças órfãs; com o array vazio o loop
  nunca rodava e `nI` ficava no valor inicial (1), mentindo no log mesmo
  quando a auditoria estava limpa. Agora usa `Len(aCobOrfaos)`.

## [1.1.0] — 2026-08-09

### Adicionado

- **Multi-condomínio.** Uma instalação passa a atender várias
  administradoras/condomínios sobre um único banco de dados, isolados por
  uma coluna `FILIAL` de 6 caracteres (convenção). Dois perfis de
  usuário: `SUPERADMIN` enxerga e administra todos os condomínios;
  `SINDICO` só os condomínios aos quais está vinculado, escolhidos no menu
  "Trocar Condomínio". A base já instalada vira automaticamente o
  condomínio nº 1 na primeira migração — nenhum passo manual.

  Depende do AdvPP 2.0.22 (`RpcSetEnv`/`FWxFilial`, filtro automático de
  `FILIAL` no `FWMBrowse`), atualizado nesta mesma versão.

- **Backup automático do banco antes do Fechamento Mensal.** O fechamento é
  irreversível (trava cobranças, fecha o exercício); agora uma cópia do
  banco é feita antes de rodar, para haver como desfazer manualmente se
  algo sair errado.

### Corrigido

- **Vínculo unidade→condômino e imutabilidade de Cobrança agora travados no
  banco.** `UNI_CONDOMINO` rejeita código de condômino inexistente (e,
  desde o multi-condomínio, também rejeita vínculo cruzado entre
  condomínios diferentes). Cobranças geradas pelo Fechamento não podem mais
  ter valor, unidade, competência ou vencimento alterados por fora do fluxo
  de Registrar Pagamento, nem ser excluídas — a tela de Cobranças usa
  `FWMBrowse` cru e a garantia só existia se o banco a impusesse.

## [1.0.10] — 2026-08-01

### Corrigido

- **A janela abria e o processo morria em seguida, com `0x80070057`.** No
  Windows o Mesa3D tenta o driver d3d12 antes do llvmpipe, e em máquina
  virtual o d3d12 inicializa pela metade e derruba o processo — depois de já
  ter desenhado a janela e montado o menu.

  O diagnóstico do usuário provou: mesma execução, mesmo binário, com
  `GALLIUM_DRIVER=llvmpipe` e `LIBGL_ALWAYS_SOFTWARE=1` rodou inteira e
  saiu com `ERRORLEVEL=0`; sem as variáveis, `0x80070057`.

  Corrigido no compilador (AdvPP 2.0.16): quando há Mesa ao lado do
  executável, o programa se relança uma vez com as duas variáveis definidas.
  Tem de ser relançamento — o Mesa lê a variável pelo `getenv` do runtime C,
  que trabalha sobre a cópia do ambiente feita na criação do processo, então
  defini-la de dentro não teria efeito nenhum.

## [1.0.9] — 2026-08-01

### Removido

- **O executável lançador.** Ele existia para transportar uma string — o
  caminho do banco compartilhado — e em troca trouxe processo intermediário,
  herança de handles e falhas próprias. A última delas: mostrar caixa de erro
  `0x80070057` para um programa que tinha aberto normalmente, com a janela na
  tela e o menu esperando clique.

  O caminho do banco passa a ir em `advpp-db.txt`, um arquivo de texto ao lado
  do executável que o próprio programa lê (AdvPP 2.0.15). Ler um arquivo não
  falha pela metade.

### Alterado

- **Instalação plana e Mesa3D ativo por padrão.** Executável, DLLs do Mesa e
  scripts todos em `{app}`; o ícone aponta direto para o executável, sem
  intermediário. Sem OpenGL de verdade — o caso de qualquer VM, e desta com
  QXL em particular — o Fyne não cria janela nenhuma, então o Mesa é o padrão
  e não a exceção. `Desativar-renderizacao-por-software.bat` renomeia os DLLs
  para `.off` e o `Ativar` desfaz, reversível nos dois sentidos.

## [1.0.8] — 2026-08-01

### Corrigido

- **O lançador passa a resolver o OpenGL sozinho, em execução.** Nem instalar
  nem deixar de instalar o Mesa3D acerta sempre: nesta VM QEMU/QXL o
  `advpp-ide` morre no carregador quando o Mesa está ao lado dele, e o GesCon
  só abre quando está — a mesma máquina precisa de respostas opostas para dois
  binários. E o instalador não tem como decidir: adivinhar pelo registro se há
  driver de vídeo já errou, porque o QXL registra driver e não oferece OpenGL.

  Agora o lançador executa o programa, e se ele falhar reclamando de OpenGL
  (`WGL`, `window creation error`, `APIUnavailable`), copia o Mesa de `mesa\`
  para junto do executável e tenta de novo. Máquina com OpenGL nunca carrega
  o Mesa; máquina sem ele se conserta na primeira execução, sem checkbox e sem
  ninguém decidir nada. O instalador deixa `{app}\app` gravável para o usuário
  comum exatamente por isso.

  Erro não reconhecido continua virando caixa de diálogo com a saída do
  programa, gravada também em `ProgramData\GesCon\gescon-erro.txt`.

## [1.0.7] — 2026-08-01

### Corrigido

- **O Mesa3D instalado junto do executável era o motivo de nada abrir.**
  `opengl32.dll` é import **estático** do binário: o Windows o carrega na
  criação do processo, antes de qualquer código nosso. Numa VM QEMU/QXL o
  Mesa não inicializa e o processo morre no carregador — sem janela, sem
  saída, sem log.

  A pista estava nos dados desde o começo e eu li na ordem errada: o único
  executável que abriu nessa máquina foi `app\GesConApp-windows-amd64.exe`
  chamado direto, e é justamente o que **não** tinha o Mesa ao lado. O
  sintoma mudou de erro visível para silêncio total exatamente na 1.0.3, que
  foi onde o Mesa entrou.

  Agora ele é instalado em `{app}\mesa\`, fora do caminho de busca de DLL, e
  só entra em jogo por `Ativar-renderizacao-por-software.bat` — com o script
  que desfaz ao lado, porque a falha desse caminho é justamente aquela em que
  nada abre para explicar o que houve. A heurística que adivinhava pelo
  registro se havia driver OpenGL foi removida: ela errou nessa VM, e o preço
  do erro era "não abre e não diz nada".

## [1.0.6] — 2026-08-01

### Corrigido

- **O lançador engolia a saída do programa.** `exec.Command` sem `Stdout`
  definido descarta tudo. O binário existia para acabar com o "não abre e não
  diz nada" e produzia exatamente isso: o programa escrevia o motivo da falha
  e ninguém via — inclusive no `diagnostico.bat`, que por isso registrou saída
  vazia e `ERRORLEVEL=0` (o código do lançador, não o do programa).

  Agora captura `stdout` e `stderr`, espera o filho terminar e, em falha,
  mostra o código de saída e o texto capturado numa caixa de diálogo,
  gravando também em `C:\ProgramData\GesCon\gescon-erro.txt` — relato que não
  dá para colar numa conversa não ajuda ninguém. Saída vazia com morte
  imediata ganha mensagem própria apontando falha de carregamento de DLL: o
  `opengl32.dll` é import **estático** do executável (confirmado na tabela de
  imports do binário publicado), então o Windows o carrega antes de qualquer
  código nosso rodar.

## [1.0.5] — 2026-08-01

### Corrigido

- **O executável não abria quando lançado de `Program Files`.** Tela vazia,
  sem mensagem, tanto como administrador quanto como usuário comum. O
  diretório de trabalho de um duplo clique é a própria pasta de instalação,
  onde ninguém escreve: o SQLite não criava o banco, a fábrica devolvia
  `nil`, o primeiro `TCSqlExec` do bootstrap derrubava o programa, e o stub
  fechava a janela antes de ela pintar.

  Confirmado pelo usuário sem querer: o mesmo `.exe`, lançado pelo
  `diagnostico.bat` a partir da Área de Trabalho, subiu normalmente — a única
  diferença era o diretório de trabalho gravável.

  Corrigido no compilador (AdvPP 2.0.11): o banco de um app distribuído passa
  a morar sempre na pasta de dados do usuário, e erro na partida mantém a
  janela aberta com a mensagem em vez de sumir.

### Adicionado

- `scripts/windows/diagnostico.bat` — coleta `ERRORLEVEL`, saída redirecionada
  (única forma de ver o stderr de um app GUI), execução com a janela Fyne
  desligada e com o Mesa forçado, e os erros de aplicativo do log do Windows.

### Alterado

- **O banco instalado voltou a ser compartilhado entre as contas do Windows.**
  O AdvPP 2.0.11 passou a guardar o banco de um app distribuído em
  `%AppData%\advpp\<app>\` — estável, e errado aqui: o banco é do condomínio,
  não da conta de quem abriu.

  Quem resolve é um **lançador compilado**, `GesCon.exe`
  (`installer/launcher/`, Go puro sem CGO, subsistema GUI). Ele aponta
  `ADVPP_DB` para `C:\ProgramData\GesCon\GesCon.db`, cria a pasta e sobe o
  programa. Uma variável de ambiente da máquina não serviria: `ADVPP_DB` vale
  para toda ferramenta AdvPP e sequestraria também `advplc`, `adveditor` e
  `advpp-ide`, que devem seguir usando o banco do diretório de projeto.
  `ADVPP_DB` já definida é respeitada — quem apontou para outro banco de
  propósito não é sobrescrito.

  O programa passa a ser instalado em `{app}\app\`, então **não existe ícone
  clicável que pule o lançador** — o furo que a primeira tentativa, com um
  `.cmd` ao lado do `.exe`, deixava aberto. Os DLLs do Mesa acompanham o
  programa nessa subpasta, porque o Windows procura DLL na pasta do
  executável.

  Falha do lançador vira caixa de diálogo, não silêncio: ele nasceu para
  consertar um caso de "não abre e não diz nada".

- `scripts/check-installer.py` confere que o caminho compilado no lançador e o
  `[Files]` do instalador concordam, e que nenhum atalho aponta direto para o
  programa. São dois arquivos que ninguém edita junto, e a divergência só
  apareceria numa máquina Windows.

## [1.0.4] — 2026-08-01

### Corrigido

- **O executável distribuído abria contra um banco vazio.** Quem criava as
  tabelas era `scripts/bootstrap-db.sh` — shell mais `sqlite3`, nenhum dos
  dois presente num Windows comum. O `ResolveDatabasePath` do AdvPP cria
  `advpp.db` no diretório de trabalho e nada mais: reproduzido no Linux com o
  binário da 1.0.3, `.tables` voltava vazio. O defeito do OpenGL escondia
  este; o release do Windows nunca foi utilizável de ponta a ponta.

  O `schema.sql` passa a viajar dentro do executável (`src/schema-embed.prw`,
  gerado por `scripts/gen-schema-embed.sh`) e é aplicado no arranque, antes de
  qualquer tela. Como o schema é idempotente por contrato — e `check.sh`
  reprova o build se deixar de ser — ele roda sempre, o que também faz
  aparecerem sozinhas as tabelas novas de um release novo em banco antigo.
  `check.sh` ganhou a trava que reprova o gerado fora de sincronia.

### Adicionado

- **Instalador do Windows** (`GesCon-Setup-<versão>.exe`, Inno Setup).
  Resolve o que o zip não resolvia: pasta de dados gravável e compartilhada
  em `C:\ProgramData\GesCon` — o banco é do condomínio, não de cada conta do
  Windows —, atalho no menu Iniciar, desinstalação, e o Mesa3D como opção
  marcada na instalação, pré-selecionada quando não há driver OpenGL
  registrado. O `.zip` continua publicado.

## [1.0.3] — 2026-08-01

### Corrigido

- **O `.exe` não abria em Windows sem driver de vídeo.** Em um Windows 10
  recém-instalado o programa morria com *"Fyne error: window creation error
  — WGL: The driver does not appear to support OpenGL"*. Sem driver real, o
  Windows usa o *Microsoft Basic Display Adapter*, que oferece OpenGL 1.1; o
  Fyne exige 2.0+. Não dá para o programa se defender: o Fyne chama
  `os.Exit(1)` dentro do próprio driver glfw, antes de qualquer código nosso.

  O release do Windows passa a ser um **zip** com o `.exe`, a pasta `mesa\`
  (Mesa3D) e `GesCon-modo-compativel.bat`, que copia o Mesa para junto do
  executável e abre o programa em renderização por software. O Mesa fica
  fora da raiz de propósito: o `opengl32.dll` dele substitui o driver em vez
  de encadear, então na raiz tiraria a aceleração por hardware de todo mundo.

## [1.0.2] — 2026-08-01

### Corrigido

- **Cabeçalhos de coluna colidiam nas grades.** Em Despesas lia-se
  `CompetênciaData Lançamento`; em Unidades, `Fração Ideal` encostava em
  `Cód. Condômino`. A largura da coluna vinha só do `X3_TAMANHO`, que
  descreve o dado e não o título. Corrigido no compilador (AdvPP 2.0.8): a
  largura passa a ser o maior entre os dois.

## [1.0.1] — 2026-08-01

Release corretivo. Duas falhas do 1.0.0 que só apareciam em uso real.

### O executável Windows não mostrava formulário

O `.exe` do 1.0.0 abria, exibia os menus e quebrava em toda tela de cadastro
com "MSDIALOG: requer o modo web". A causa estava no subsistema do binário:
o `advplc build` linkava um executável de console, e no Windows o
duplo-clique num app de console aloca um console — então o programa via
`stdin` como terminal, escolhia a interface de terminal (que não implementa
diálogos) e nenhum formulário funcionava. Não havia contorno: a válvula de
escape era a variável `ADVPP_FORCE_GUI`, e quem clica num `.exe` não tem
shell para exportá-la.

Corrigido no compilador (AdvPP 2.0.7) com `advplc build --gui`, que marca o
programa como app desktop: a janela abre sempre, e no Windows o binário sai
no subsistema GUI, sem console atrás. O launcher `./gescon` virou
conveniência — `./GesConApp` direto também funciona, em qualquer plataforma.

### Títulos de coluna corrompidos em todas as grades

As grades mostravam `Fra??o Ideal` e `C?d. Cond?mino`. O `schema.sql` já
estava correto em UTF-8; o problema era o banco. Os títulos do `SX3` vinham
de um bootstrap antigo, de quando o arquivo estava em CP-1252, e nunca eram
substituídos: o `DELETE` que precede o `INSERT` listava 11 dos 24
`X3_ARQUIVO`, então as outras 13 tabelas mantinham o texto velho e ainda
acumulavam uma cópia nova a cada execução — o banco de desenvolvimento tinha
4 cópias de cada coluna de `AVISOS`.

Trocado por `DELETE FROM SX3`: é metadado, o arquivo o reconstrói por
inteiro. Reaplicar o schema também falhava em dois `ALTER TABLE ADD COLUMN`
(o SQLite não aceita `IF NOT EXISTS` neles) e em quatro `CREATE INDEX` — as
colunas foram para o `CREATE TABLE` e os índices ganharam a cláusula. O
`bootstrap-db.sh` passou a usar `sqlite3 -bail`, que aborta no primeiro erro
em vez de deixar o schema meio aplicado.

O `check.sh` ganhou um guard: monta um banco descartável, aplica o schema
duas vezes e reprova campo `SX3` duplicado ou título com byte não-UTF-8.

**Ao atualizar, rode `scripts/bootstrap-db.sh`** — o banco existente precisa
ser recarregado para os títulos saírem corretos.

## [1.0.0] — 2026-08-01

Primeiro release formal. O sistema passa a ser **100% X-Polio com GUI
completa**: todo módulo implementado tem tela alcançável a partir do menu, e
o executável desktop é gerado para Linux, Windows e macOS.

### Portal web removido

O portal em Node/Express (`ui/`, `src/auditoria-rest.prw`, 9 endpoints REST)
foi construído antes de o próprio sistema X-Polio estar completo e passou a
competir por atenção com ele. Saiu do repositório — continua no histórico do
git, recuperável quando a fase voltar à pauta.

### Telas novas

Todo módulo que existia compilado mas sem caminho de menu ganhou tela:

- **Lançamentos** — lançamento manual (substitui um stub que retornava `.F.`
  com um TODO), despesa com rateio, editar histórico, excluir e consulta
- **Cobranças** — passa a ser submenu, com registro de pagamento
- **Boletos** — configuração bancária e emissão por cobrança
- **Avisos** — consultar, criar e arquivar
- **Auditoria** — auditar período, rodar validador individual (os 6),
  anomalias, alertas com marcação de visto, painel do período
- **Cadastros contábeis** — plano de contas, tipos de repartição,
  exercícios e abertura de exercício

### Correções de produção

Encontradas ao ligar as telas e ao consertar a suíte de testes — nenhuma
foi procurada:

- `End Try` em vez de `EndTry` fazia o compilador engolir o resto do
  arquivo: `GcGerarPortalAgenda`, `GcCriarAviso` e `GcArquivarAviso` nunca
  existiram em build nenhum
- `Date() + 2` perde o tipo data no AdvPP, e `GcGerarToken` gravava
  `VALIDO_ATE = "-- 10:23:45"` — todo token nascia inválido
- `schema.sql` em CP-1252 fazia toda grade do sistema exibir `T?tulo` no
  cabeçalho das colunas
- módulo de boleto não funcionava: `Replace()` inexistente no AdvPP, coluna
  `COB_NUMDOC` inexistente, vírgula faltando numa chamada, e `CToD` sobre
  data em formato `AAAAMMDD`
- `GcGerarToken` fazia `INNER JOIN` por `CON_UNI`, coluna que não existe
- 7 chamadas a `Rollback()`, que não existe no AdvPP, no caminho de erro
- duas `GcSqlLit` com contratos incompatíveis; qual vencia dependia da
  ordem de `#include`

### Infraestrutura

- **Encoding**: `schema.sql` passou a UTF-8 — não passa pelo `advplc`, e em
  CP-1252 os títulos do SX3 entravam corrompidos no banco, deixando o
  cabeçalho ilegível em toda grade do sistema. Fontes `.prw` foram
  uniformizados em UTF-8 por consistência (o `advplc` aceita os dois). 88
  caracteres já destruídos foram reconstruídos
- **Testes**: 13 suítes confiáveis, em banco descartável. Antes a suíte
  passava por não rodar — `portal-v2_test.prw` nunca havia executado uma
  linha e hoje roda 271
- **CI**: compila de verdade (antes era `grep`), roda a suíte e verifica
  alcance dos menus
- **`scripts/alcance.py`**: falha se alguma função de negócio ficar sem
  caminho de menu — o defeito que motivou este release
- **Release**: build nativo por plataforma, já que cross-compilar Fyne de
  Linux para Windows esbarra em conflito de headers do mingw

### Documentação

`GUIA_UTILIZACAO.md`, `MANUAL_USUARIO.md` e `docs/PADRAO_GUI.md` reescritos
para o sistema que existe hoje.
