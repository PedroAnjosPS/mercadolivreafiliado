// =========================================================
// ConecFerta — gera dados/produtos.json
//
// Roda no GitHub Actions (ou no seu PC com Node 20+):
//   node scripts/atualizar-ofertas.mjs
//
// O que faz:
//  1. Lê a lista manual do Mercado Livre (dados/mercadolivre.json).
//     Se um produto tiver "id" (MLB...), tenta atualizar preço/foto pela API.
//  2. Lê a lista manual da Shopee (dados/shopee.json).
//  3. Se existirem SHOPEE_APP_ID e SHOPEE_SECRET (GitHub Secrets), busca
//     ofertas na Shopee Affiliate Open API. Essa API já devolve o link de
//     afiliado ("offerLink") pronto.
//  4. Junta tudo e grava dados/produtos.json (só se algo mudou).
//
// As chaves NUNCA ficam no código: vêm de variáveis de ambiente,
// preenchidas pelos GitHub Secrets.
// Se uma API falhar, o script mantém os dados manuais e não quebra o site.
// =========================================================

import { readFile, writeFile } from "node:fs/promises";
import { createHash } from "node:crypto";

const PASTA = new URL("../dados/", import.meta.url);
const SHOPEE_ENDPOINT = "https://open-api.affiliate.shopee.com.br/graphql";
const ML_API = "https://api.mercadolibre.com";

const DOMINIOS = {
    mercadolivre: ["meli.la", "mercadolivre.com.br", "mercadolivre.com", "mercadolibre.com"],
    shopee: ["shopee.com.br", "s.shopee.com.br", "shp.ee", "shope.ee"]
};

const log = (...a) => console.log("[ofertas]", ...a);

async function lerJson(nome, padrao) {
    try {
        return JSON.parse(await readFile(new URL(nome, PASTA), "utf8"));
    } catch (e) {
        if (e.code === "ENOENT") return padrao;
        throw new Error(`Erro ao ler dados/${nome}: ${e.message}`);
    }
}

function linkValido(url, loja) {
    try {
        const u = new URL(url);
        const host = u.hostname.toLowerCase();
        return u.protocol === "https:" &&
            DOMINIOS[loja].some(d => host === d || host.endsWith("." + d));
    } catch {
        return false;
    }
}

function numero(v) {
    const n = Number(v);
    return Number.isFinite(n) && n > 0 ? Math.round(n * 100) / 100 : null;
}

function limpar(p, loja, origem) {
    const preco = numero(p.preco);
    const precoOriginal = numero(p.precoOriginal);
    const item = {
        id: String(p.id || p.link),
        loja,
        titulo: String(p.titulo || "").trim(),
        preco,
        precoOriginal: precoOriginal && preco && precoOriginal > preco ? precoOriginal : null,
        imagem: String(p.imagem || ""),
        link: String(p.link || ""),
        origem
    };
    if (!item.titulo || !item.preco || !item.imagem.startsWith("https://")) {
        log(`Ignorado (dados incompletos): ${item.titulo || item.link}`);
        return null;
    }
    if (!linkValido(item.link, loja)) {
        log(`Ignorado (link não é de afiliado ${loja} / não é https): ${item.link}`);
        return null;
    }
    return item;
}

// ---------------- Mercado Livre ----------------

// Token opcional. O ML exige app cadastrado em developers.mercadolivre.com.br.
// Se não houver segredos, ou se o ML recusar, seguimos sem atualizar preços.
async function tokenMercadoLivre() {
    const { ML_CLIENT_ID, ML_CLIENT_SECRET } = process.env;
    if (!ML_CLIENT_ID || !ML_CLIENT_SECRET) return null;
    try {
        const r = await fetch(`${ML_API}/oauth/token`, {
            method: "POST",
            headers: { "Content-Type": "application/x-www-form-urlencoded", Accept: "application/json" },
            body: new URLSearchParams({
                grant_type: "client_credentials",
                client_id: ML_CLIENT_ID,
                client_secret: ML_CLIENT_SECRET
            })
        });
        if (!r.ok) {
            log(`Mercado Livre: não consegui token (HTTP ${r.status}). Sigo sem atualizar preços.`);
            return null;
        }
        return (await r.json()).access_token || null;
    } catch (e) {
        log("Mercado Livre: erro ao pedir token:", e.message);
        return null;
    }
}

async function atualizarMercadoLivre(lista) {
    const comId = lista.filter(p => /^ML[A-Z]\d+$/i.test(String(p.id || "").trim()));
    if (comId.length === 0) return lista;

    const token = await tokenMercadoLivre();
    const headers = token ? { Authorization: `Bearer ${token}` } : {};
    const porId = new Map();

    // A API aceita até 20 ids por chamada
    for (let i = 0; i < comId.length; i += 20) {
        const ids = comId.slice(i, i + 20).map(p => p.id.trim().toUpperCase()).join(",");
        try {
            const r = await fetch(`${ML_API}/items?ids=${ids}&attributes=id,title,price,original_price,status,pictures,thumbnail`, { headers });
            if (!r.ok) {
                log(`Mercado Livre: API respondeu HTTP ${r.status}. Mantendo dados manuais.`);
                continue;
            }
            for (const res of await r.json()) {
                if (res.code === 200 && res.body) porId.set(res.body.id, res.body);
            }
        } catch (e) {
            log("Mercado Livre: erro na API:", e.message);
        }
    }

    return lista.map(p => {
        const dado = porId.get(String(p.id || "").trim().toUpperCase());
        if (!dado) return p;
        if (dado.status && dado.status !== "active") {
            log(`Mercado Livre: ${p.id} não está ativo (${dado.status}); escondendo.`);
            return { ...p, _inativo: true };
        }
        const foto = dado.pictures?.[0]?.secure_url || p.imagem;
        return {
            ...p,
            preco: dado.price ?? p.preco,
            precoOriginal: dado.original_price ?? p.precoOriginal,
            imagem: foto,
            // o link de afiliado é sempre o seu, nunca o da API
            link: p.link
        };
    }).filter(p => !p._inativo);
}

