---
title: "RAG Local com Ollama: um assistente que responde sobre seus runbooks sem sair da máquina"
date: 2026-08-29T21:00:00-03:00
draft: false
tags: ["ia", "rag", "ollama", "devops", "docker", "llm", "chromadb"]
---

No meio de um incidente, ninguém tem paciência para caçar num wiki qual é o procedimento de rollback. A informação existe, está escrita, alguém documentou com carinho seis meses atrás, mas está enterrada em algum runbook que ninguém lembra onde fica. O conhecimento existe e mesmo assim não está disponível na hora que importa.

Esse lab ataca exatamente esse problema com uma técnica chamada RAG, montando um assistente que lê a sua própria documentação e responde perguntas em linguagem natural, citando de qual arquivo tirou cada resposta. O detalhe que torna tudo isso viável para documentação interna: roda 100% na sua máquina, sem API paga e sem mandar um único byte para a nuvem.

## Objetivo do Lab

Construir um assistente de perguntas e respostas sobre uma base de runbooks de DevOps (deploy, incidentes, segurança e observabilidade), usando modelos de IA que rodam localmente via Ollama. Você faz uma pergunta como "como faço o rollback de um deploy que deu errado?" e o assistente busca os trechos relevantes na documentação, monta o contexto e gera a resposta citando os arquivos de origem.

Tudo sobe com um comando de Docker Compose. Nada é instalado nativamente na máquina, nem o modelo, nem o banco vetorial, nem as bibliotecas Python.

## O que é RAG, sem enrolação

RAG é a sigla de Retrieval-Augmented Generation, ou geração aumentada por recuperação. A ideia resolve uma limitação real dos modelos de linguagem: eles sabem muito sobre o mundo em geral, mas não sabem nada sobre a sua empresa, seus runbooks, suas convenções internas. Além disso, quando não sabem, tendem a inventar uma resposta plausível.

O RAG contorna isso invertendo a ordem. Em vez de perguntar direto ao modelo e torcer para ele saber, primeiro a gente busca na nossa própria documentação os trechos mais relevantes para a pergunta, e só então entrega esses trechos ao modelo junto com a pergunta, pedindo que ele responda com base naquele material. O modelo deixa de ser a fonte da verdade e passa a ser quem lê e resume a sua fonte da verdade.

O ganho é duplo. A resposta fica ancorada nos seus documentos, então dá para citar a fonte, e o risco de invenção cai bastante, porque o modelo é instruído a responder apenas com o que recebeu e a admitir quando a informação não está lá.

## Tecnologias Utilizadas

Antes do código, vale entender cada peça e por que ela está aqui.

**Ollama** é uma ferramenta que roda modelos de linguagem open source localmente, com uma API simples. É o que permite usar um LLM na própria máquina sem depender de OpenAI ou qualquer serviço externo. No lab ele roda dois modelos: o `llama3.2:3b`, um modelo pequeno que gera as respostas e roda até em CPU, e o `nomic-embed-text`, especializado em transformar texto em vetores.

**Embeddings** são a peça que faz a busca por significado funcionar. Um modelo de embedding converte um pedaço de texto em uma lista de números (um vetor) que representa o significado daquele texto. Textos com sentido parecido geram vetores próximos no espaço. É isso que permite encontrar o trecho certo mesmo quando a pergunta usa palavras diferentes das que estão no documento.

**ChromaDB** é um banco de dados vetorial. Ele guarda os vetores gerados pelos embeddings e responde rápido à pergunta "quais são os trechos mais parecidos com este aqui?". É a memória pesquisável do assistente. No lab ele persiste em disco, então a indexação feita uma vez sobrevive a reinícios.

**LangChain** é a biblioteca que cola tudo: carrega os documentos, quebra em pedaços, chama o modelo de embedding, conversa com o ChromaDB e monta o prompt final. Ela poupa muito código de integração entre as peças.

**Streamlit** entrega a interface web em pouquíssimo código Python, sem front-end separado. É onde você digita a pergunta e vê a resposta com as fontes.

**Docker Compose** orquestra os dois contêineres (Ollama e a aplicação), cuida da ordem de subida e persiste os volumes. É o que torna o lab reproduzível em qualquer máquina com Docker.

## Arquitetura

O fluxo tem duas fases. A ingestão acontece uma vez, quando os documentos são indexados. A consulta acontece a cada pergunta.

```
  INGESTÃO (uma vez)                      CONSULTA (cada pergunta)

  docs/*.md ─┐                            pergunta do usuário
             │                                   │
        [ quebra em chunks ]                [ vira vetor ]
             │                                   │
        [ gera embeddings ]  ◄── Ollama ──►      │
             │                                   ▼
             ▼                            [ busca no ChromaDB ]
        [ ChromaDB ] ◄──────────────────► top-k trechos
                                                 │
                                                 ▼
                                    [ LLM monta a resposta ] ◄── Ollama
                                                 │
                                                 ▼
                                      resposta + fontes citadas
```

| Componente | Papel no fluxo | Onde roda |
|------------|----------------|-----------|
| Ollama | Serve o LLM e o modelo de embeddings | Contêiner `ollama` |
| Modelo de embeddings | Converte texto em vetor | Dentro do Ollama |
| ChromaDB | Guarda e busca vetores por similaridade | Volume no contêiner `app` |
| LLM (llama3.2) | Gera a resposta a partir do contexto | Dentro do Ollama |
| App Python | Ingestão, CLI e interface web | Contêiner `app` |

O diagrama animado abaixo mostra o pipeline completo em movimento, da ingestão dos documentos até a resposta citando a fonte.

<iframe src="/local-rag.html"
        width="100%"
        height="580"
        style="border:none; border-radius:10px; overflow:hidden; display:block; margin: 1.5rem 0;">
