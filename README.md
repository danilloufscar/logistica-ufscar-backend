# SGLU — Backend

API REST do **SGLU – Sistema de Gestão Logística UFSCar**, projeto da disciplina Gestão de Projetos e Qualidade de Software (UFSCar). Ela atende o frontend ([logistica-ufscar-frontend](https://github.com/danilloufscar/logistica-ufscar-frontend)) e o Portal do Cliente.

Estado na entrega final (dezembro de 2026): **RF01 a RF19 implementados**, com as regras de negócio RN01 a RN08. O uso do sistema está descrito no [Manual do usuário](https://github.com/danilloufscar/logistica-ufscar-frontend/blob/main/docs/manual/manual-do-usuario.md), que fica no repositório do frontend.

## Sumário

- [Tecnologias](#tecnologias)
- [Como executar](#como-executar)
- [Base de demonstração](#base-de-demonstração)
- [Executar fora do Docker](#executar-fora-do-docker)
- [Variáveis de ambiente](#variáveis-de-ambiente)
- [Arquitetura](#arquitetura)
- [Segurança e perfis](#segurança-e-perfis)
- [API](#api)
- [Regras de negócio](#regras-de-negócio)
- [Banco de dados e migrações](#banco-de-dados-e-migrações)
- [Testes e qualidade](#testes-e-qualidade)
- [Fluxo de trabalho](#fluxo-de-trabalho)

## Tecnologias

- Java 21 e Spring Boot 4.1.1 (Web MVC, Validation, Data JPA, Security, OAuth2 Resource Server para JWT)
- PostgreSQL 17 com migrações Flyway; H2 (modo PostgreSQL) nos testes
- JUnit, Mockito e JaCoCo; GitHub Actions
- Docker e Docker Compose
- Somente ferramentas gratuitas e de código aberto, sem serviços pagos

## Como executar

O caminho recomendado sobe banco, backend e frontend com o Docker Compose deste repositório.

**Pré-requisitos:** Git, e Docker com Docker Compose.

1. Clone os dois repositórios **na mesma pasta**, com estes nomes:

   ```bash
   git clone https://github.com/danilloufscar/logistica-ufscar-backend.git
   git clone https://github.com/danilloufscar/logistica-ufscar-frontend.git
   cd logistica-ufscar-backend
   ```

   O Compose procura o frontend em `../logistica-ufscar-frontend`. Para usar outra pasta, defina `FRONTEND_CONTEXT` no `.env`.

2. Crie o `.env` a partir do exemplo:

   ```bash
   cp .env.example .env               # PowerShell: Copy-Item .env.example .env
   ```

3. No `.env`, preencha:

   - `DB_PASSWORD`: uma senha qualquer para o PostgreSQL local.
   - `JWT_SECRET`: chave em Base64 com pelo menos 32 bytes aleatórios. Gere com um destes comandos:

     ```bash
     openssl rand -base64 32
     ```

     ```powershell
     $b = [byte[]]::new(32); [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); [Convert]::ToBase64String($b)
     ```

4. Escolha como a base começa:

   - **Com dados de demonstração:** `SPRING_PROFILES_ACTIVE=demo`. A base já vem com usuários, clientes, produtos, pedidos e movimentações fictícios. Veja [Base de demonstração](#base-de-demonstração).
   - **Vazia:** deixe `SPRING_PROFILES_ACTIVE=default` e crie o primeiro Administrador com `BOOTSTRAP_ADMIN_ENABLED=true`, `BOOTSTRAP_ADMIN_NAME`, `BOOTSTRAP_ADMIN_EMAIL` (fictício) e `BOOTSTRAP_ADMIN_PASSWORD` (12 ou mais caracteres). Depois do primeiro início, volte `BOOTSTRAP_ADMIN_ENABLED` para `false` e apague a senha do `.env`.

5. Suba o sistema:

   ```bash
   docker compose up -d --build
   ```

| Serviço | Endereço |
|---|---|
| Sistema (frontend) | http://localhost:3000 |
| Portal do Cliente | http://localhost:3000/acompanhamento |
| API | http://localhost:8080/api |
| PostgreSQL | localhost:5432 (base `sglu`) |

As portas mudam com `FRONTEND_PORT`, `BACKEND_PORT` e `DB_PORT`. Os serviços escutam só em `127.0.0.1`. Dentro do Docker, a API acessa o banco em `db:5432`.

Comandos úteis:

```bash
docker compose ps                 # situação dos serviços
docker compose logs -f backend    # logs da API (Flyway, bootstrap, erros)
docker compose down               # para tudo e mantém os dados
docker compose down -v            # para tudo e APAGA a base (volume postgres-data)
```

Ao atualizar o código, rode `docker compose up -d --build` de novo. As migrações pendentes são aplicadas no início. Em uma base já usada, mantenha `DB_PASSWORD` e `JWT_SECRET`: trocar a chave JWT invalida as sessões abertas.

## Base de demonstração

O profile `demo` popula uma **base nova** com dados fictícios (RNF06) para homologação e apresentação. Ele acrescenta `classpath:db/demo` às localizações do Flyway (`application-demo.properties`), e os scripts dessa pasta rodam depois das migrações normais.

| Script | Conteúdo |
|---|---|
| `V10_1__demo_cadastros.sql` | 3 usuários, 6 clientes e 8 produtos |
| `V10_2__demo_pedidos.sql` | 15 pedidos em todos os status, com itens, histórico e 4 ocorrências |
| `V10_3__demo_estoque.sql` | Entradas, ajustes, saídas dos despachos, saldos e uma conferência final das regras |

Usuários criados, todos com a senha **`Demo@SGLU2026`** (guardada só como hash BCrypt):

| Perfil | E-mail |
|---|---|
| Administrador | `admin@sglu.example` |
| Operador | `operador@sglu.example` |
| Operador | `juliana.prado@sglu.example` |

A base cobre os cenários da apresentação:

- pedidos atrasados: `2N7QK4PX` em trânsito e `638GEHVN` em separação;
- despacho bloqueado por falta de estoque: `PKFTYEYY`;
- pedidos em Criado, que podem ser editados e cancelados: `GNFGX3B3` e `TY4PHK89`;
- três produtos no estoque mínimo ou abaixo dele;
- ajustes de inventário com justificativa;
- sete entregas, cinco delas no prazo, para o relatório.

O roteiro completo está na seção 10 do manual do usuário.

Cuidados:

- **As datas são relativas ao dia em que a base é criada.** Para o relatório mostrar as entregas, escolha um período que comece no dia 1º do mês anterior.
- **Use somente em base nova.** O primeiro script recusa a execução se já houver clientes, produtos, pedidos ou movimentações. Um Administrador criado pelo bootstrap pode existir; com o profile `demo`, o bootstrap nem é necessário.
- **Uma base criada com `demo` deve continuar com `demo`.** Sem o profile, o Flyway não encontra as versões 10.1 a 10.3 já aplicadas e a validação impede o início. Para voltar a uma base normal, use `docker compose down -v`.
- Para recriar a demonstração com datas atualizadas: `docker compose down -v` e depois `docker compose up -d --build`.
- Nunca ative o profile `demo` em uma base com dados reais.

Os scripts são exclusivos do PostgreSQL e não rodam nos testes (profile `test`). A versão 10.x fica depois da V10 e antes de qualquer futura V11, então novas migrações continuam sendo aplicadas normalmente na base de demonstração.

## Executar fora do Docker

Para desenvolver pelo IntelliJ ou pelo Maven, suba só o banco e rode a API localmente. É preciso o JDK 21 em `JAVA_HOME`.

```bash
docker compose up -d db
```

O Spring **não lê o `.env`** fora do Compose. Defina as variáveis no terminal ou na configuração de execução da IDE.

```powershell
$env:DB_URL = 'jdbc:postgresql://localhost:5432/sglu'
$env:DB_USERNAME = 'sglu'
$env:DB_PASSWORD = Read-Host 'Senha do banco' -MaskInput   # PowerShell 7
$env:JWT_SECRET = '<a mesma chave do .env>'
$env:SPRING_PROFILES_ACTIVE = 'demo'                        # opcional, só em base nova
.\mvnw.cmd spring-boot:run
```

```bash
export DB_URL=jdbc:postgresql://localhost:5432/sglu DB_USERNAME=sglu DB_PASSWORD=... JWT_SECRET=...
./mvnw spring-boot:run
```

Em seguida, inicie o frontend com `npm run dev`. O Vite encaminha `/api` para `localhost:8080`. Não rode duas instâncias da API na mesma porta: pare o serviço `backend` do Compose antes.

## Variáveis de ambiente

| Variável | Obrigatória | Descrição |
|---|---|---|
| `DB_PASSWORD` | sim | Senha do PostgreSQL |
| `JWT_SECRET` | sim | Chave HS256 em Base64, com 32 bytes ou mais; a aplicação não inicia sem ela |
| `DB_URL` | fora do Compose | Padrão `jdbc:postgresql://localhost:5432/sglu` |
| `DB_USERNAME` | não | Padrão `sglu` |
| `JWT_EXPIRATION` | não | Validade do token (ISO-8601); padrão `PT1H` |
| `SPRING_PROFILES_ACTIVE` | não | `demo` para a base de demonstração; padrão `default` |
| `BOOTSTRAP_ADMIN_ENABLED` | não | `true` só no primeiro início de uma base vazia |
| `BOOTSTRAP_ADMIN_NAME`, `_EMAIL`, `_PASSWORD` | com bootstrap | Dados do primeiro Administrador; senha com 12 ou mais caracteres |
| `FRONTEND_CONTEXT` | não | Pasta do frontend para o Compose; padrão `../logistica-ufscar-frontend` |
| `FRONTEND_PORT`, `BACKEND_PORT`, `DB_PORT` | não | Portas publicadas; padrões 3000, 8080 e 5432 |

Nunca registre o `.env` ou segredos no Git (o `.gitignore` e o `.dockerignore` já excluem o `.env`).

## Arquitetura

Camadas MVC, com dependências recebidas pelo construtor:

```
controller  → recebe HTTP, valida DTOs e define o status da resposta
service     → regras de negócio e transações (RN01–RN08)
repository  → Spring Data JPA; projeções de leitura nos relatórios
model       → entidades JPA e enums de domínio (StatusPedido, Perfil...)
dto         → contratos JSON de entrada e saída, inclusive os de erro
config      → segurança, JWT, relógio e bootstrap do Administrador
```

O Flyway cria e evolui o esquema, e o Hibernate apenas valida (`ddl-auto=validate`). Datas de negócio (atraso, data das movimentações e relatórios) usam o fuso `America/Sao_Paulo`. Os instantes são gravados com fuso (`TIMESTAMP WITH TIME ZONE`).

## Segurança e perfis

- **Login:** `POST /api/auth/login` devolve um JWT HS256 com `sub` (e-mail), `id`, `nome`, `perfil`, `iss`, `iat` e `exp`. A API é stateless, sem sessão HTTP. O logout é feito no cliente.
- **Senhas:** só o hash BCrypt é guardado. O limite é de 72 bytes UTF-8.
- **Autorização:**

| Rotas | Acesso |
|---|---|
| `POST /api/auth/login` | público |
| `GET /api/acompanhamento/{codigo}` | público (Portal do Cliente) |
| `/api/usuarios/**`, `/api/estoque/ajustes/**`, `/api/relatorios/**` | ADMINISTRADOR |
| demais rotas, inclusive o Swagger UI | ADMINISTRADOR ou OPERADOR |

- Token ausente, inválido ou expirado devolve **401**. Perfil sem permissão devolve **403**.
- O código de consulta do pedido tem 8 caracteres aleatórios (`SecureRandom`), sem caracteres ambíguos e não sequencial.
- O portal público devolve só código, status, prazo e as datas das mudanças de status. Não expõe cliente, endereço, itens, usuários nem ocorrências.
- Não há CORS liberado: o frontend acessa a API pelo proxy `/api` (nginx no Docker, Vite em desenvolvimento).

## API

Todas as rotas usam JSON e, exceto as públicas, o cabeçalho `Authorization: Bearer <token>`.

| Método | Rota | Requisito | Descrição |
|---|---|---|---|
| POST | `/api/auth/login` | RF01 | `{email, senha}` → `{token}` |
| GET / POST | `/api/usuarios` | RF02 | Lista e cadastra usuários `{nome, email, senha, perfil}` |
| GET / POST | `/api/clientes` | RF03 | Lista e cadastra clientes `{nome, telefone, endereco}` |
| GET / POST | `/api/produtos` | RF03 | Lista e cadastra produtos `{codigo, nome, estoqueMinimo}` |
| POST | `/api/pedidos` | RF04 | Cria pedido `{clienteId, enderecoEntrega, prazoEntrega, itens:[{produtoId, quantidade}]}` |
| GET | `/api/pedidos?status=&clienteId=` | RF06, RF15 | Lista os mais recentes primeiro, com filtros combináveis e o indicador `atrasado` |
| GET | `/api/pedidos/{id}` | RF07 | Detalhe com itens e histórico |
| PUT | `/api/pedidos/{id}` | RF05 | Edita (só em Criado ou Em separação) |
| POST | `/api/pedidos/{id}/cancelar` | RF05 | Cancela (só em Criado ou Em separação) |
| POST | `/api/pedidos/{id}/avancar` | RF07, RF09 | `{statusAtual}` → próxima etapa; no despacho, dá baixa no estoque |
| GET | `/api/pedidos/{id}/timeline` | RF13 | Status e ocorrências em ordem cronológica |
| POST | `/api/pedidos/{id}/ocorrencias` | RF14 | `{tipo, descricao, data}`; não muda o status |
| GET | `/api/estoque` | RF10 | Saldos, com `abaixoOuNoMinimo` |
| GET / POST | `/api/estoque/entradas` | RF08 | Últimas entradas (`?limite=5`) e registro `{produtoId, quantidade, data}` |
| POST | `/api/estoque/ajustes` | RF11 | `{produtoId, quantidadeContada, justificativa}` (Administrador) |
| GET | `/api/estoque/{produtoId}/movimentacoes` | RF12 | Histórico com saldo após cada movimentação |
| GET | `/api/acompanhamento/{codigo}` | RF16, RF17 | Portal público; informa `intervaloAtualizacaoSegundos` (10) |
| GET | `/api/relatorios/desempenho?inicio=&fim=` | RF18, RF19 | Indicadores do período (Administrador) |

**Erros** seguem `{"codigo": "...", "mensagem": "...", "detalhes": {campo: mensagem}}`. Os principais códigos:

| HTTP | Código | Quando |
|---|---|---|
| 400 | `DADOS_INVALIDOS`, `JSON_INVALIDO`, `PARAMETRO_INVALIDO` | Campo ausente ou inválido, JSON malformado, filtro inválido |
| 401 | `CREDENCIAIS_INVALIDAS` | "E-mail ou senha incorretos" |
| 401 / 403 | `NAO_AUTENTICADO` / `ACESSO_NEGADO` | Sem token válido / perfil sem permissão |
| 404 | `PEDIDO_NAO_ENCONTRADO` | Pedido ou código de consulta inexistente |
| 409 | `EMAIL_JA_CADASTRADO`, `CODIGO_PRODUTO_JA_CADASTRADO`, `CONFLITO_DADOS` | Duplicidade |
| 409 | `PEDIDO_NAO_EDITAVEL`, `PEDIDO_NAO_CANCELAVEL`, `PEDIDO_ENCERRADO`, `PEDIDO_SEM_PROXIMO_STATUS` | Ação proibida pelo status (RN01/RN02) |
| 409 | `STATUS_DESATUALIZADO`, `PEDIDO_DESATUALIZADO`, `OPERACAO_CONCORRENTE` | Outra pessoa alterou o pedido antes |
| 409 | `ESTOQUE_INSUFICIENTE` | Despacho bloqueado; traz `itens` com `solicitado`, `disponivel` e `faltante` |
| 409 | `SALDO_LIMITE_EXCEDIDO` | Saldo ultrapassaria o limite do tipo inteiro |

O Swagger UI (`/swagger-ui/index.html`) documenta todos os contratos e exige autenticação.

## Regras de negócio

| Regra | Implementação |
|---|---|
| RN01 – fluxo de status | `StatusPedido.proximo()`; uma etapa por vez, sem volta. O cliente envia o `statusAtual` para evitar avanço duplicado |
| RN02 – edição e cancelamento | Só em Criado ou Em separação; Cancelado é final (`Pedido.exigirAlteravel`) |
| RN03 – baixa no despacho | `DespachoEstoqueService`: bloqueia os produtos em ordem de id, confere todos os itens e baixa tudo ou nada, gerando uma Saída por item |
| RN04 – estoque mínimo | Alerta quando `saldo <= estoqueMinimo` |
| RN05 – atraso | Prazo anterior a hoje (São Paulo) e status diferente de Entregue e Cancelado; vencer hoje não é atraso |
| RN06 – código de consulta | 8 caracteres de `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, únicos (até 5 tentativas) |
| RN07 – indicadores | Pedidos por status considera os **criados** no período; pontualidade e tempo médio consideram as **entregas registradas** no período. Cancelados ficam fora. Os dois dias do período são inclusivos, e percentual e média são arredondados para 2 casas (`null` sem entregas) |
| RN08 – armazém único | Um saldo por produto, sempre inteiro e nunca negativo (restrição no banco) |

## Banco de dados e migrações

| Versão | Conteúdo |
|---|---|
| V1 | Usuários |
| V2 | Clientes e produtos |
| V3, V4 | Pedidos, itens e histórico (a V4, em Java, regulariza bases antigas) |
| V5 | Saldo dos produtos e movimentações de entrada |
| V6 | Saídas ligadas ao pedido |
| V7 | Ajustes de inventário com justificativa |
| V8, V9 | Ocorrências, com tipo e data |
| V10 | Saldo após cada movimentação |
| V10_1 a V10_3 | Só com o profile `demo`: dados de demonstração |

Nenhuma migração apaga dados. Antes de atualizar uma base com dados importantes, faça backup. Se houver registros antigos inválidos, a migração recusa a atualização em vez de corrigi-los sem aviso.

## Testes e qualidade

```bash
./mvnw verify          # PowerShell: .\mvnw.cmd verify
```

- Os testes usam H2 em modo PostgreSQL, com Flyway, e o profile `test` com credenciais fictícias. Não precisam do banco de desenvolvimento.
- Testes unitários dos serviços com Mockito e testes de integração com MockMvc cobrem login, JWT, permissões por perfil, cadastros, pedidos, despacho com concorrência e rollback, estoque, ocorrências, acompanhamento público e relatórios.
- O JaCoCo gera `target/site/jacoco/index.html` e **falha o build** se a cobertura de linhas do pacote `service` ficar abaixo de **70%**.
- O GitHub Actions (`.github/workflows/ci.yml`) roda `mvnw verify` em todo push e em todo PR para a `main`, e publica o relatório do JaCoCo como artefato.
- Na validação de 26/11/2026, os 198 testes passaram e o JaCoCo foi aprovado.

Para rodar os testes de integração também em PostgreSQL, use **uma base temporária exclusiva**, porque eles limpam as tabelas. Defina `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD` e `SPRING_DATASOURCE_DRIVER_CLASS_NAME=org.postgresql.Driver` e escolha as classes com `-Dtest=...`. Os testes de migração aceitam `SGLU_MIGRATION_TEST_URL`, e cada cenário usa um schema próprio.

**Versão do JUnit:** o RNF03 cita JUnit 5, mas o Spring Boot 4 (Spring Framework 7) exige JUnit 6. A equipe manteve a versão da stack em vez de forçar uma combinação incompatível.

## Fluxo de trabalho

- Uma branch por issue, com o requisito no nome (por exemplo, `feature/RF06-listar-pedidos`). O workflow `auto-pr.yml` abre o PR para a `main` automaticamente.
- A `main` só recebe código por PR revisado por outro integrante e com o check `verify` aprovado. Essa proteção é configurada no GitHub por um administrador do repositório, conforme [.github/FLUXO.md](.github/FLUXO.md).
- Use somente dados fictícios em testes, exemplos e demonstrações (RNF06).