// ---------------- Shopee ----------------

async function consultaShopee(query) {
    const { SHOPEE_APP_ID, SHOPEE_SECRET } = process.env;
    const corpo = JSON.stringify({ query });
    const timestamp = Math.floor(Date.now() / 1000);
    // Assinatura exigida pela Shopee: SHA256(AppId + Timestamp + Corpo + Secret)
    const assinatura = createHash("sha256")
        .update(`${SHOPEE_APP_ID}${timestamp}${corpo}${SHOPEE_SECRET}`)
        .digest("hex");

    const r = await fetch(SHOPEE_ENDPOINT, {
        method: "POST",
        headers: {
            "Content-Type": "application/json",
            Authorization: `SHA256 Credential=${SHOPEE_APP_ID}, Timestamp=${timestamp}, Signature=${assinatura}`
        },
        body: corpo
    });
    const json = await r.json().catch(() => ({}));
    if (!r.ok || json.errors) {
        throw new Error(`HTTP ${r.status} ${JSON.stringify(json.errors || json).slice(0, 300)}`);
    }
    return json.data;
}

async function buscarShopee(config) {
    if (!process.env.SHOPEE_APP_ID || !process.env.SHOPEE_SECRET) {
        log("Shopee: SHOPEE_APP_ID/SHOPEE_SECRET não configurados. Usando só a lista manual.");
        return [];
    }
    const palavras = config.palavrasChave || [];
    const limite = Math.min(Math.max(Number(config.porPalavra) || 4, 1), 50);
    const ordem = Number(config.ordenacao) || 2;
    const resultado = [];

    for (const palavra of palavras) {
        const query = `{
  productOfferV2(keyword: ${JSON.stringify(String(palavra))}, sortType: ${ordem}, page: 1, limit: ${limite}) {
    nodes { itemId productName priceMin priceDiscountRate imageUrl offerLink }
  }
}`;
        try {
            const dados = await consultaShopee(query);
            const nodes = dados?.productOfferV2?.nodes || [];
            log(`Shopee: "${palavra}" → ${nodes.length} produto(s)`);
            for (const n of nodes) {
                const preco = numero(n.priceMin);
                const desconto = Number(n.priceDiscountRate) || 0;
                resultado.push({
                    id: `shopee-${n.itemId}`,
                    titulo: n.productName,
                    preco,
                    precoOriginal: preco && desconto > 0 && desconto < 100 ? preco / (1 - desconto / 100) : null,
                    imagem: n.imageUrl,
                    link: n.offerLink // link de afiliado gerado pela própria Shopee
                });
            }
        } catch (e) {
            log(`Shopee: erro ao buscar "${palavra}":`, e.message);
        }
    }
    return resultado.slice(0, Number(config.maximoTotal) || 24);
}

// ---------------- Principal ----------------

async function main() {
    const ml = await lerJson("mercadolivre.json", { produtos: [] });
    const shopeeManual = await lerJson("shopee.json", { produtos: [] });
    const shopeeConfig = await lerJson("shopee-config.json", {});
    const anterior = await lerJson("produtos.json", { produtos: [] });

    const mlAtualizado = await atualizarMercadoLivre(ml.produtos || []);
    const shopeeApi = await buscarShopee(shopeeConfig);

    const vistos = new Set();
    const produtos = [
        ...mlAtualizado.map(p => limpar(p, "mercadolivre", p.id ? "manual+api" : "manual")),
        ...(shopeeManual.produtos || []).map(p => limpar(p, "shopee", "manual")),
        ...shopeeApi.map(p => limpar(p, "shopee", "api"))
    ].filter(p => p && !vistos.has(p.id) && vistos.add(p.id));

    // Proteção: se tudo falhar e a lista ficar vazia, não apaga o que já existe
    if (produtos.length === 0 && (anterior.produtos || []).length > 0) {
        log("Nenhum produto gerado; mantendo o produtos.json anterior.");
        return;
    }

    const existeJs = await readFile(new URL("produtos.js", PASTA), "utf8").then(() => true, () => false);
    if (existeJs && JSON.stringify(produtos) === JSON.stringify(anterior.produtos)) {
        log(`Nada mudou (${produtos.length} produtos). Arquivo mantido.`);
        return;
    }

    const saida = { atualizadoEm: new Date().toISOString(), produtos };
    const json = JSON.stringify(saida, null, 2);
    await writeFile(new URL("produtos.json", PASTA), json + "\n", "utf8");
    // Mesma informação em .js: o site consegue ler até abrindo o index.html direto do disco
    await writeFile(new URL("produtos.js", PASTA),
        "// Arquivo gerado automaticamente por scripts/atualizar-ofertas.mjs — não edite à mão.\n" +
        "window.CONECFERTA_DADOS = " + json + ";\n", "utf8");
    log(`produtos.json e produtos.js gravados com ${produtos.length} produtos.`);
}

main().catch(e => {
    console.error("[ofertas] Falha:", e);
    process.exit(1);
});
