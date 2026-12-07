<div align="center">

<img src="imgs/conecferta-logo.svg" alt="ConecFerta" width="340">

### Ofertas conectadas a você

Vitrine de ofertas do **Mercado Livre** e da **Shopee**, com links de afiliado,
feita só com front-end e publicada de graça no GitHub Pages.

**[🔗 Ver o site no ar](https://pedroanjosps.github.io/mercadolivreafiliado/)**

![HTML](https://img.shields.io/badge/HTML5-7C83EA?style=flat-square&logo=html5&logoColor=white)
![CSS](https://img.shields.io/badge/CSS3-7C83EA?style=flat-square&logo=css3&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-7C83EA?style=flat-square&logo=javascript&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-B49AF5?style=flat-square&logo=githubactions&logoColor=white)
![GitHub Pages](https://img.shields.io/badge/GitHub%20Pages-B49AF5?style=flat-square&logo=github&logoColor=white)

</div>

---

## 📑 Sumário

- [Sobre o projeto](#-sobre-o-projeto)
- [Funcionalidades](#-funcionalidades)
- [Como funciona](#️-como-funciona)
- [Estrutura de pastas](#-estrutura-de-pastas)
- [Como adicionar ofertas](#-como-adicionar-ofertas)
- [Atualização automática](#-atualização-automática)
- [Rodando no seu computador](#-rodando-no-seu-computador)
- [Identidade visual](#-identidade-visual)
- [Avisos](#️-avisos)

---

## 💜 Sobre o projeto

A **ConecFerta** reúne achados e promoções do Mercado Livre e da Shopee num só lugar.
Todo produto leva para a loja usando **o meu link de afiliado**: quem compra por ele não paga
nada a mais, e eu recebo uma pequena comissão.

O site **não precisa de servidor (back-end)**: é só HTML, CSS e JavaScript. As ofertas ficam
num arquivo de dados, atualizado por um assistente no computador e por um robô do GitHub.

## ✨ Funcionalidades

| | |
|---|---|
| 🛍️ **Duas lojas** | Produtos do Mercado Livre e da Shopee na mesma vitrine |
| 🔎 **Busca** | Encontra produtos pelo nome, ignorando acentos |
| 🏷️ **Filtro por loja** | Botões *Todas*, *Mercado Livre* e *Shopee* |
| 💸 **Selo de desconto** | Mostra o preço antigo riscado e a % de desconto |
| 📐 **Cards padronizados** | Todos os cards, fotos e áreas de texto têm o mesmo tamanho |
| 📱 **Responsivo** | Funciona bem no celular e no computador |
| 🤖 **Assistente de ofertas** | Cole só o link de afiliado e ele preenche nome, preço e foto |
| ⏰ **Atualização automática** | Robô do GitHub Actions roda a cada 6 horas |
| 🔒 **Seguro** | Só aceita links `https` das lojas; nenhuma chave fica no site |

## ⚙️ Como funciona

```mermaid
flowchart LR
    A["👤 Você copia o link<br/>de afiliado (meli.la)"] --> B["🤖 assistente.cmd<br/>lê nome, preço e foto"]
    B --> C["📄 dados/mercadolivre.json<br/>dados/shopee.json"]
    D["⏰ GitHub Actions<br/>(a cada 6h)"] --> E
    C --> E["📦 dados/produtos.json<br/>dados/produtos.js"]
    E --> F["🌐 Vitrine no GitHub Pages"]
```

1. **Você** escolhe os produtos e copia o seu link de afiliado.
2. O **assistente** abre o link (sem login, como um visitante) e lê nome, preço, desconto e foto.
3. Tudo vai para os arquivos em `dados/`, e a vitrine lê o `produtos.js` / `produtos.json`.
4. O **GitHub Actions** pode buscar ofertas da Shopee sozinho pela API oficial (quando as chaves forem cadastradas).

## 📁 Estrutura de pastas

```
📦 mercadolivreafiliado
 ┣ 📄 index.html                 → página da vitrine
 ┣ 📂 style/style.css            → visual (cores em variáveis no topo)
 ┣ 📂 js/script.js               → monta os cards, busca e filtros
 ┣ 📂 imgs/                      → logo e ícone da ConecFerta (SVG)
 ┣ 📂 dados/
 ┃ ┣ 📄 mercadolivre.json        → seus produtos do Mercado Livre
 ┃ ┣ 📄 shopee.json              → seus produtos da Shopee (manual)
 ┃ ┣ 📄 shopee-config.json       → palavras-chave da busca automática na Shopee
 ┃ ┣ 📄 produtos.json            → gerado automaticamente (não editar)
 ┃ ┗ 📄 produtos.js              → gerado automaticamente (não editar)
 ┣ 📂 scripts/
 ┃ ┣ 📄 assistente.ps1           → assistente de ofertas (PowerShell)
 ┃ ┗ 📄 atualizar-ofertas.mjs    → robô usado pelo GitHub Actions (Node.js)
 ┣ 📂 .github/workflows/         → agendamento do robô
 ┣ ▶️ assistente.cmd             → atalho: dois cliques para abrir o assistente
 ┗ 📘 LEIA-ME.md                 → guia completo, passo a passo
```

## 🛒 Como adicionar ofertas

### Jeito fácil: assistente ⭐

1. Dê **dois cliques em `assistente.cmd`**. Não precisa instalar nada.
2. Escolha a opção **1** e cole os links de afiliado (`meli.la/...` ou `s.shopee.com.br/...`).
3. Confira com a opção **4** e salve com a opção **5** (commit e envio para o GitHub).

```
  1. Adicionar produtos (colar links de afiliado)
  2. Atualizar preços do Mercado Livre
  3. Remover um produto
  4. Abrir a vitrine para conferir
  5. Salvar no Git (commit) e enviar
```

> 💡 No Mercado Livre, o assistente preenche tudo sozinho. Na Shopee, ele reconhece o produto e
> a sua etiqueta de afiliado pelo link; os dados vêm da Open API (se as chaves estiverem em
> `config.local.json`) ou ele abre o produto no navegador e pergunta nome, preço e foto.

### Jeito manual

Edite `dados/mercadolivre.json` ou `dados/shopee.json` seguindo o modelo que já está no arquivo.
O passo a passo está no [LEIA-ME.md](LEIA-ME.md).

## 🔄 Atualização automática

| | Mercado Livre | Shopee |
|---|:---:|:---:|
| Encontrar ofertas sozinho | ❌ você escolhe | ✅ Open API |
| Gerar o link de afiliado sozinho | ❌ Gerador de links | ✅ `offerLink` da API |
| Atualizar preço e foto | ✅ pelo assistente | ✅ Open API |

- O programa de afiliados do Mercado Livre **não tem API pública** para gerar links `meli.la`,
  por isso o link continua sendo copiado à mão.
- A Shopee tem a **Affiliate Open API**, que já devolve o link de afiliado pronto. Para ligar,
  cadastre `SHOPEE_APP_ID` e `SHOPEE_SECRET` em
  **Settings → Secrets and variables → Actions** (veja o [LEIA-ME.md](LEIA-ME.md)).
- 🔐 As chaves ficam **só nos GitHub Secrets**, nunca no código do site.

## 💻 Rodando no seu computador

Abra o `index.html` com dois cliques: a vitrine já funciona direto do disco.

Para usar o robô do GitHub no seu PC (opcional), instale o [Node.js](https://nodejs.org/) 20 ou mais novo e rode:

```powershell
node scripts/atualizar-ofertas.mjs
```

## 🎨 Identidade visual

<img src="imgs/conecferta-icone.svg" alt="Ícone ConecFerta" width="64" align="right">

A logo é **original**: uma etiqueta de preço com o símbolo de porcentagem e um brilho,
sobre um degradê lilás puxando para o azul.

| Cor | Código | Uso |
|---|---|---|
| ![](https://img.shields.io/badge/-%20-7C83EA?style=flat-square) | `#7C83EA` | Cor principal (roxo-azulado) |
| ![](https://img.shields.io/badge/-%20-B49AF5?style=flat-square) | `#B49AF5` | Destaques e descontos (lilás) |
| ![](https://img.shields.io/badge/-%20-2E2B5F?style=flat-square) | `#2E2B5F` | Textos (índigo escuro) |
| ![](https://img.shields.io/badge/-%20-F6F5FF?style=flat-square) | `#F6F5FF` | Fundo (lavanda clarinha) |

Para mudar as cores do site inteiro, altere as variáveis no topo de `style/style.css`.

## ⚠️ Avisos

- Este site contém **links de afiliado**: posso receber comissão pelas compras, sem custo extra para quem compra.
- Preços e disponibilidade podem mudar a qualquer momento. Confira sempre na página da loja.
- *Mercado Livre* e *Shopee* são marcas de seus respectivos donos. A ConecFerta é um projeto
  independente, que participa dos programas de afiliados dessas lojas e não tem outro vínculo com elas.

<div align="center">

---

Feito com 💜 por [@PedroAnjosPS](https://github.com/PedroAnjosPS)

</div>
