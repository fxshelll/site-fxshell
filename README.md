<img src="assets/banner.svg" alt="FXSHELL: labs de DevOps, cloud, automação, IA e segurança" width="100%" />

**Código-fonte do [fxshell.com.br](https://fxshell.com.br), meu portfólio de labs**
de DevOps, cloud, automação, IA e segurança, gerado com Hugo e publicado no GitHub Pages.

[![Site](https://img.shields.io/badge/site-fxshell.com.br-FF4FA3?style=for-the-badge&labelColor=0C080F)](https://fxshell.com.br)
[![Hugo](https://img.shields.io/badge/Hugo-0.152.2_extended-FF9800?style=for-the-badge&logo=hugo&logoColor=white&labelColor=0C080F)](https://github.com/gohugoio/hugo/releases/tag/v0.152.2)
[![Tema](https://img.shields.io/badge/tema-After_Dark-B9ADC0?style=for-the-badge&labelColor=0C080F)](themes/after-dark)
[![Deploy](https://img.shields.io/badge/deploy-GitHub_Pages-FF4FA3?style=for-the-badge&logo=github&logoColor=white&labelColor=0C080F)](https://github.com/fxshelll/fxshelll.github.io)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-fmatta-FF9800?style=for-the-badge&labelColor=0C080F)](https://www.linkedin.com/in/fmatta/)

---

<table>
<tr>
<td width="130" align="center" valign="top">
<img src="static/android-chrome-192x192.png" alt="Avatar do Felipe da Matta" width="104" />
</td>
<td valign="middle">

### Quem escreve

Sou o **Felipe da Matta** e trabalho na **IBM** com automação, DevOps, SRE e **inteligência artificial**,
principalmente agentes e RAG aplicados a operações. Aqui ficam os labs que monto para estudar e testar
ideias, com o código, os diagramas e o que aprendi em cada um, além dos meus writeups do Hack The Box e
de anotações sobre ferramentas de Linux, redes e segurança.

<sub>Este é um projeto pessoal, e o conteúdo não representa a posição da IBM.</sub>

</td>
</tr>
</table>

---

## Labs em destaque

<table>
<tr>
<td width="50%" valign="top">
<a href="https://fxshell.com.br/posts/rag-local-ollama-runbooks/"><img src="assets/labs/rag-local.png" alt="Terminal do lab de RAG local respondendo uma pergunta com a fonte" width="100%" /></a>

**[RAG local com Ollama](https://fxshell.com.br/posts/rag-local-ollama-runbooks/)**<br/>
Assistente que responde sobre os runbooks sem nenhum dado sair da máquina.<br/>
`Ollama` `ChromaDB` `Docker`
</td>
<td width="50%" valign="top">
<a href="https://fxshell.com.br/posts/wxo-galaxium-travels-agent/"><img src="assets/labs/watsonx-agente.png" alt="Conversa em que o agente consulta voos e faz uma reserva" width="100%" /></a>

**[Agente ReAct no watsonx Orchestrate](https://fxshell.com.br/posts/wxo-galaxium-travels-agent/)**<br/>
Agente que consulta uma API REST real e uma base RAG para reservar viagens.<br/>
`watsonx` `OpenAPI` `FastAPI`
</td>
</tr>
<tr>
<td valign="top">
<a href="https://fxshell.com.br/posts/ansible-cloud-cost-guardian/"><img src="assets/labs/finops-ansible.png" alt="Relatório de custos da nuvem por serviço" width="100%" /></a>

**[FinOps com Ansible e Azure CLI](https://fxshell.com.br/posts/ansible-cloud-cost-guardian/)**<br/>
Relatório automático de custos da nuvem, com alertas e inventário de recursos.<br/>
`Ansible` `Azure` `FinOps`
</td>
<td valign="top">
<a href="https://fxshell.com.br/posts/ansible-adf-migrate-s3-azure/"><img src="assets/labs/s3-para-azure.png" alt="Fluxo de migração do S3 para o Azure Blob Storage" width="100%" /></a>

**[Migração de S3 para Azure Blob](https://fxshell.com.br/posts/ansible-adf-migrate-s3-azure/)**<br/>
Migração entre nuvens com o Data Factory criado e executado pelo Ansible.<br/>
`Ansible` `AWS` `Data Factory`
</td>
</tr>
<tr>
<td valign="top">
<a href="https://fxshell.com.br/posts/ansible-ssl-letsencrypt/"><img src="assets/labs/ssl-letsencrypt.png" alt="Fluxo de emissão de certificados para três sites" width="100%" /></a>

**[Certificados Let's Encrypt automáticos](https://fxshell.com.br/posts/ansible-ssl-letsencrypt/)**<br/>
Emissão e renovação de SSL para vários sites a partir de um job agendado.<br/>
`Ansible` `AWX` `Nginx`
</td>
<td valign="top">
<a href="https://fxshell.com.br/posts/terraform-azure-appgw/"><img src="assets/labs/azure-appgw.png" alt="Comparação entre Application Gateway e Load Balancer" width="100%" /></a>

**[Application Gateway com Terraform](https://fxshell.com.br/posts/terraform-azure-appgw/)**<br/>
Roteamento por caminho na camada 7, comparado com um Load Balancer.<br/>
`Terraform` `Azure` `Redes`
</td>
</tr>
</table>

Todos os labs e anotações estão em [fxshell.com.br/posts](https://fxshell.com.br/posts/), e os writeups em
[fxshell.com.br/htb](https://fxshell.com.br/htb/).

---

## Índice

| Quero... | Seção |
|---|---|
| preparar uma máquina nova | [Preparar o ambiente](#preparar-o-ambiente) |
| escrever e publicar um lab | [Publicar um lab](#publicar-um-lab) |
| entender o que o deploy faz | [Como o deploy funciona](#como-o-deploy-funciona) |
| saber onde fica cada coisa | [Estrutura](#estrutura) |
| resolver um erro | [Problemas comuns](#problemas-comuns) |

---

## Preparar o ambiente

O `setup.sh` instala o Git, se faltar, e o Hugo na versão certa, clona o repositório e deixa o `public/` pronto:

```bash
curl -fsSL https://raw.githubusercontent.com/fxshelll/site-fxshell/master/setup.sh -o setup.sh
bash setup.sh
```

Para fazer só o clone, com o Hugo já instalado:

```bash
git clone --recurse-submodules https://github.com/fxshelll/site-fxshell
cd site-fxshell
git -C public checkout master
```

> [!IMPORTANT]
> Use o **Hugo 0.152.2 extended**. É a versão com que o site é gerado, e o tema é antigo, então uma versão
> diferente pode mudar ou quebrar as páginas.

---

## Publicar um lab

**1. Crie o post**

```bash
hugo new content posts/nome-do-lab.md
```

**2. Escreva o conteúdo** e coloque as imagens em `static/`. No texto, elas são chamadas pela raiz: `![Diagrama](/nome-do-lab.gif)`.

**3. Confira no navegador**, em `http://localhost:1313`. O `-D` mostra também os rascunhos.

```bash
hugo server -D --renderToMemory
```

**4. Troque para `draft: false`** no início do arquivo.

**5. Publique**

```bash
./deploy.sh
```

> [!WARNING]
> Os dois repositórios são públicos. Antes de publicar, troque senhas, tokens e chaves dos exemplos por
> `[senha removida]` ou por uma variável, mesmo quando forem de máquina de lab.

---

## Como o deploy funciona

São dois repositórios: este guarda o conteúdo, e o [`fxshelll.github.io`](https://github.com/fxshelll/fxshelll.github.io)
guarda o site gerado, ligado aqui como submódulo na pasta `public/`.

```mermaid
flowchart LR
    A[Post em<br/>content/] --> B[deploy.sh]
    B --> C{public/ pronto<br/>e na master?}
    C -- não --> X[Para e mostra<br/>como corrigir]
    C -- sim --> D[hugo gera<br/>o site]
    D --> E[Commit e push<br/>do public/]
    E --> F[GitHub Pages<br/>fxshell.com.br]
    E --> G[Commit e push<br/>do conteúdo]
```

O script para no primeiro erro. Se um commit ou push for recusado, ele avisa que o site pode não ter sido
atualizado, em vez de terminar como sucesso.

---

## Estrutura

```
site-fxshell/
├── content/
│   ├── posts/             labs e anotações
│   └── htb/               writeups do Hack The Box
├── static/                imagens, GIFs e diagramas dos posts
├── layouts/               ajustes sobre o tema (menu, busca, 404, mermaid)
├── themes/after-dark/     tema do site
├── public/                site gerado (submódulo do fxshelll.github.io)
├── assets/                imagens deste README
├── config.toml            configuração do Hugo
├── deploy.sh              gera e publica o site
└── setup.sh               prepara uma máquina nova
```

---

## Problemas comuns

| Sintoma | Causa | O que fazer |
|---|---|---|
| `A pasta public/ está vazia` | clone feito sem os submódulos | `git submodule update --init public && git -C public checkout master` |
| `public/ não está na branch master` | o submódulo ficou preso em um commit | `git -C public checkout master` |
| o post não aparece no site | está com `draft: true` | troque para `draft: false` e publique de novo |
| um post que virou rascunho continua no ar | o Hugo não apaga páginas antigas do `public/` | apague a pasta do post em `public/` e publique de novo |

---

## Licença

Este projeto segue a licença MIT. O tema [After Dark](themes/after-dark) tem licença própria,
em [`themes/after-dark/COPYING`](themes/after-dark/COPYING).
