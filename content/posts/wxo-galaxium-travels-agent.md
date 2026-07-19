---
title: "Agente ReAct no watsonx Orchestrate — API REST real + RAG, construído com IBM Bob"
date: 2026-07-19
draft: false
tags: ["watsonx", "orchestrate", "ibm", "ia", "agentes", "rag", "openapi", "fastapi", "devops"]
images: ["og-wxo-galaxium-travels-agent.png"]
description: "Lab completo de um agente ReAct no IBM watsonx Orchestrate que combina ferramentas de uma API REST real (FastAPI + SQLite via OpenAPI) com uma base de conhecimento RAG, resolvendo fluxos de múltiplas etapas sozinho."
---

Pedi para o agente "me reserva nesse voo" e ele não reservou. Em vez de preencher a chamada com um `user_id` qualquer para satisfazer o schema, ele percebeu que faltava cadastro e me perguntou nome e e-mail. Quando respondi, executou duas ferramentas em sequência sozinho: registrou o passageiro, pegou o ID que voltou na resposta e só então fez a reserva.

Esse é o comportamento que separa um agente de verdade de um chatbot com acesso a API. O modelo não tinha o `user_id`, e a alternativa fácil — inventar um número — é exatamente o que quebra sistemas em produção. Este lab monta esse cenário: um agente **ReAct** no IBM watsonx Orchestrate ligado a uma **API REST real** e a uma **base de conhecimento (RAG)** com documentos corporativos.

