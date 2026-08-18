// Gerando produtos
const produtos = [
    {
        nome: "Headset Gamer",
        preco: 149.90,
        categoria: "Informática",
        imagem: "https://exemplo.com/headset.jpg",
        link: "SEU_LINK_DE_AFILIADO"
    },
    {
        nome: "Teclado Mecânico",
        preco: 199.90,
        categoria: "Informática",
        imagem: "https://exemplo.com/teclado.jpg",
        link: "SEU_LINK_DE_AFILIADO"
    },
    {
        nome: "Mouse Gamer",
        preco: 89.90,
        categoria: "Informática",
        imagem: "https://exemplo.com/mouse.jpg",
        link: "SEU_LINK_DE_AFILIADO"
    }
];

// função para carregar os produtos no html
function carregarProdutos() {
    const listaProdutos = document.getElementById("lista-produtos");

    produtos.forEach(produto => {
        const card = document.createElement("div");

        card.classList.add("col-md-4", "mb-4");

        card.innerHTML = `
            <div class="card h-100">

                <img 
                    src="${produto.imagem}" 
                    class="card-img-top"
                    alt="${produto.nome}"
                >

                <div class="card-body">

                    <h5 class="card-title">
                        ${produto.nome}
                    </h5>

                    <p class="card-text">
                        ${produto.categoria}
                    </p>

                    <p class="fw-bold">
                        R$ ${produto.preco.toFixed(2)}
                    </p>

                    <a 
                        href="${produto.link}"
                        target="_blank"
                        class="btn btn-primary"
                    >
                        Ver produto
                    </a>

                </div>

            </div>
        `;

        listaProdutos.appendChild(card);
    });
}

carregarProdutos();
