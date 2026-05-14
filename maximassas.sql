
USE Maximassas;
GO

-- perguntar para o marcelo, devo usar "CREATE INDEX"?
-- obs: o campo senhaHash armazena o hash da senha ex: bcrypt,

CREATE TABLE Usuario (
    id           INT PRIMARY KEY IDENTITY(1,1),
    nome         NVARCHAR(100) NOT NULL,
    login        NVARCHAR(100) NOT NULL UNIQUE,
    senhaHash    NVARCHAR(255) NOT NULL,
    tipo         NVARCHAR(50)  NOT NULL,
    ativo        BIT NOT NULL DEFAULT 1,
    dataInclusao DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CK_Usuario_Tipo CHECK (tipo IN ('ADMIN','GERENTE','ATENDENTE','ENTREGADOR'))
);



CREATE TABLE Cliente (
    id           INT PRIMARY KEY IDENTITY(1,1),
    nome         NVARCHAR(100) NOT NULL,
    cpf          NVARCHAR(14)  NULL UNIQUE,
    email        NVARCHAR(150) NULL,
    telefone     NVARCHAR(20),
    logradouro   NVARCHAR(150),
    numero       NVARCHAR(20),
    complemento  NVARCHAR(100),
    bairro       NVARCHAR(100),
    cidade       NVARCHAR(100),
    estado       NVARCHAR(2),
    cep          NVARCHAR(10),
    observacao   NVARCHAR(500),
    ativo        BIT NOT NULL DEFAULT 1,
    dataInclusao DATETIME NOT NULL DEFAULT GETDATE()
);

-- obs: a tabela Produto armazena o produto "genérico" , como coca-cola, lasanha etc.
-- As variações como "2 litros, 500 gramas..." ficam em VariacaoProduto.

CREATE TABLE Produto (
    id           INT PRIMARY KEY IDENTITY(1,1),
    nome         NVARCHAR(100) NOT NULL,
    tipo         NVARCHAR(50),
    descricao    NVARCHAR(500),
    ativo        BIT NOT NULL DEFAULT 1,
    dataInclusao DATETIME NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CK_Produto_Tipo CHECK (tipo IN ('MASSA_FRESCA','MASSA_RECHEADA','MOLHO','ACOMPANHAMENTO','BEBIDA','OUTRO'))
);


CREATE TABLE VariacaoProduto (
    id           INT PRIMARY KEY IDENTITY(1,1),
    produto_id   INT NOT NULL,
    sku          NVARCHAR(30) NOT NULL UNIQUE,
    descricao    NVARCHAR(255) NOT NULL,
    -- perguntar para o marcelo se descricao de produto deve ser not null, acredito que nem todo produto precisa de descriçao.
    peso         DECIMAL(8,3),
    precoVenda   DECIMAL(10,2) NOT NULL,
    custo        DECIMAL(10,2) NOT NULL,
    ativo        BIT NOT NULL DEFAULT 1,
    dataInclusao DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (produto_id) REFERENCES Produto(id),
    CONSTRAINT CK_VariacaoProduto_PrecoVenda CHECK (precoVenda >= 0),
    CONSTRAINT CK_VariacaoProduto_Custo CHECK (custo >= 0),
    CONSTRAINT CK_VariacaoProduto_Peso CHECK (peso IS NULL OR peso > 0)
);

CREATE TABLE Estoque (
    id                 INT PRIMARY KEY IDENTITY(1,1),
    variacaoProduto_id INT NOT NULL UNIQUE,
    quantidade         INT NOT NULL DEFAULT 0,
    alertaMinimo       INT NOT NULL DEFAULT 0,
    FOREIGN KEY (variacaoProduto_id) REFERENCES VariacaoProduto(id),
    CONSTRAINT CK_Estoque_Quantidade CHECK (quantidade >= 0),
    CONSTRAINT CK_Estoque_AlertaMinimo CHECK (alertaMinimo >= 0)
);

CREATE TABLE HistoricoPreco (
    id                 INT PRIMARY KEY IDENTITY(1,1),
    variacaoProduto_id INT NOT NULL,
    usuario_id         INT,
    precoAnterior      DECIMAL(10,2) NOT NULL,
    precoNovo          DECIMAL(10,2) NOT NULL,
    dataAlteracao      DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (variacaoProduto_id) REFERENCES VariacaoProduto(id),
    FOREIGN KEY (usuario_id) REFERENCES Usuario(id),
    CONSTRAINT CK_HistoricoPreco_PrecoAnterior CHECK (precoAnterior >= 0),
    CONSTRAINT CK_HistoricoPreco_PrecoNovo CHECK (precoNovo >= 0)
);


CREATE TABLE MovimentacaoEstoque (
    id         INT PRIMARY KEY IDENTITY(1,1),
    estoque_id INT NOT NULL,
    tipo       NVARCHAR(50) NOT NULL,
    motivo     NVARCHAR(255),
    quantidade INT NOT NULL,
    data       DATETIME NOT NULL DEFAULT GETDATE(),
    usuario_id INT,
    FOREIGN KEY (estoque_id) REFERENCES Estoque(id),
    FOREIGN KEY (usuario_id) REFERENCES Usuario(id),
    CONSTRAINT CK_MovEstoque_Tipo CHECK (tipo IN ('ENTRADA','SAIDA','AJUSTE','PERDA','DEVOLUCAO')),
    CONSTRAINT CK_MovEstoque_Quantidade CHECK (quantidade > 0)
);

