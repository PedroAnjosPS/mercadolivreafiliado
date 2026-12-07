# ConecFerta: vitrine de ofertas (Mercado Livre + Shopee)

Site 100% estático (só HTML, CSS e JavaScript), publicado no GitHub Pages.
**Não precisa de servidor próprio.** As ofertas ficam num arquivo de dados
(`dados/produtos.json`) que o próprio GitHub atualiza sozinho, de tempos em tempos.

---

## 1. Como o site funciona (visão geral)

```
 Você edita (de vez em quando)          GitHub Actions (automático, a cada 6h)        Site (GitHub Pages)
 ─────────────────────────────          ──────────────────────────────────────        ───────────────────
 dados/mercadolivre.json  ─┐
 dados/shopee.json        ─┼──►  scripts/atualizar-ofertas.mjs  ──►  dados/produtos.json  ──►  js/script.js
 dados/shopee-config.json ─┘      (usa as chaves guardadas nos                        mostra os cards
                                   GitHub Secrets)
```

- `index.html`, `style/style.css`, `js/script.js`: o site. Você **não** precisa mexer neles para trocar produtos.
- `dados/produtos.json` e `dados/produtos.js`: **gerados automaticamente**. É o que o site lê. Não edite à mão.
- `dados/mercadolivre.json`: sua lista de produtos do Mercado Livre, com seus links de afiliado.
- `dados/shopee.json`: lista manual da Shopee (opcional).
- `dados/shopee-config.json`: palavras-chave para a busca automática na Shopee.
- `.github/workflows/atualizar-ofertas.yml`: o "robô" que roda no GitHub.
- `imgs/conecferta-logo.svg` e `imgs/conecferta-icone.svg`: logo e ícone da marca.

---

## 2. Dá para fazer sem back-end? Sim, com uma ressalva honesta

**Por que o navegador não busca as ofertas direto das lojas?**

1. **Chaves secretas.** As APIs de afiliado pedem uma chave secreta. Tudo que está no
   front-end (o site) qualquer visitante consegue ver (é só abrir o "Inspecionar").
   Se a chave estiver no site, alguém pode copiá-la e usar em seu nome.
2. **CORS.** As APIs das lojas não permitem ser chamadas de dentro de outro site pelo
   navegador (o navegador bloqueia a resposta). Isso se chama política de CORS.

**A solução sem servidor:** o **GitHub Actions** é um computador emprestado pelo GitHub
que roda um script num horário marcado. Ele busca as ofertas usando as chaves guardadas
em **GitHub Secrets** (cofre do GitHub, ninguém vê), gera o `produtos.json` e salva no
repositório. O site só lê esse arquivo pronto. Nenhuma chave vai para o navegador.

---

## 3. O que é automático e o que continua manual

### Shopee: pode ser **totalmente automático** ✅

A Shopee tem a **Affiliate Open API** (painel em `affiliate.shopee.com.br`, seção *Open API*).
A busca de produtos dessa API já devolve o campo `offerLink`, que é **o seu link de afiliado
pronto**. Ou seja: o robô consegue achar ofertas *e* gerar o link com a sua comissão sozinho.

O que você precisa fazer **uma vez**:
1. No painel de afiliados da Shopee, solicitar acesso à **Open API**
   (pode ser preciso preencher um formulário e esperar aprovação).
2. Pegar o **App ID** e o **Secret**.
3. Cadastrar no GitHub como Secrets (passo 6 abaixo): `SHOPEE_APP_ID` e `SHOPEE_SECRET`.
4. Ajustar as palavras-chave em `dados/shopee-config.json`.

> ⚠️ O script foi escrito seguindo o formato público da API (GraphQL `productOfferV2` com
> assinatura SHA256). Ele ainda **não foi testado com uma chave real**. No primeiro uso, veja
> o log na aba *Actions*; se aparecer erro de assinatura ou de campo, compare com a
> documentação que aparece no seu painel da Shopee (ela pode mudar).

Enquanto não tiver a API, você pode colar produtos à mão em `dados/shopee.json`
(link gerado no painel de afiliados: `s.shopee.com.br/...`).

