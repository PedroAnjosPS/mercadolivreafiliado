// =========================================================
// ConecFerta — carrega as ofertas do arquivo dados/produtos.json
// Este arquivo NÃO precisa ser editado para trocar produtos:
// os produtos ficam em dados/ (veja o LEIA-ME.md).
// =========================================================

const ARQUIVO_DADOS = "dados/produtos.json";

const NOMES_LOJAS = {
    mercadolivre: "Mercado Livre",
    shopee: "Shopee"
};

// Só aceitamos links seguros (https) destas lojas
const DOMINIOS_PERMITIDOS = [
    "meli.la", "mercadolivre.com.br", "mercadolivre.com", "mercadolibre.com",
    "shopee.com.br", "s.shopee.com.br", "shp.ee", "shope.ee"
];

let todosProdutos = [];
let lojaSelecionada = "todas";
let textoBusca = "";

function linkSeguro(url) {
    try {
        const u = new URL(url);
        const host = u.hostname.toLowerCase();
        return u.protocol === "https:" &&
            DOMINIOS_PERMITIDOS.some(d => host === d || host.endsWith("." + d));
    } catch {
        return false;
    }
}

function imagemSegura(url) {
    try {
        return new URL(url).protocol === "https:";
    } catch {
        return false;
    }
}

function formatarPreco(valor) {
    return Number(valor).toLocaleString("pt-BR", { style: "currency", currency: "BRL" });
}

// Remove acentos e deixa minúsculo, para a busca achar "eletrica" e "elétrica"
function normalizar(texto) {
    return String(texto).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
}

// Cria o card com elementos do DOM (sem innerHTML), evitando que um título
// vindo de uma API consiga injetar código na página.
function criarCard(produto) {
    const card = document.createElement("a");
    card.className = "card";
    card.href = produto.link;
    card.target = "_blank";
    // "sponsored" avisa ao Google que é link de afiliado
    card.rel = "sponsored noopener noreferrer";

    const selo = document.createElement("span");
    selo.className = "selo-loja " + produto.loja;
    selo.textContent = NOMES_LOJAS[produto.loja] || produto.loja;
    card.appendChild(selo);

    const temDesconto = produto.precoOriginal && produto.precoOriginal > produto.preco;
    if (temDesconto) {
        const desconto = Math.round((1 - produto.preco / produto.precoOriginal) * 100);
        if (desconto > 0) {
            const seloDesc = document.createElement("span");
            seloDesc.className = "selo-desconto";
            seloDesc.textContent = `-${desconto}%`;
            card.appendChild(seloDesc);
        }
    }

    const caixaImg = document.createElement("div");
    caixaImg.className = "card-imagem";
    const img = document.createElement("img");
    img.src = produto.imagem;
    img.alt = produto.titulo;
    img.loading = "lazy";
    img.referrerPolicy = "no-referrer";
    caixaImg.appendChild(img);
    card.appendChild(caixaImg);

    const info = document.createElement("div");
    info.className = "card-info";

    const titulo = document.createElement("h3");
    titulo.textContent = produto.titulo;
    titulo.title = produto.titulo; // nome completo ao passar o mouse
    info.appendChild(titulo);

    // A linha do preço antigo sempre existe (fica invisível sem desconto),
    // para todos os cards terem a mesma altura.
    const precos = document.createElement("div");
    precos.className = "card-precos";

    const antigo = document.createElement("span");
    antigo.className = "preco-antigo";
    if (temDesconto) {
        antigo.textContent = formatarPreco(produto.precoOriginal);
    } else {
        antigo.classList.add("vazio");
        antigo.textContent = " ";
        antigo.setAttribute("aria-hidden", "true");
    }
    precos.appendChild(antigo);

    const preco = document.createElement("span");
    preco.className = "preco";
    preco.textContent = formatarPreco(produto.preco);
    precos.appendChild(preco);
    info.appendChild(precos);

    const ver = document.createElement("span");
    ver.className = "ver-oferta";
    ver.textContent = "Ver oferta →";
    info.appendChild(ver);

    card.appendChild(info);
    return card;
}

function renderizar() {
    const lista = document.getElementById("lista-produtos");
    const status = document.getElementById("status");
    const busca = normalizar(textoBusca.trim());

    const filtrados = todosProdutos.filter(p =>
        (lojaSelecionada === "todas" || p.loja === lojaSelecionada) &&
        (!busca || normalizar(p.titulo).includes(busca))
    );

    lista.replaceChildren(...filtrados.map(criarCard));

    if (todosProdutos.length === 0) {
        status.textContent = "Nenhuma oferta disponível no momento. Volte mais tarde!";
    } else if (filtrados.length === 0) {
        status.textContent = "Nenhuma oferta encontrada com esse filtro.";
    } else {
        status.textContent = `${filtrados.length} oferta(s) encontrada(s)`;
    }
}

async function carregarProdutos() {
    const status = document.getElementById("status");
    try {
        // 1º: dados/produtos.js (carregado no index.html) — funciona até em file://
        // 2º: se ele não existir, tenta ler dados/produtos.json
        let dados = window.CONECFERTA_DADOS;
        if (!dados) {
            const resposta = await fetch(ARQUIVO_DADOS, { cache: "no-cache" });
            if (!resposta.ok) throw new Error("HTTP " + resposta.status);
            dados = await resposta.json();
        }

        todosProdutos = (dados.produtos || []).filter(p =>
            p && p.titulo && Number(p.preco) > 0 &&
            linkSeguro(p.link) && imagemSegura(p.imagem)
        );

        if (dados.atualizadoEm) {
            const data = new Date(dados.atualizadoEm);
            document.getElementById("atualizado-em").textContent =
                "Ofertas atualizadas em " + data.toLocaleString("pt-BR");
        }
        renderizar();
    } catch (erro) {
        console.error("Erro ao carregar ofertas:", erro);
        status.textContent = "Não foi possível carregar as ofertas agora. Tente recarregar a página.";
    }
}

// Filtros por loja
document.querySelectorAll(".filtro").forEach(botao => {
    botao.addEventListener("click", () => {
        document.querySelectorAll(".filtro").forEach(b => b.classList.remove("ativo"));
        botao.classList.add("ativo");
        lojaSelecionada = botao.dataset.loja;
        renderizar();
    });
});

// Busca (ao enviar e enquanto digita)
const campoBusca = document.getElementById("campo-busca");
document.getElementById("form-busca").addEventListener("submit", evento => {
    evento.preventDefault();
    textoBusca = campoBusca.value;
    renderizar();
});
campoBusca.addEventListener("input", () => {
    textoBusca = campoBusca.value;
    renderizar();
});

carregarProdutos();