</iframe>

## O fluxo em detalhe

O mesmo pipeline visto como grafo deixa claro quem chama quem. O Ollama aparece nos dois lados, na ingestão gerando os embeddings e na consulta gerando a resposta.

{{< mermaid >}}
flowchart LR
  subgraph Ingestao[Ingestão · uma vez]
    D[Documentos<br/>.md .pdf .txt] --> C[Chunks]
    C --> E[Embeddings]
    E --> DB[(ChromaDB)]
  end
  subgraph Consulta[Consulta · cada pergunta]
    Q[Pergunta] --> R[Retrieval<br/>top-k similar]
    R --> P[Prompt + contexto]
    P --> L[LLM · llama3.2]
    L --> A[Resposta<br/>com fontes]
  end
  DB -.busca por similaridade.-> R
  O{{Ollama}} -.embeddings.-> E
  O -.geração.-> L
{{< /mermaid >}}

## A ingestão

A ingestão lê os documentos da pasta `docs/`, quebra cada um em pedaços menores, gera os embeddings e grava no ChromaDB. A quebra em pedaços (chunking) importa mais do que parece. Um documento inteiro é grande demais para caber no contexto do modelo e, pior, dilui o significado. Um chunk de tamanho médio, com uma pequena sobreposição entre pedaços vizinhos, mantém cada trecho coeso sem cortar uma ideia no meio.

```python
splitter = RecursiveCharacterTextSplitter(
    chunk_size=800,
    chunk_overlap=120,
    separators=["\n## ", "\n### ", "\n\n", "\n", ". ", " "],
)
chunks = splitter.split_documents(docs)

store = get_vectorstore()
store.add_documents(chunks)
```

A sobreposição de 120 caracteres garante que uma informação que fica na fronteira entre dois pedaços apareça inteira em pelo menos um deles. Os separadores dizem ao splitter para preferir cortar em quebras naturais (títulos, parágrafos) antes de cortar no meio de uma frase.

## A consulta

Na consulta, a pergunta passa pelo mesmo modelo de embedding e vira um vetor. O ChromaDB devolve os quatro trechos mais próximos, que são concatenados como contexto e enviados ao modelo dentro de um prompt que dá a regra do jogo.

```python
docs = store.similarity_search(pergunta, k=4)
contexto = montar_contexto(docs)
prompt = PROMPT_TEMPLATE.format(contexto=contexto, pergunta=pergunta)
resposta = llm.invoke(prompt).content
```

O prompt instrui o modelo a responder somente com base no contexto e a dizer que não encontrou a informação quando ela não está nos trechos. Essa instrução é o que separa um assistente confiável de um gerador de respostas plausíveis. Sem ela, o modelo preenche a lacuna com o que parece certo, e num contexto de runbook isso é perigoso.

## Executando o lab

Pré-requisito é só Docker e Docker Compose. Para subir tudo:

```bash
docker compose up --build
```

Na primeira vez o Ollama baixa os dois modelos (alguns GB) e a ingestão roda automaticamente pelo entrypoint, de forma idempotente: se o banco vetorial já existe, a indexação é pulada. Depois a interface fica em `http://localhost:8501`.

Antes de confiar na interface, vale um teste rápido pela linha de comando para ver o assistente respondendo e citando a fonte:

```bash
docker compose run --rm app python rag.py "como faço o rollback de um deploy?"
```

A resposta esperada aponta o `kubectl rollout undo` e cita `runbook-deploy.md` como fonte, exatamente o trecho que está na documentação. Se você perguntar algo que não está em nenhum runbook, o assistente responde que não encontrou a informação, em vez de inventar.

## Idempotência da ingestão

A ingestão foi feita para poder rodar de novo sem estragar nada. O entrypoint só indexa quando o banco está vazio, e a reindexação manual é um comando explícito:

```bash
docker compose run --rm app python ingest.py
```

Isso segue a mesma lógica de qualquer automação de infraestrutura bem feita: rodar duas vezes deve levar ao mesmo estado, sem duplicar dados nem quebrar o que já funcionava. Quando você troca os documentos em `docs/`, roda a reindexação e o assistente passa a responder com o conteúdo novo.

## Para que serve no mercado

Esse padrão está em todo lugar hoje, com nomes diferentes. Um time de SRE aponta o RAG para a base de runbooks e transforma a documentação de incidente em algo consultável em linguagem natural durante a madrugada. Um time de suporte aponta para a base de conhecimento e reduz o tempo de primeira resposta. Uma área de compliance aponta para políticas internas e responde dúvidas de auditoria citando o documento exato.

A versão local tem um apelo específico: privacidade. Muita documentação interna não pode ser enviada para uma API de terceiros por questão contratual ou regulatória. Rodando o modelo na própria infraestrutura, o dado nunca sai do perímetro. É a diferença entre poder usar IA sobre a documentação sensível e não poder.

## Conclusão

O que esse lab mostra não é um modelo mais inteligente, é um jeito melhor de usar um modelo que você já tem. A inteligência aqui está na arquitetura: separar a recuperação da geração, ancorar a resposta em fontes reais e instruir o modelo a admitir o que não sabe. Isso transforma um gerador de texto genérico em um assistente que responde sobre o seu material específico e mostra de onde tirou cada afirmação.

E o fato de tudo caber em dois contêineres, sem custo de API e sem dado saindo da máquina, tira a IA do território de prova de conceito cara e coloca ela como uma ferramenta que qualquer time pode subir num sábado à tarde e apontar para a própria documentação.

## Referências

- Ollama: https://github.com/ollama/ollama
- ChromaDB: https://github.com/chroma-core/chroma
- LangChain: https://python.langchain.com
- Nomic Embed: https://ollama.com/library/nomic-embed-text