### Mercado Livre: o **link de afiliado continua manual** ⚠️

Sendo bem honesto: o programa de afiliados do Mercado Livre **não oferece uma API pública
para gerar os links `meli.la`**. Eles são criados pela ferramenta **"Gerador de links"** no
portal de afiliados (ou pela barra de afiliado ao navegar logado). Por isso:

- **Manual (sempre):** escolher o produto e gerar o link `meli.la` no Gerador de links,
  depois colar em `dados/mercadolivre.json`.
- **Automático (opcional):** atualizar **preço, foto e se o anúncio ainda está ativo**.
  Para isso, preencha o campo `"id"` do produto com o código do anúncio (`MLB` + números,
  aparece no endereço da página do produto, ex.: `MLB1234567890`) e crie um app em
  `developers.mercadolivre.com.br` para obter `ML_CLIENT_ID` e `ML_CLIENT_SECRET`.
  Anúncios pausados/encerrados somem do site automaticamente.

> ⚠️ O Mercado Livre vem restringindo o acesso da API a dados de anúncios (muitas chamadas
> passaram a exigir token, e algumas retornam erro 403). Por isso essa parte é "melhor
> esforço": se a API recusar, o script **mantém os dados que você digitou** e o site continua
> funcionando. Nunca use "raspagem" (copiar o HTML das páginas do ML): isso é contra os termos
> de uso e quebra com frequência.

**Resumo:**

| | Mercado Livre | Shopee |
|---|---|---|
| Encontrar ofertas sozinho | ❌ (você escolhe) | ✅ pela Open API |
| Gerar link de afiliado sozinho | ❌ (Gerador de links) | ✅ (`offerLink`) |
| Atualizar preço/foto sozinho | ⚠️ opcional, depende da API | ✅ |
| Chaves necessárias | `ML_CLIENT_ID`, `ML_CLIENT_SECRET` (opcional) | `SHOPEE_APP_ID`, `SHOPEE_SECRET` |

---

## 4. Jeito fácil: o Assistente de ofertas ⭐

Na pasta do projeto, dê **dois cliques em `assistente.cmd`**. Não precisa instalar nada.

```
==================== ConecFerta - Assistente ====================
  1. Adicionar produtos (colar links de afiliado)
  2. Atualizar preços do Mercado Livre
  3. Remover um produto
  4. Abrir a vitrine para conferir
  5. Salvar no Git (commit) e enviar
  0. Sair
```

**Seu trabalho fica só nisto:**

1. Navegue pelo Mercado Livre normalmente (logado na sua conta), por exemplo pela página de ofertas.
2. Achou um produto bom? Use **Compartilhar** da barra de afiliado (ou o Gerador de links) e copie o link `meli.la/...`.
3. No assistente, opção **1**, cole os links (um por linha, ou vários na mesma linha). Enter numa linha vazia termina.
4. O assistente abre cada link como um visitante (**sem usar sua senha**) e preenche sozinho:
   **nome, preço, preço antigo (desconto) e foto em alta resolução**.
5. Opção **4** para conferir, opção **5** para fazer o commit e enviar para o GitHub.

**Opção 2 (atualizar preços):** reconfere todos os produtos do Mercado Livre e corrige preços e descontos.
Se um link não levar mais ao produto (anúncio acabou), ele avisa e você remove pela opção 3.

**Shopee no assistente:** cole o link gerado no app ou no painel (`s.shopee.com.br/...`, `shp.ee/...`,
`shope.ee/...` ou o link longo `shopee.com.br/...?utm_source=an_...`). O assistente:

1. Confere para onde o link aponta e **reconhece o produto e a sua etiqueta de afiliado** (`an_...`).
   Se o link não tiver a etiqueta, ele avisa, porque sem ela você não ganha comissão.
2. **Com as chaves da Open API:** busca nome, preço, desconto e foto sozinho, pela API oficial.
3. **Sem as chaves:** abre o produto no seu navegador e pergunta nome, preço, preço antigo e o
   endereço da foto (botão direito na foto > "Copiar endereço da imagem").