CREATE TABLE Venda (
    id              INT PRIMARY KEY IDENTITY(1,1),
    usuario_id      INT NOT NULL,
    cliente_id      INT NOT NULL,
    data            DATETIME NOT NULL DEFAULT GETDATE(),
    -- obs: desconto em "venda" e "pagamento" sao diferentes
    -- ex: a loja está com desconto de 10% no dia, e pedidos no pix tem 5% de desconto.
    desconto        DECIMAL(10,2) DEFAULT 0,
    tipoDesconto    NVARCHAR(50),
    valorTotal      DECIMAL(10,2) NOT NULL,
    statusPagamento NVARCHAR(50) NOT NULL,
    origemVenda     NVARCHAR(50),
    FOREIGN KEY (usuario_id) REFERENCES Usuario(id),
    FOREIGN KEY (cliente_id) REFERENCES Cliente(id),
    CONSTRAINT CK_Venda_ValorTotal CHECK (valorTotal >= 0),
    CONSTRAINT CK_Venda_Desconto CHECK (desconto >= 0),
    CONSTRAINT CK_Venda_TipoDesconto CHECK (tipoDesconto IS NULL OR tipoDesconto IN ('PERCENTUAL','CASHBACK','CORTESIA')),
    CONSTRAINT CK_Venda_StatusPagamento CHECK (statusPagamento IN ('PENDENTE','PAGO','PARCIAL','CANCELADO','ESTORNADO')),
    CONSTRAINT CK_Venda_OrigemVenda CHECK (origemVenda IS NULL OR origemVenda IN ('BALCAO','TELEFONE','WHATSAPP','IFOOD','UAIRANGO'))
);

CREATE TABLE ItemVenda (
    id                 INT PRIMARY KEY IDENTITY(1,1),
    venda_id           INT NOT NULL,
    variacaoProduto_id INT NOT NULL,
    quantidade         INT NOT NULL,
    precoUnitario      DECIMAL(10,2) NOT NULL,
    subtotal           DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (venda_id) REFERENCES Venda(id),
    FOREIGN KEY (variacaoProduto_id) REFERENCES VariacaoProduto(id),
    CONSTRAINT CK_ItemVenda_Quantidade CHECK (quantidade > 0),
    CONSTRAINT CK_ItemVenda_PrecoUnitario CHECK (precoUnitario >= 0),
    CONSTRAINT CK_ItemVenda_Subtotal CHECK (subtotal >= 0)
);

-- obs: pagamento é N:1 com venda, ou seja, o cliente pode pagar parte em dinheiro e parte no cartão por exemplo.
CREATE TABLE Pagamento (
    id             INT PRIMARY KEY IDENTITY(1,1),
    venda_id       INT NOT NULL,
    formaPagamento NVARCHAR(50) NOT NULL,
    taxa           DECIMAL(10,2) DEFAULT 0,
    desconto       DECIMAL(10,2) DEFAULT 0,
    valorFinal     DECIMAL(10,2) NOT NULL,
    dataPagamento  DATETIME NOT NULL DEFAULT GETDATE(),
    FOREIGN KEY (venda_id) REFERENCES Venda(id),
    CONSTRAINT CK_Pagamento_ValorFinal CHECK (valorFinal >= 0),
    CONSTRAINT CK_Pagamento_Taxa CHECK (taxa >= 0),
    CONSTRAINT CK_Pagamento_Desconto CHECK (desconto >= 0),
    CONSTRAINT CK_Pagamento_FormaPagamento CHECK (formaPagamento IN ('DINHEIRO','PIX','CARTAO_DEBITO','CARTAO_CREDITO','VALE_REFEICAO','OUTROS'))
);

CREATE TABLE Entrega (
    id               INT PRIMARY KEY IDENTITY(1,1),
    venda_id         INT NOT NULL UNIQUE,
    tipoEntrega      NVARCHAR(50) NOT NULL,
    data             DATE,
    horarioInicio    TIME,
    horarioFim       TIME,
    taxaEntrega      DECIMAL(10,2) DEFAULT 0,
    statusEntrega    NVARCHAR(50) NOT NULL DEFAULT 'PENDENTE',
    -- obs: se entrega for NULL, usa o endereço do cliente, se não, o cliente pediu para outro endereço (ex: trabalho, festa etc.)
    logradouroEntrega   NVARCHAR(150),
    numeroEntrega       NVARCHAR(20),
    complementoEntrega  NVARCHAR(100),
    bairroEntrega       NVARCHAR(100),
    cidadeEntrega       NVARCHAR(100),
    estadoEntrega       NVARCHAR(2),
    cepEntrega          NVARCHAR(10),
    FOREIGN KEY (venda_id) REFERENCES Venda(id),
    CONSTRAINT CK_Entrega_TaxaEntrega CHECK (taxaEntrega >= 0),
    CONSTRAINT CK_Entrega_TipoEntrega CHECK (tipoEntrega IN ('RETIRADA','DELIVERY_WHATSAPP','IFOOD','UAIRANGO')),
    CONSTRAINT CK_Entrega_StatusEntrega CHECK (statusEntrega IN ('PENDENTE','EM_PREPARO','SAIU_PARA_ENTREGA','ENTREGUE','CANCELADA','NAO_ENTREGUE')),
    CONSTRAINT CK_Entrega_Horario CHECK (horarioFim IS NULL OR horarioInicio IS NULL OR horarioFim >= horarioInicio)
);