O cenário e a API de reservas vêm do projeto [IBM/galaxium-travels](https://github.com/IBM/galaxium-travels), uma aplicação de demonstração publicada pela IBM sob Apache-2.0 — o backend em FastAPI já vinha pronto. O que construí em cima disso foi a camada de agente: ferramentas, base de conhecimento e o YAML do agente, usando o ADK do watsonx Orchestrate. Essa parte foi feita com o **IBM Bob**, o assistente de código da IBM — das specs OpenAPI aos YAMLs de agente e knowledge base.

## Objetivo do Lab

Construir um agente único que **age** sobre um sistema real (sistema de reservas de viagens espaciais, via FastAPI + SQLite) e **consulta** documentos internos (catálogo de pacotes, FAQ, guia de preparação) para responder dúvidas de política — decidindo sozinho qual dos dois caminhos usar em cada pergunta.

O ponto central é a orquestração de **fluxos de múltiplas etapas**: a API exige que o passageiro exista antes de reservar, e é o agente que descobre e resolve essa dependência.

## Tecnologias Utilizadas

Antes do código, vale entender cada peça — inclusive porque algumas são específicas do ecossistema IBM.

### IBM watsonx Orchestrate

Plataforma da IBM para criar e executar **agentes de IA** que integram sistemas corporativos. Em vez de você escrever o laço de raciocínio do agente na mão (chamar o modelo, interpretar a resposta, executar a ferramenta, devolver o resultado, repetir), o Orchestrate cuida disso. Você declara o agente em YAML: qual modelo usar, quais ferramentas ele tem, qual base de conhecimento consultar e quais instruções seguir.

O trabalho é feito pelo `orchestrate` CLI, o ADK (*Agent Development Kit*), que importa ferramentas, bases de conhecimento e agentes para o ambiente.

### Agente ReAct

**ReAct** significa *Reasoning + Acting* — raciocinar e agir. É um padrão em que o modelo alterna entre pensar e executar: analisa o pedido, decide qual ferramenta chamar, observa o resultado, pensa de novo com essa informação nova e decide o próximo passo.

A diferença prática em relação a um modelo que só responde texto: o agente ReAct pode **encadear** chamadas, usando a saída de uma como entrada da próxima. É o que permite resolver "registrar → reservar" sem que ninguém tenha programado essa sequência.

### OpenAPI Specification

Formato padrão (JSON ou YAML) que descreve uma API REST: quais endpoints existem, que parâmetros aceitam, o que retornam. É a forma como o Orchestrate transforma uma API em **ferramentas** do agente — sem escrever uma linha de código de integração.

Cada endpoint da spec vira uma ferramenta, e a descrição de cada campo é o que o modelo lê para decidir quando e como usá-la. Descrição ruim na spec significa ferramenta usada errado pelo agente.

### RAG (Retrieval-Augmented Generation)

*Geração aumentada por recuperação*. O modelo responde a partir dos **seus** documentos, não apenas do que aprendeu no treinamento. Os documentos são quebrados em pedaços (*chunks*), convertidos em vetores numéricos (*embeddings*) e indexados. Na hora da pergunta, o sistema busca os trechos mais parecidos semanticamente e injeta no contexto antes de gerar a resposta.

O ganho é direto: preço de pacote e política de cancelamento saem do catálogo real da empresa, não da imaginação do modelo.

### FastAPI + SQLite

**FastAPI** é o framework Python que expõe o sistema de reservas como API REST. Ele gera a spec OpenAPI automaticamente a partir do código — o que economiza justamente o passo mais chato deste lab. **SQLite** é o banco em arquivo único que guarda voos, usuários e reservas, sem exigir servidor de banco.

### IBM Bob

Assistente de código da IBM, usado aqui para construir a camada de agente sobre a aplicação existente: ajustar a spec OpenAPI para o formato que o Orchestrate aceita, escrever os YAMLs do agente e da base de conhecimento, redigir as instruções de roteamento e montar o script de subida da API.

## Arquitetura

```
                    [ Usuário via chat ]
                            │
                            ▼
              [ galaxium_travel_agent  (ReAct) ]
                   granite-3-8b-instruct
                     │               │
          ┌──────────┘               └──────────┐
          ▼                                     ▼
 [ Ferramentas OpenAPI ]              [ Base de conhecimento ]
   FastAPI + SQLite :8001                RAG · 3 documentos
   flights / register / user             pacotes · FAQ ·
   book / bookings / cancel              preparação
```

| Componente | Função |
|---|---|
| `galaxium_travel_agent` | Agente ReAct que decide entre agir (API) e consultar (RAG) |
| `granite-3-8b-instruct` | Modelo IBM Granite que faz o raciocínio do agente |
| Ferramentas OpenAPI | 6 endpoints da API de reservas, importados via spec |
| `galaxium-travels-kb` | Base vetorial com os 3 documentos corporativos |
| FastAPI + SQLite | Sistema de reservas real, na porta 8001 |
| `orchestrate` CLI | Importa ferramentas, KB e agente para o ambiente |

O diagrama abaixo percorre o processo inteiro, etapa por etapa: o Bob preparando os documentos da base de conhecimento, a ingestão no RAG (chunking, embeddings, índice), a API virando ferramentas via OpenAPI, a montagem do agente e — no final — a conversa real em que ele registra o passageiro e efetiva a reserva.

![Diagrama animado — do preparo da base de conhecimento até a reserva efetivada pelo agente](/wxo-galaxium-travels-agent.gif)

As cinco etapas que o diagrama percorre são exatamente as deste post:

| Etapa | O que acontece | Comando |
|---|---|---|
| 1. Documentos | Catálogo, FAQ e guia (do repositório da IBM) viram a matéria-prima do RAG | — |
| 2. RAG | Chunking, embeddings e índice vetorial | `orchestrate knowledge-bases import` |
| 3. API | A spec OpenAPI vira 6 ferramentas do agente | `orchestrate tools import` |
| 4. Agente | ReAct ligando ferramentas + base de conhecimento | `orchestrate agents import` |
| 5. Reserva | O agente encadeia `register` → `book` sozinho | `orchestrate chat start` |

Há também uma [versão interativa do diagrama](/wxo-galaxium-travels-agent.html), com as mesmas cinco etapas em HTML.

## Como as Partes se Conectam

O fluxo começa no chat. O agente recebe a mensagem e o modelo Granite decide o caminho com base nas instruções do YAML:

Se a pergunta depende do **estado atual do sistema** — quais voos existem, quantos assentos sobraram, quais reservas o cliente tem — ele chama uma **ferramenta**. Os dados vêm do SQLite via FastAPI, sempre atuais.

Se a pergunta é sobre **política ou catálogo** — quanto custa o pacote lunar, qual a regra de cancelamento, o que pode levar na bagagem — ele consulta o **RAG**. A resposta sai dos documentos indexados.

E quando o pedido exige as duas coisas, ou várias etapas encadeadas, o laço ReAct entra em ação: age, observa o retorno, raciocina de novo e decide o próximo passo.

## Estrutura do Projeto

```
wxo-galaxium-travels-agent/
├── start_api.sh                    # sobe a API (venv + seed + uvicorn)
├── galaxium-openapi.json           # OpenAPI spec ajustado p/ o Orchestrate
├── galaxium-knowledge-base.yaml    # definição da base RAG
├── galaxium-travel-agent.yaml      # definição do agente ReAct
├── knowledge-bases/                # documentos indexados no RAG
│   ├── travel_packages_catalog.md  # pacotes e preços
│   ├── passenger_faq.md            # perguntas frequentes
│   └── passenger_preparation_guide.md
├── booking_system_backend/         # a API REST
│   ├── server.py                   # endpoints FastAPI
│   ├── models.py                   # tabelas (User, Flight, Booking)
│   ├── schemas.py                  # contratos de entrada/saída
│   ├── seed.py                     # dados de demonstração
│   └── services/                   # regras de negócio
└── diagrama/                       # diagrama animado do fluxo
    ├── gerar_gif.py                # gera o GIF das 5 etapas (Pillow)
    ├── wxo-galaxium-travels-agent.gif
    └── wxo-galaxium-travels-agent.html
```

## A API de Reservas

O agente só é interessante se tiver um sistema real para controlar. O backend define três tabelas — usuários, voos e reservas — com o detalhe que gera a dependência interessante: `Booking` tem uma foreign key para `User`.

```python
class Booking(Base):
    __tablename__ = 'bookings'
    booking_id = Column(Integer, primary_key=True, autoincrement=True)
    user_id = Column(Integer, ForeignKey('users.user_id'), nullable=False)
    flight_id = Column(Integer, ForeignKey('flights.flight_id'), nullable=False)
    status = Column(String, nullable=False)
    seat_class = Column(String, nullable=False, default='economy')
    price_paid = Column(Integer, nullable=False)
```

`user_id` é obrigatório e referencia um usuário existente. Reservar sem cadastro é impossível — e o sistema **não inventa passageiro**. Essa restrição de banco é o que força o agente a planejar.

Para subir:

```bash
./start_api.sh
```

O script cria um venv dedicado, instala dependências, popula o banco com dados de demonstração (10 voos, 10 usuários) e sobe o FastAPI. O Swagger fica em **http://localhost:8001/api/docs**.

A API roda com `root_path="/api"`, então a base é `http://localhost:8001/api` — por isso o Swagger não está em `/docs`.

### Testando a dependência à mão

Vale reproduzir no Swagger o problema que o agente vai ter que resolver. Tente reservar sem cadastro:

```json
POST /book
{ "user_id": 99, "name": "Felipe", "flight_id": 1, "seat_class": "economy" }
```

Retorna erro — o usuário 99 não existe. Agora cadastre:

```json
POST /register
{ "name": "Felipe", "email": "felipe@email.com" }
```

Guarde o `user_id` retornado e refaça o `POST /book` com ele: funciona. Essa sequência manual é exatamente o que o agente vai fazer sozinho.

## O OpenAPI Spec

O FastAPI gera a spec automaticamente, mas ela precisa de dois ajustes para o Orchestrate:

| Ajuste | O que muda | Por quê |
|---|---|---|
| Versão | `3.1.0` → `3.0.3` | O Orchestrate aceita apenas OpenAPI 3.0.x |
| `servers` | URL base = `http://localhost:8001/api` | O Orchestrate precisa saber para onde chamar |

Os seis endpoints que viram ferramentas:

| Método | Endpoint | operationId | O que faz |
|---|---|---|---|
| GET | `/flights` | `get_flights_flights_get` | Listar voos disponíveis |
| POST | `/register` | `register_user_endpoint_register_post` | Cadastrar passageiro |
| GET | `/user` | `get_user_endpoint_user_get` | Buscar usuário por nome + e-mail |
| POST | `/book` | `book_flight_endpoint_book_post` | Reservar voo |
| GET | `/bookings/{user_id}` | `get_user_bookings_bookings__user_id__get` | Ver reservas |
| POST | `/cancel/{booking_id}` | `cancel_booking_endpoint_cancel__booking_id__post` | Cancelar reserva |

O `operationId` é o nome pelo qual o agente referencia a ferramenta no YAML — por isso ele aparece nessa forma verbosa gerada pelo FastAPI.

```bash
orchestrate tools import -k openapi -f galaxium-openapi.json
orchestrate tools list
```

Se o seu Orchestrate roda em **SaaS**, ele não enxerga `localhost`. Nesse caso é preciso expor a API com um túnel HTTPS público (`ngrok http 8001`) e trocar o `servers.url` da spec pela URL pública — incluindo o `/api` no final — antes de reimportar.

## A Base de Conhecimento (RAG)

A KB referencia os três documentos Markdown. O Orchestrate faz chunking, gera embeddings e indexa:

```yaml
spec_version: v1
kind: knowledge_base
name: galaxium-travels-kb
description: >
  Documentos internos da Galaxium Travels usados para responder dúvidas de
  clientes via RAG: catálogo de pacotes e preços, políticas de cancelamento,
  FAQ do passageiro e o guia de preparação para o voo.

documents:
  - "knowledge-bases/travel_packages_catalog.md"
  - "knowledge-bases/passenger_faq.md"
  - "knowledge-bases/passenger_preparation_guide.md"

vector_index:
  chunk_size: 500
  chunk_overlap: 50
  embeddings_model_name: "default"
```

`chunk_size: 500` define o tamanho de cada pedaço indexado, e `chunk_overlap: 50` faz pedaços vizinhos compartilharem 50 caracteres. Esse overlap existe para evitar que uma informação seja cortada bem na fronteira entre dois chunks e acabe recuperada pela metade.

```bash
orchestrate knowledge-bases import -f galaxium-knowledge-base.yaml
```

## O Agente

Aqui está o núcleo do lab. O YAML declara modelo, estilo, ferramentas, base de conhecimento e — o mais importante — as instruções que ensinam o agente a **escolher** entre agir e consultar:

```yaml
spec_version: v1
kind: native
name: galaxium_travel_agent
title: Galaxium Travel Agent
llm: watsonx/ibm/granite-3-8b-instruct
style: react
hide_reasoning: false
```

`style: react` é o que ativa o laço raciocinar-agir-observar. `hide_reasoning: false` deixa o raciocínio visível na interface — essencial para conferir se o agente usou a ferramenta certa.

O bloco de instruções faz o roteamento:

```yaml
instructions: |
  ## Quando usar as FERRAMENTAS (API) vs. a BASE DE CONHECIMENTO
  - Use as **ferramentas** (API) sempre que a pergunta envolver dados vivos do
    sistema: listar voos, registrar passageiro, buscar usuário, reservar,
    ver reservas ou cancelar.
  - Use a **base de conhecimento** (RAG) para perguntas gerais sobre políticas,
    pacotes de viagem, preços de catálogo, regras de cancelamento e preparação.
  - Na dúvida, prefira a ferramenta quando a resposta depender do estado atual
    do sistema (assentos, IDs, reservas do cliente).

  ## Fluxo de reserva (planeje antes de agir)
  Para reservar um voo, a API exige um `user_id`. Portanto:
  1. Se o cliente ainda não tem cadastro, registre-o primeiro (nome + e-mail).
  2. Se o cliente diz que já tem conta, busque o usuário para recuperar o `user_id`.
  3. Só então reserve o voo, usando o `user_id` obtido no passo anterior.
  Nunca invente um `user_id` — obtenha-o sempre de uma ferramenta.

  ## Recuperação de erro
  Se uma chamada retornar erro, não repita a mesma chamada. Investigue:
  confirme nome e e-mail, busque o usuário, ou ofereça um novo cadastro.
```

A frase "nunca invente um `user_id`" parece óbvia, mas é ela que evita o comportamento mais comum de um modelo pressionado a preencher um schema: chutar um valor plausível. Escrita assim, a instrução transforma o campo faltante em pergunta ao usuário.

As ferramentas e a KB são referenciadas por nome:

```yaml
tools:
  - get_flights_flights_get
  - register_user_endpoint_register_post
  - get_user_endpoint_user_get
  - book_flight_endpoint_book_post
  - get_user_bookings_bookings__user_id__get
  - cancel_booking_endpoint_cancel__booking_id__post

knowledge_base:
  - galaxium-travels-kb
```

```bash
orchestrate agents import -f galaxium-travel-agent.yaml
```

A ordem importa: o YAML do agente referencia ferramentas e KB pelo nome, então **importe os dois antes do agente** — caso contrário a importação falha.

## Executando

A sequência completa, com a API já rodando em outro terminal:

```bash
# 1. ferramentas a partir da spec OpenAPI
orchestrate tools import -k openapi -f galaxium-openapi.json

# 2. base de conhecimento (chunking + embeddings + índice)
orchestrate knowledge-bases import -f galaxium-knowledge-base.yaml

# 3. o agente, que referencia os dois acima
orchestrate agents import -f galaxium-travel-agent.yaml

# 4. conferir
orchestrate tools list
orchestrate knowledge-bases list
orchestrate agents list

# 5. chat local
orchestrate chat start
```

## Testando o Agente

### Pergunta de política (RAG)

**Prompt:** `Quais pacotes vocês oferecem para ir à Lua?`

O agente consulta a base de conhecimento e responde com os pacotes lunares do catálogo — Lunar Escape (250.000 GXC), Lunar Royale (490.000 GXC) e Honeymoon on the Moon — com os preços que estão nos documentos. Abrindo o raciocínio dá para confirmar que ele usou o RAG, e não a API.

### Consulta à API

**Prompt:** `Quais são os próximos voos disponíveis?`

Aqui ele chama `GET /flights`, recebe o JSON com origem, destino, preço e assentos por classe, e formata numa lista legível. Dado vivo, vindo do banco.

### Fluxo de múltiplas etapas

Este é o teste que importa.

**Prompt:** `Me reserva nesse voo, por favor.`

O agente não executa nada. Ele vê que a ferramenta de reserva exige `user_id`, não tem esse dado e **pede o que falta**. Isso é planejamento — ele inspecionou o schema da ferramenta antes de tentar usá-la.

**Prompt:** `Não tenho user ID.`

Ele entende que precisa registrar primeiro e pede nome e e-mail.

**Prompt:** `Meu nome é Felipe, email felipe@email.com`

Agora ele executa duas ferramentas em sequência, sozinho:

1. `POST /register` → recebe o `user_id` na resposta
2. `POST /book` → usa esse `user_id` como parâmetro

Uma etapa alimentando a outra, sem ninguém ter programado a sequência. A dependência estava no banco de dados; o agente a descobriu pelo schema e pelas instruções.

### Recuperação de erro

Tente reservar com um nome que não bate com o cadastro. A API retorna erro, e o comportamento interessante é o que o agente **não** faz: repetir a mesma chamada esperando resultado diferente. Ele busca o usuário, confere os dados e sugere o recadastro.

### RAG de preparação

**Prompt:** `O que preciso levar numa viagem para Marte? Posso levar plantas?`

Resposta ancorada no guia de preparação e no FAQ: limite de bagagem, itens proibidos (organismos vivos, solo lunar) e requisitos médicos específicos de Marte.

## Monitoramento e Troubleshooting

| Sintoma | Causa provável | Solução |
|---|---|---|
| `Address already in use` na 8001 | API já rodando | `lsof -ti:8001 \| xargs kill -9` e suba de novo |
| Swagger não abre em `/docs` | A base é `/api` | Use `http://localhost:8001/api/docs` |
| Import do agente falha | KB ou ferramentas ainda não existem | Importe tools e KB **antes** do agente |
| Agente responde política pela API | Instrução de roteamento fraca | Reforce no YAML: ferramenta = dado vivo, RAG = política |
| Ferramentas dão timeout no SaaS | Orchestrate não alcança `localhost` | Exponha via ngrok e atualize `servers.url` |
| Autenticação expira (~2h) | Token remoto do wxO | Rode novamente o script de ativação do ambiente |

Com `hide_reasoning: false`, a própria interface é a melhor ferramenta de diagnóstico: dá para ver qual ferramenta o agente escolheu, com quais parâmetros e o que voltou.

## Para Que Serve no Mercado

O padrão deste lab — agente com ferramentas de API real mais RAG sobre documentos internos — é a forma mais direta de aplicar IA agêntica em cenário corporativo.

**Atendimento que resolve, não só responde.** A maioria dos assistentes consulta FAQ e encaminha para um humano quando é preciso agir. Aqui o agente executa a ação no sistema — abre chamado, agenda, cancela — usando a API que a empresa já tem.

**Integração sem projeto de integração.** A API vira ferramenta pela spec OpenAPI. Se a empresa já expõe REST documentado, o caminho até o agente é importar a spec, não escrever camada de integração.

**Resposta ancorada em documento.** Preço, política e prazo saem do documento oficial via RAG. Isso muda a conversa sobre risco: a resposta é rastreável até a fonte, em vez de depender do que o modelo memorizou.

**Fluxos com pré-requisito.** Cadastro antes de pedido, aprovação antes de provisionamento, validação antes de emissão — o agente descobre a dependência pelo schema e resolve, em vez de falhar ou inventar dados.

## Conclusão

O que ficou mais claro rodando este lab não foi o poder do modelo, mas o peso das **instruções** e do **schema**. O mesmo Granite, com as mesmas seis ferramentas, se comporta de forma completamente diferente conforme o YAML diz "nunca invente um `user_id`" ou fica calado sobre isso.

A restrição de foreign key no SQLite, a descrição de cada campo na spec OpenAPI e três parágrafos de instrução em português foram o que produziu o comportamento correto — pedir o dado que falta em vez de chutar um valor. Isso é engenharia de contrato, não mágica de IA. Vale lembrar disso antes de culpar o modelo quando um agente age errado: normalmente o que faltou foi descrição na ferramenta ou instrução no agente.

E a parte que mais me surpreendeu foi o quanto o IBM Bob acelerou o caminho até aqui — ajustar a spec, escrever os YAMLs e montar o script de subida foi tudo conversa com ele.

## Créditos

O cenário da Galaxium Travels e o sistema de reservas **não são meus**: vêm do projeto [IBM/galaxium-travels](https://github.com/IBM/galaxium-travels), publicado pela IBM sob licença Apache-2.0. A API em FastAPI, o modelo de dados e os documentos da agência já vinham prontos no repositório — é uma aplicação de demonstração criada justamente para exercitar agentes de IA sobre uma base de código realista.

O que fiz aqui foi a camada de agente em cima disso: importar a API como ferramentas via OpenAPI spec, montar a base de conhecimento (RAG) a partir dos documentos, escrever o YAML do agente ReAct com as instruções de roteamento e testar o fluxo de múltiplas etapas usando o ADK do watsonx Orchestrate.

Essa parte foi construída com o **IBM Bob**, que escreveu os YAMLs do agente e da knowledge base, ajustou o OpenAPI spec para o formato aceito pelo Orchestrate e redigiu as instruções de roteamento — coube a mim revisar e executar.

## Referências

- [IBM watsonx Orchestrate](https://www.ibm.com/products/watsonx-orchestrate) — documentação oficial
- [watsonx Orchestrate ADK](https://developer.watson-orchestrate.ibm.com/) — o `orchestrate` CLI
- [IBM Granite](https://www.ibm.com/granite) — família de modelos usada pelo agente
- [OpenAPI Specification](https://swagger.io/specification/) — formato das ferramentas
- [FastAPI](https://fastapi.tiangolo.com/) — framework da API de reservas
- [ReAct: Synergizing Reasoning and Acting in Language Models](https://arxiv.org/abs/2210.03629) — artigo original do padrão
- [Galaxium Travels](https://github.com/IBM/galaxium-travels) — projeto da IBM (Apache-2.0) que fornece o cenário e a API de reservas