> Por que não lê a página sozinho, como no Mercado Livre? A Shopee bloqueia programas que tentam
> ler a página do produto (responde "403 proibido"). O assistente respeita esse bloqueio: burlar
> a proteção do site poderia até causar problemas com a sua conta de afiliado.

**Para o assistente usar a Open API no seu PC:** crie, na pasta do projeto, um arquivo
`config.local.json` com as suas chaves:

```json
{ "SHOPEE_APP_ID": "seu app id", "SHOPEE_SECRET": "seu secret" }
```

Esse arquivo está no `.gitignore`: ele **nunca** vai para o GitHub. Com ele, a opção 2 também
passa a atualizar os preços da Shopee.

Também dá para usar sem o menu, no PowerShell:

```powershell
.\scripts\assistente.ps1 -AtualizarPrecos
```

---

## 5. Jeito manual: editar o arquivo à mão

1. Entre no portal de afiliados do Mercado Livre e abra o **Gerador de links**.
2. Cole o endereço do produto e copie o link gerado (`https://meli.la/...`).
3. Abra `dados/mercadolivre.json` e copie um bloco existente, trocando os dados:

```json
{
  "id": "MLB1234567890",
  "titulo": "Nome do produto",
  "preco": 99.90,
  "precoOriginal": 129.90,
  "imagem": "https://http2.mlstatic.com/....webp",
  "link": "https://meli.la/SEU_LINK"
}
```

- `id`: opcional (deixe `""` se não souber).
- `precoOriginal`: preço "de" (riscado). Use `null` se não houver desconto.
- `imagem`: clique com o botão direito na foto do produto > "Copiar endereço da imagem".
- **Atenção às vírgulas:** entre um bloco `{ }` e outro vai vírgula; depois do último, não.
  Se errar, o robô avisa na aba Actions e o site continua com a lista anterior.

4. Salve, faça commit e push. O robô roda sozinho e atualiza o `produtos.json`.

> Segurança: o script e o site **só aceitam links `https` dos domínios das lojas**
> (`meli.la`, `mercadolivre.com.br`, `shopee.com.br`, `s.shopee.com.br`, `shp.ee`).
> Qualquer outro link é ignorado.

---

## 6. Como cadastrar as chaves no GitHub Secrets

1. No GitHub, abra o repositório > **Settings** > **Secrets and variables** > **Actions**.
2. Clique em **New repository secret**.
3. Crie um de cada vez (nome exatamente assim):
   - `SHOPEE_APP_ID`
   - `SHOPEE_SECRET`
   - `ML_CLIENT_ID` (opcional)
   - `ML_CLIENT_SECRET` (opcional)

**Nunca** coloque essas chaves em arquivos do projeto, nem no `script.js`.

Para rodar o robô na hora, sem esperar: aba **Actions** > **Atualizar ofertas** > **Run workflow**.

Se o site não atualizar depois que o robô salvar um novo `produtos.json`, vá em
**Settings** > **Pages** e confira se a publicação está a partir da branch `main`.

---

## 7. Testar no seu computador

É só abrir o `index.html` com dois cliques. As ofertas vêm do arquivo `dados/produtos.js`
(a mesma informação do `produtos.json`, num formato que o navegador aceita ler direto do disco).
Os dois arquivos são gerados juntos pelo robô; não edite nenhum deles à mão.

Para rodar o robô no seu PC (opcional), instale o Node.js 20+ e, no PowerShell, na pasta do projeto:

```powershell
node scripts/atualizar-ofertas.mjs
```

---

## 8. Marca e direitos

- A logo **ConecFerta** (`imgs/conecferta-logo.svg`) é original, desenhada em SVG para este projeto.
- As logos do Mercado Livre foram removidas. O site cita "Mercado Livre" e "Shopee" só em
  texto, para dizer de qual loja é cada oferta (uso informativo).
- O rodapé tem o aviso de links de afiliado, que é uma boa prática de transparência
  (recomendada pelo CONAR para publicidade e normalmente pedida nos termos dos programas de afiliados).
- As fotos dos produtos vêm das próprias lojas, como acontece em qualquer vitrine de afiliado.
