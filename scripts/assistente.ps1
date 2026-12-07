# =========================================================
# ConecFerta - Assistente de ofertas (semiautomático)
#
# Como usar: dê dois cliques em "assistente.cmd" (na pasta do projeto).
#
# Você cola SÓ o seu link de afiliado (meli.la/... ou s.shopee.com.br/...).
# O assistente abre a página do produto (sem login, como um visitante),
# lê nome, preço, preço antigo e foto, e salva em dados/.
# Depois atualiza a vitrine (dados/produtos.json e dados/produtos.js).
#
# Também dá para rodar sem menu:
#   .\scripts\assistente.ps1 -Adicionar "https://meli.la/xxxx","https://meli.la/yyyy"
#   .\scripts\assistente.ps1 -AtualizarPrecos
# =========================================================
param(
    [string[]]$Adicionar,
    [switch]$AtualizarPrecos
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Raiz  = Split-Path -Parent $PSScriptRoot
$Dados = Join-Path $Raiz 'dados'
$Cultura = [Globalization.CultureInfo]::InvariantCulture
$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
$Dominios = [ordered]@{
    mercadolivre = @('meli.la', 'mercadolivre.com.br', 'mercadolivre.com', 'mercadolibre.com')
    shopee       = @('shopee.com.br', 's.shopee.com.br', 'shp.ee', 'shope.ee')
}

# ---------------- utilidades ----------------

function Write-Ok($t)    { Write-Host "  [ok] $t" -ForegroundColor Green }
function Write-Aviso($t) { Write-Host "  [!]  $t" -ForegroundColor Yellow }
function Write-Erro($t)  { Write-Host "  [x]  $t" -ForegroundColor Red }

function Get-LojaDoLink([string]$url) {
    $u = $null
    if (-not [Uri]::TryCreate($url.Trim(), [UriKind]::Absolute, [ref]$u)) { return $null }
    if ($u.Scheme -ne 'https') { return $null }
    $h = $u.Host.ToLower()
    foreach ($loja in $Dominios.Keys) {
        foreach ($d in $Dominios[$loja]) {
            if ($h -eq $d -or $h.EndsWith(".$d")) { return $loja }
        }
    }
    return $null
}

function Read-Json([string]$nome) {
    $arq = Join-Path $Dados $nome
    if (-not (Test-Path $arq)) { return $null }
    return (Get-Content -Raw -Encoding UTF8 $arq | ConvertFrom-Json)
}

# JSON bem formatado (o ConvertTo-Json do Windows PowerShell deixa o arquivo feio)
function ConvertTo-JsonBonito($obj, [int]$nivel = 0) {
    $pad  = '  ' * $nivel
    $pad2 = '  ' * ($nivel + 1)
    if ($null -eq $obj) { return 'null' }
    if ($obj -is [string]) { return ((ConvertTo-Json $obj) -replace '\\u0027', "'" -replace '\\u0026', '&') }
    if ($obj -is [bool]) { return $obj.ToString().ToLower() }
    if ($obj -is [int] -or $obj -is [long] -or $obj -is [double] -or $obj -is [decimal]) {
        return ([double]$obj).ToString($Cultura)
    }
    $pares = @()
    if ($obj -is [System.Collections.IDictionary]) {
        foreach ($k in $obj.Keys) { $pares += , @($k, $obj[$k]) }
    } elseif ($obj -is [System.Management.Automation.PSCustomObject]) {
        foreach ($p in $obj.PSObject.Properties) { $pares += , @($p.Name, $p.Value) }
    } elseif ($obj -is [System.Collections.IEnumerable]) {
        $itens = @($obj)
        if ($itens.Count -eq 0) { return '[]' }
        $partes = foreach ($i in $itens) { $pad2 + (ConvertTo-JsonBonito $i ($nivel + 1)) }
        return "[`n" + ($partes -join ",`n") + "`n$pad]"
    } else {
        return (ConvertTo-Json "$obj")
    }
    if ($pares.Count -eq 0) { return '{}' }
    $partes = foreach ($par in $pares) { $pad2 + (ConvertTo-Json ([string]$par[0])) + ': ' + (ConvertTo-JsonBonito $par[1] ($nivel + 1)) }
    return "{`n" + ($partes -join ",`n") + "`n$pad}"
}

function Save-Arquivo([string]$nome, [string]$texto) {
    $arq = Join-Path $Dados $nome
    [IO.File]::WriteAllText($arq, $texto, (New-Object Text.UTF8Encoding $false))
}

function Format-Real($v) {
    if ($null -eq $v) { return '-' }
    return ([double]$v).ToString('C', [Globalization.CultureInfo]::GetCultureInfo('pt-BR'))
}

function ConvertTo-Preco($texto) {
    if ($null -eq $texto) { return $null }
    $t = "$texto".Trim() -replace '[R$\s]', ''
    if ($t -match ',') { $t = $t -replace '\.', '' -replace ',', '.' }
    $n = 0.0
    if ([double]::TryParse($t, [Globalization.NumberStyles]::Float, $Cultura, [ref]$n) -and $n -gt 0) {
        return [Math]::Round($n, 2)
    }
    return $null
}

function Get-Pagina([string]$url) {
    $r = Invoke-WebRequest -Uri $url -UserAgent $UA -UseBasicParsing -MaximumRedirection 10 `
        -Headers @{ 'Accept-Language' = 'pt-BR,pt;q=0.9' } -TimeoutSec 30
    $html = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
    return [pscustomobject]@{ Html = $html; Url = $r.BaseResponse.ResponseUri.AbsoluteUri }
}

function Get-Meta([string]$html, [string]$prop) {
    $m = [regex]::Match($html, '<meta[^>]+property="' + [regex]::Escape($prop) + '"[^>]+content="([^"]*)"')
    if ($m.Success) { return [Net.WebUtility]::HtmlDecode($m.Groups[1].Value) }
    return $null
}

# ---------------- leitura das páginas ----------------

function Read-ProdutoMercadoLivre([string]$html) {
    $vazio = [pscustomobject]@{ titulo = $null; preco = $null; precoOriginal = $null; imagem = $null }
    # Página de produto compartilhado tem og:title no formato "Nome do produto - R$ 99,90".
    # Se não tiver (ex.: o link caiu na página "Minhas listas"), o anúncio provavelmente acabou.
    $ogTitulo = Get-Meta $html 'og:title'
    if (-not $ogTitulo -or $ogTitulo -notmatch '\s-\sR\$\s*[\d.,]+\s*$') { return $vazio }
    $tituloOg = $ogTitulo -replace '\s+-\s+R\$\s*[\d.,]+\s*$', ''

    $titulo = $null
    $m = [regex]::Match($html, '"type":"title","id":"title","title":\{"text":"((?:[^"\\]|\\.)*)"')
    if ($m.Success) { $titulo = ('"' + $m.Groups[1].Value + '"') | ConvertFrom-Json }
    # o primeiro título da página precisa ser o do produto do link; senão, ignoramos o resto
    if ($titulo -ne $tituloOg) {
        $preco = $null
        if ($ogTitulo -match 'R\$\s*([\d.,]+)\s*$') { $preco = ConvertTo-Preco $Matches[1] }
        return [pscustomobject]@{ titulo = $tituloOg; preco = $preco; precoOriginal = $null; imagem = (Get-Meta $html 'og:image') }
    }

    $preco = $null; $precoOriginal = $null
    $i = $html.IndexOf('"type":"price","id":"price"')
    if ($i -ge 0) {
        $trecho = $html.Substring($i, [Math]::Min(600, $html.Length - $i))
        $fim = $trecho.IndexOf('},{"type":')
        if ($fim -gt 0) { $trecho = $trecho.Substring(0, $fim) }
        $m = [regex]::Match($trecho, '"current_price":\{"value":([\d.]+)')
        if ($m.Success) { $preco = ConvertTo-Preco $m.Groups[1].Value }
        $m = [regex]::Match($trecho, '"previous_price":\{"value":([\d.]+)')
        if ($m.Success) { $precoOriginal = ConvertTo-Preco $m.Groups[1].Value }
    }
    if (-not $preco -and $ogTitulo -match 'R\$\s*([\d.,]+)\s*$') { $preco = ConvertTo-Preco $Matches[1] }

    $imagem = Get-Meta $html 'og:image'
    # troca a miniatura pela foto em alta resolução
    if ($imagem -match 'D_NQ_NP_(?:2X_)?([\w-]+?)-[A-Z]\.(webp|jpg|png)') {
        $imagem = "https://http2.mlstatic.com/D_NQ_NP_2X_$($Matches[1])-F.$($Matches[2])"
    }
    return [pscustomobject]@{ titulo = $titulo; preco = $preco; precoOriginal = $precoOriginal; imagem = $imagem }
}

# ---------------- Shopee ----------------
# A Shopee bloqueia programas que tentam ler a página do produto (responde "403 proibido").
# Por isso o assistente NÃO lê a página: ele só confere para onde o link aponta
# (código da loja, do produto e sua etiqueta de afiliado). Os dados vêm:
#   1) da Shopee Affiliate Open API, se você tiver as chaves; ou
#   2) de você, com a página do produto aberta no navegador para copiar.

function Get-ChavesShopee {
    $id = $env:SHOPEE_APP_ID; $sec = $env:SHOPEE_SECRET
    $arq = Join-Path $Raiz 'config.local.json'   # arquivo ignorado pelo Git (.gitignore)
    if ((-not $id -or -not $sec) -and (Test-Path $arq)) {
        $c = Get-Content -Raw -Encoding UTF8 $arq | ConvertFrom-Json
        $id = $c.SHOPEE_APP_ID; $sec = $c.SHOPEE_SECRET
    }
    if ($id -and $sec) { return @{ id = "$id"; secret = "$sec" } }
    return $null
}

# Segue só os redirecionamentos do link curto (s.shopee.com.br, shp.ee...), sem baixar a página
function Resolve-LinkShopee([string]$link) {
    $atual = $link
    for ($i = 0; $i -lt 5; $i++) {
        $u = [Uri]$atual
        if ($u.Host -match '(^|\.)shopee\.com\.br$' -and $u.Host -ne 's.shopee.com.br') { break }
        $req = [Net.HttpWebRequest]::Create($atual)
        $req.AllowAutoRedirect = $false
        $req.Method = 'HEAD'
        $req.UserAgent = 'ConecFerta-Assistente/1.0'
        $req.Timeout = 20000
        try { $res = $req.GetResponse() } catch [Net.WebException] { $res = $_.Exception.Response; if (-not $res) { throw } }
        $loc = $res.Headers['Location']
        $res.Close()
        if (-not $loc) { break }
        $atual = (New-Object Uri ([Uri]$atual), $loc).AbsoluteUri
    }
    $u = [Uri]$atual
    $shop = $null; $item = $null
    # formatos: /nome-do-produto-i.LOJA.ITEM  |  /product/LOJA/ITEM  |  /usuario/LOJA/ITEM
    $m = [regex]::Match($u.AbsolutePath, '-i\.(\d+)\.(\d+)')
    if (-not $m.Success) { $m = [regex]::Match($u.AbsolutePath, '^/(?:[^/]+/)?(\d+)/(\d+)/?$') }
    if ($m.Success) { $shop = $m.Groups[1].Value; $item = $m.Groups[2].Value }
    $afiliado = $null
    $m = [regex]::Match($u.Query, '(?:^|[?&])utm_source=(an_\d+)')
    if ($m.Success) { $afiliado = $m.Groups[1].Value }
    return [pscustomobject]@{ Url = $atual; ShopId = $shop; ItemId = $item; Afiliado = $afiliado }
}

function Get-ProdutoApiShopee($chaves, [string]$shopId, [string]$itemId) {
    $query = "{ productOfferV2(shopId: $shopId, itemId: $itemId, page: 1, limit: 1) { nodes { productName priceMin priceDiscountRate imageUrl } } }"
    $corpo = '{"query":' + (ConvertTo-Json $query) + '}'
    $ts = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $sha = [Security.Cryptography.SHA256]::Create()
    $hash = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes("$($chaves.id)$ts$corpo$($chaves.secret)"))
    $assinatura = -join ($hash | ForEach-Object { $_.ToString('x2') })
    $r = Invoke-WebRequest -Method Post -Uri 'https://open-api.affiliate.shopee.com.br/graphql' -UseBasicParsing `
        -ContentType 'application/json' -Body ([Text.Encoding]::UTF8.GetBytes($corpo)) -TimeoutSec 30 `
        -Headers @{ Authorization = "SHA256 Credential=$($chaves.id), Timestamp=$ts, Signature=$assinatura" }
    $json = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray()) | ConvertFrom-Json
    if ($json.errors) { throw ($json.errors | ConvertTo-Json -Compress -Depth 5) }
    $n = @($json.data.productOfferV2.nodes)[0]
    if (-not $n) { return $null }
    $preco = ConvertTo-Preco $n.priceMin
    $desc = [double]("0$($n.priceDiscountRate)")
    $orig = $null
    if ($preco -and $desc -gt 0 -and $desc -lt 100) { $orig = [Math]::Round($preco / (1 - $desc / 100), 2) }
    return [pscustomobject]@{ titulo = $n.productName; preco = $preco; precoOriginal = $orig; imagem = $n.imageUrl }
}

function Get-DadosShopee([string]$link, [bool]$perguntar) {
    $p = [pscustomobject]@{ titulo = $null; preco = $null; precoOriginal = $null; imagem = $null }
    $info = $null
    try { $info = Resolve-LinkShopee $link } catch { Write-Aviso "Não consegui abrir o link ($($_.Exception.Message))." }

    if ($info) {
        if ($info.Afiliado) {
            Write-Ok "Link de afiliado da Shopee reconhecido (etiqueta $($info.Afiliado))."
        } else {
            Write-Aviso 'Esse link NÃO tem a sua etiqueta de afiliado (utm_source=an_...). Sem ela você não ganha comissão.'
            Write-Host  '       Gere o link pelo botão de afiliado no app ou no painel affiliate.shopee.com.br.'
            if ($perguntar -and (Read-Host '    Adicionar mesmo assim? (s/n)') -notmatch '^[sS]') { return $null }
        }
        $chaves = Get-ChavesShopee
        if ($chaves -and $info.ShopId) {
            try {
                $api = Get-ProdutoApiShopee $chaves $info.ShopId $info.ItemId
                if ($api -and $api.titulo -and $api.preco) { $p = $api; Write-Ok 'Dados lidos pela Shopee Open API.' }
            } catch { Write-Aviso "A Shopee Open API recusou o pedido: $($_.Exception.Message)" }
        }
    }

    if ($perguntar -and (-not $p.titulo -or -not $p.preco -or -not $p.imagem)) {
        Write-Aviso 'A Shopee não deixa programas lerem a página do produto, então preciso da sua ajuda.'
        if ($info -and $info.ShopId) {
            Write-Host '       Abri o produto no seu navegador: copie de lá o nome, o preço e a foto.'
            Start-Process "https://shopee.com.br/product/$($info.ShopId)/$($info.ItemId)"
        }
        $p = Complete-Produto $p $true
    }
    if (-not $p.titulo -or -not $p.preco) { return $null }
    return $p
}

# Pergunta ao usuário o que a página não informou
function Complete-Produto($p, [bool]$pedirPrecoAntigo = $false) {
    if (-not $p.titulo) { $p.titulo = Read-Host '    Nome do produto' }
    while (-not $p.preco) {
        $p.preco = ConvertTo-Preco (Read-Host '    Preço atual (ex.: 49,90)')
    }
    if ($pedirPrecoAntigo -and -not $p.precoOriginal) {
        $p.precoOriginal = ConvertTo-Preco (Read-Host '    Preço antigo, o riscado (Enter se não tiver)')
    }
    while (-not $p.imagem -or -not "$($p.imagem)".StartsWith('https://')) {
        Write-Host '    Na página do produto, clique com o botão direito na foto > "Copiar endereço da imagem".'
        $p.imagem = (Read-Host '    Endereço da imagem').Trim()
    }
    return $p
}

function Get-DadosDoLink([string]$link, [string]$loja, [bool]$perguntar) {
    if ($loja -eq 'shopee') { return Get-DadosShopee $link $perguntar }
    try {
        $pag = Get-Pagina $link
    } catch {
        Write-Erro "Não consegui abrir o link ($($_.Exception.Message))."
        if (-not $perguntar) { return $null }
        $pag = [pscustomobject]@{ Html = ''; Url = $link }
    }
    $p = Read-ProdutoMercadoLivre $pag.Html
    if ($perguntar -and (-not $p.titulo -or -not $p.preco -or -not $p.imagem)) {
        Write-Aviso 'A página não mostrou todos os dados. Complete abaixo:'
        $p = Complete-Produto $p
    }
    if (-not $p.titulo -or -not $p.preco) { return $null }
    return $p
}

# ---------------- listas manuais ----------------

function Get-Listas {
    $ml = Read-Json 'mercadolivre.json'
    if (-not $ml) { $ml = [pscustomobject]@{ _ajuda = ''; produtos = @() } }
    $sh = Read-Json 'shopee.json'
    if (-not $sh) { $sh = [pscustomobject]@{ _ajuda = ''; produtos = @() } }
    return @{
        mercadolivre = [System.Collections.ArrayList]@($ml.produtos)
        shopee       = [System.Collections.ArrayList]@($sh.produtos)
        mlBruto = $ml; shBruto = $sh
    }
}

function Save-Listas($listas) {
    $ml = [ordered]@{ _ajuda = $listas.mlBruto._ajuda; produtos = @($listas.mercadolivre) }
    Save-Arquivo 'mercadolivre.json' ((ConvertTo-JsonBonito $ml) + "`n")
    $sh = [ordered]@{ _ajuda = $listas.shBruto._ajuda }
    if ($listas.shBruto.modelo) { $sh.modelo = $listas.shBruto.modelo }
    $sh.produtos = @($listas.shopee)
    Save-Arquivo 'shopee.json' ((ConvertTo-JsonBonito $sh) + "`n")
}

# Gera dados/produtos.json e dados/produtos.js (o que a vitrine lê).
# Mesma regra do scripts/atualizar-ofertas.mjs usado no GitHub Actions.
function Update-Vitrine($listas) {
    $saida = New-Object System.Collections.ArrayList
    $vistos = @{}
    $adicionar = {
        param($p, $loja, $origem, $id)
        $preco = ConvertTo-Preco $p.preco
        $orig  = ConvertTo-Preco $p.precoOriginal
        if (-not $orig -or -not $preco -or $orig -le $preco) { $orig = $null }
        if (-not $p.titulo -or -not $preco -or -not "$($p.imagem)".StartsWith('https://')) { return }
        if ((Get-LojaDoLink $p.link) -ne $loja) { Write-Aviso "Ignorado (link inválido): $($p.link)"; return }
        if ($vistos.ContainsKey($id)) { return }
        $vistos[$id] = $true
        [void]$saida.Add([ordered]@{
            id = $id; loja = $loja; titulo = "$($p.titulo)".Trim(); preco = $preco; precoOriginal = $orig
            imagem = "$($p.imagem)"; link = "$($p.link)"; origem = $origem
        })
    }
    foreach ($p in $listas.mercadolivre) {
        $id = if ($p.id) { "$($p.id)" } else { "$($p.link)" }
        $origem = if ($p.id) { 'manual+api' } else { 'manual' }
        & $adicionar $p 'mercadolivre' $origem $id
    }
    foreach ($p in $listas.shopee) { & $adicionar $p 'shopee' 'manual' "$($p.link)" }
    # mantém as ofertas que o GitHub Actions trouxe pela API da Shopee
    $anterior = Read-Json 'produtos.json'
    if ($anterior) {
        foreach ($p in $anterior.produtos) { if ($p.origem -eq 'api') { & $adicionar $p $p.loja 'api' "$($p.id)" } }
    }

    $agora = [DateTime]::UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", $Cultura)
    $json = ConvertTo-JsonBonito ([ordered]@{ atualizadoEm = $agora; produtos = @($saida) })
    Save-Arquivo 'produtos.json' ($json + "`n")
    Save-Arquivo 'produtos.js' ("// Arquivo gerado automaticamente — não edite à mão.`nwindow.CONECFERTA_DADOS = " + $json + ";`n")
    Write-Ok "Vitrine atualizada com $($saida.Count) produto(s)."
}

# ---------------- ações ----------------

function Add-Links([string[]]$links, $listas, [bool]$perguntar) {
    $mudou = $false
    # aceita vários links na mesma linha, separados por espaço, vírgula ou ponto e vírgula
    $links = @($links | ForEach-Object { "$_" -split '[\s,;]+' } | Where-Object { $_ })
    foreach ($bruto in $links) {
        $link = "$bruto".Trim()
        if (-not $link) { continue }
        Write-Host "`n- $link"
        $loja = Get-LojaDoLink $link
        if (-not $loja) { Write-Erro 'Não é um link https do Mercado Livre ou da Shopee. Ignorado.'; continue }
        $existente = $listas[$loja] | Where-Object { $_.link -eq $link } | Select-Object -First 1
        if ($existente) { Write-Aviso 'Esse link já está na vitrine (use "Atualizar preços").'; continue }

        $p = Get-DadosDoLink $link $loja $perguntar
        if (-not $p) { Write-Erro 'Não consegui ler os dados desse produto. Ignorado.'; continue }

        if ($loja -eq 'mercadolivre') {
            $novo = [pscustomobject][ordered]@{ id = ''; titulo = $p.titulo; preco = $p.preco; precoOriginal = $p.precoOriginal; imagem = $p.imagem; link = $link }
        } else {
            $novo = [pscustomobject][ordered]@{ titulo = $p.titulo; preco = $p.preco; precoOriginal = $p.precoOriginal; imagem = $p.imagem; link = $link }
        }
        [void]$listas[$loja].Add($novo)
        $mudou = $true
        $desc = if ($p.precoOriginal) { " (de $(Format-Real $p.precoOriginal))" } else { '' }
        Write-Ok "$($p.titulo) - $(Format-Real $p.preco)$desc"
    }
    return $mudou
}

function Update-Precos($listas) {
    $mudou = $false
    $problemas = @()
    foreach ($p in $listas.mercadolivre) {
        Write-Host "- $($p.titulo)"
        $d = Get-DadosDoLink $p.link 'mercadolivre' $false
        if (-not $d) { $problemas += $p; Write-Aviso 'Não consegui ler (o anúncio pode ter acabado).'; continue }
        if ($d.preco -ne (ConvertTo-Preco $p.preco) -or $d.precoOriginal -ne (ConvertTo-Preco $p.precoOriginal)) {
            Write-Ok "Preço: $(Format-Real $p.preco) -> $(Format-Real $d.preco)"
            $p.preco = $d.preco; $p.precoOriginal = $d.precoOriginal; $mudou = $true
        }
        if ($d.imagem -and $d.imagem -ne $p.imagem) { $p.imagem = $d.imagem; $mudou = $true }
        Start-Sleep -Milliseconds 1200   # calma com o site da loja
    }
    if ($listas.shopee.Count -gt 0) {
        if (Get-ChavesShopee) {
            foreach ($p in $listas.shopee) {
                Write-Host "- $($p.titulo)"
                $d = Get-DadosShopee $p.link $false
                if (-not $d) { $problemas += $p; Write-Aviso 'Não consegui ler pela Open API.'; continue }
                if ($d.preco -ne (ConvertTo-Preco $p.preco) -or $d.precoOriginal -ne (ConvertTo-Preco $p.precoOriginal)) {
                    Write-Ok "Preço: $(Format-Real $p.preco) -> $(Format-Real $d.preco)"
                    $p.preco = $d.preco; $p.precoOriginal = $d.precoOriginal; $mudou = $true
                }
            }
        } else {
            Write-Aviso 'Preços da Shopee: a Shopee não deixa programas lerem a página. Com as chaves da Open API (veja o LEIA-ME) eles passam a ser conferidos aqui; sem elas, use a opção 3 e adicione de novo.'
        }
    }
    if ($problemas.Count -gt 0) {
        Write-Host "`nProdutos com problema:" -ForegroundColor Yellow
        $problemas | ForEach-Object { Write-Host "  - $($_.titulo)  ($($_.link))" }
        Write-Host '  Confira se ainda estão à venda e remova pelo menu, se for o caso.'
    }
    return $mudou
}

function Remove-Produto($listas) {
    $todos = @()
    foreach ($loja in 'mercadolivre', 'shopee') { foreach ($p in $listas[$loja]) { $todos += [pscustomobject]@{ loja = $loja; p = $p } } }
    if ($todos.Count -eq 0) { Write-Aviso 'A vitrine está vazia.'; return $false }
    for ($i = 0; $i -lt $todos.Count; $i++) {
        Write-Host ("  {0,2}. [{1}] {2} - {3}" -f ($i + 1), $todos[$i].loja, $todos[$i].p.titulo, (Format-Real $todos[$i].p.preco))
    }
    $n = 0
    if (-not [int]::TryParse((Read-Host "`nNúmero do produto para remover (Enter para cancelar)"), [ref]$n) -or $n -lt 1 -or $n -gt $todos.Count) { return $false }
    $alvo = $todos[$n - 1]
    $listas[$alvo.loja].Remove($alvo.p)
    Write-Ok "Removido: $($alvo.p.titulo)"
    return $true
}

function Save-NoGit {
    Push-Location $Raiz
    try {
        git add dados/mercadolivre.json dados/shopee.json dados/produtos.json dados/produtos.js
        git diff --cached --quiet
        if ($LASTEXITCODE -eq 0) { Write-Aviso 'Nada novo para salvar no Git.'; return }
        git commit -q -m 'Atualiza ofertas (assistente)'
        Write-Ok "Commit feito na branch '$(git branch --show-current)'."
        if ((Read-Host 'Enviar para o GitHub agora (push)? (s/n)') -match '^[sS]') {
            git push
            if ($LASTEXITCODE -eq 0) { Write-Ok 'Enviado! O site atualiza em alguns minutos.' } else { Write-Erro 'O push falhou. Veja a mensagem acima.' }
        }
    } finally { Pop-Location }
}

# ---------------- execução ----------------

$listas = Get-Listas

if ($Adicionar -or $AtualizarPrecos) {
    $mudou = $false
    if ($Adicionar) { $mudou = (Add-Links $Adicionar $listas $false) -or $mudou }
    if ($AtualizarPrecos) { $mudou = (Update-Precos $listas) -or $mudou }
    if ($mudou) { Save-Listas $listas }
    Update-Vitrine $listas
    return
}

$alterado = $false
while ($true) {
    Write-Host ''
    Write-Host '==================== ConecFerta - Assistente ====================' -ForegroundColor Magenta
    Write-Host "  Vitrine: $($listas.mercadolivre.Count) do Mercado Livre, $($listas.shopee.Count) da Shopee (manuais)"
    Write-Host '  1. Adicionar produtos (colar links de afiliado)'
    Write-Host '  2. Atualizar preços do Mercado Livre'
    Write-Host '  3. Remover um produto'
    Write-Host '  4. Abrir a vitrine para conferir'
    Write-Host '  5. Salvar no Git (commit) e enviar'
    Write-Host '  0. Sair'
    $op = Read-Host 'Escolha'
    switch ($op) {
        '1' {
            Write-Host "`nCole os links de afiliado, um por linha (meli.la/... ou s.shopee.com.br/...)."
            Write-Host 'Quando terminar, aperte Enter numa linha vazia.'
            $links = @()
            while ($true) { $l = Read-Host 'Link'; if (-not $l) { break }; $links += $l }
            if (Add-Links $links $listas $true) { Save-Listas $listas; Update-Vitrine $listas; $alterado = $true }
        }
        '2' { if (Update-Precos $listas) { Save-Listas $listas; $alterado = $true }; Update-Vitrine $listas }
        '3' { if (Remove-Produto $listas) { Save-Listas $listas; Update-Vitrine $listas; $alterado = $true } }
        '4' { Start-Process (Join-Path $Raiz 'index.html') }
        '5' { Save-NoGit; $alterado = $false }
        '0' {
            if ($alterado) { Write-Aviso 'Lembre de salvar no Git (opção 5) para as mudanças irem para o site.' }
            return
        }
        default { Write-Aviso 'Opção inválida.' }
    }
}
