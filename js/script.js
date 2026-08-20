// Gerando produtos
const produtos = [
    {
        "titulo": "Calça Alfaiataria Masculina Bengaline Skinny Premium",
        "preco": 62.99,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_989215-MLB110793790596_052026-F-calca-alfaiataria-masculina-bengaline-skinny-premium.webp",
        "linkAfiliado": "https://meli.la/1NixPWq"
    },
    {
        "titulo": "Camiseta Sepultura Roots",
        "preco": 69.90,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_942164-MLB91323956463_082025-F-camiseta-sepultura-roots.webp",
        "linkAfiliado": "https://meli.la/1KFcZHq"
    },
    {
        "titulo": "Cd Black Sabbath: Black Sabbath ",
        "preco": 37.90,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_644840-MLB72980554341_112023-F-cd-black-sabbath-black-sabbath.webp",
        "linkAfiliado": "https://meli.la/2DT958L"
    },
    {
        "titulo": "Smartphone Motorola Moto G06 - 128gb 4gb Ram + 8gb Ram Boost E Camera 50mp Com Ai Bateria De 5200 Mah Tela 6.9 - Azul Marinho",
        "preco": 719.10,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_657060-MLA104761778541_012026-F.webp",
        "linkAfiliado": "https://meli.la/1o3Fg71"
    },
    {
        "titulo": "Dark Lab coqueteleira 700 ",
        "preco": 19.90,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_784857-MLA99625616614_122025-F.webp",
        "linkAfiliado": "https://meli.la/2ferZ5t"
    },
    {
        "titulo": "Notebook Gamer Dell Alienware C7 16gb Rtx 4050 W11 - A35",
        "preco": 7029.05,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_973553-MLA106776428822_022026-F.webp",
        "linkAfiliado": "https://meli.la/1iRGs6s"
    },
    {
        "titulo": "Chinelo Havaianas Top Adulto - Primavera/verão",
        "preco": 32.20,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_729919-MLB81738626226_012025-F-chinelo-havaianas-top-adulto-primaveravero.webp",
        "linkAfiliado": "https://meli.la/31Sq76D"
    },
    {
        "titulo": "Chaleira Elétrica Unitermi Saara 1,8L Preto 110V ou 220V Automática",
        "preco": 63.99,
        "imagem": "https://http2.mlstatic.com/D_NQ_NP_2X_816115-MLA99700920860_122025-F.webp",
        "linkAfiliado": "https://meli.la/2C1M5wj"
    }
];

// função para carregar os produtos no html
function carregarProdutos() {
    const listaProdutos = document.getElementById("lista-produtos");

    produtos.forEach(produto => {
        const card = document.createElement("div");

        // Formatando o preço do produto
        const precoFormatado = produto.preco.toLocaleString("pt-BR", {
            style: "currency",
            currency: "BRL"
        });

        card.innerHTML = `
            <a href="${produto.linkAfiliado}" 
            target="_blank"
            class="card">
                <img src="${produto.imagem}" alt="${produto.titulo}">
                <h3>${produto.titulo}</h3>
                <p class="preco">${precoFormatado}</p>
                
            </a>
        `;

        listaProdutos.appendChild(card);
    });
}

carregarProdutos();
