-- Base de demonstração (profile "demo"): movimentações de estoque, saldos e conferência final.
--
-- Saldos finais esperados (mínimo entre parênteses):
--   CX-P 85 (40) | CX-M 58 (50) | CX-G 28 (30, alerta) | ETQ-100 20 (20, alerta: igual ao mínimo)
--   FIT-48 116 (60) | PLB-1M 6 (10, alerta) | PLT-01 20 (8) | LUV-M 75 (25)

-- Entradas (RF08) e ajustes de inventário (RF11, só o Administrador).
INSERT INTO movimentacoes_estoque (produto_id, tipo, quantidade, data, registrado_em, usuario_id, justificativa)
SELECT pr.id, m.tipo, m.quantidade, b.hoje + m.dia,
       ((b.hoje + m.dia) + m.hora::time) AT TIME ZONE 'America/Sao_Paulo', u.id, m.justificativa
FROM (VALUES
    ('CX-P', 'ENTRADA', 100, -35, '08:00', 'operador@sglu.example', NULL),
    ('CX-M', 'ENTRADA', 120, -35, '08:05', 'operador@sglu.example', NULL),
    ('CX-G', 'ENTRADA', 50, -35, '08:10', 'operador@sglu.example', NULL),
    ('ETQ-100', 'ENTRADA', 32, -35, '08:15', 'operador@sglu.example', NULL),
    ('FIT-48', 'ENTRADA', 150, -35, '08:20', 'operador@sglu.example', NULL),
    ('PLB-1M', 'ENTRADA', 10, -35, '08:25', 'operador@sglu.example', NULL),
    ('PLT-01', 'ENTRADA', 20, -35, '08:30', 'operador@sglu.example', NULL),
    ('LUV-M', 'ENTRADA', 80, -35, '08:35', 'operador@sglu.example', NULL),
    ('CX-G', 'AJUSTE_ENTRADA', 3, -20, '17:00', 'admin@sglu.example',
        'Inventário mensal: 3 caixas encontradas no corredor B, fora do endereço cadastrado.'),
    ('CX-P', 'ENTRADA', 60, -15, '09:30', 'juliana.prado@sglu.example', NULL),
    ('CX-M', 'AJUSTE_SAIDA', 2, -9, '17:10', 'admin@sglu.example',
        'Inventário: 2 caixas danificadas por umidade foram descartadas.'),
    ('FIT-48', 'AJUSTE_SAIDA', 4, -9, '17:20', 'admin@sglu.example',
        'Inventário: 4 rolos com defeito de fábrica separados para devolução.'),
    ('PLT-01', 'ENTRADA', 10, -6, '10:00', 'operador@sglu.example', NULL),
    ('LUV-M', 'ENTRADA', 40, -3, '09:00', 'juliana.prado@sglu.example', NULL)
) AS m(produto, tipo, quantidade, dia, hora, email, justificativa)
JOIN produtos pr ON pr.codigo = m.produto
JOIN usuarios u ON u.email = m.email
CROSS JOIN (SELECT (now() AT TIME ZONE 'America/Sao_Paulo')::date AS hoje) b
ORDER BY m.dia, m.hora;

-- Baixa no despacho (RF09/RN03): cada item de pedido despachado gera uma Saída ligada ao pedido,
-- no mesmo instante e pelo mesmo usuário da mudança para Despachado, como faz a aplicação.
INSERT INTO movimentacoes_estoque (produto_id, tipo, quantidade, data, registrado_em, usuario_id, pedido_id)
SELECT i.produto_id, 'SAIDA', i.quantidade, (h.data_hora AT TIME ZONE 'America/Sao_Paulo')::date,
       h.data_hora, h.usuario_id, h.pedido_id
FROM pedido_historico h
JOIN pedido_itens i ON i.pedido_id = h.pedido_id
WHERE h.status = 'DESPACHADO'
ORDER BY h.data_hora, i.produto_id;

-- Saldo após cada movimentação (RF12), na ordem em que foram registradas, e saldo atual (RF10).
UPDATE movimentacoes_estoque m
SET saldo_apos = s.saldo
FROM (
    SELECT id, SUM(CASE WHEN tipo IN ('ENTRADA', 'AJUSTE_ENTRADA') THEN quantidade ELSE -quantidade END)
               OVER (PARTITION BY produto_id ORDER BY registrado_em, id) AS saldo
    FROM movimentacoes_estoque
) s
WHERE s.id = m.id;

UPDATE produtos p
SET saldo = COALESCE((
    SELECT SUM(CASE WHEN m.tipo IN ('ENTRADA', 'AJUSTE_ENTRADA') THEN m.quantidade ELSE -m.quantidade END)
    FROM movimentacoes_estoque m
    WHERE m.produto_id = p.id
), 0);

-- Conferência: se algum dado ficar incoerente com as regras do sistema, a migração inteira é desfeita.
DO $$
DECLARE
    problema text;
BEGIN
    -- RN01: começa em Criado, avança uma etapa por vez e só cancela em Criado ou Em separação.
    SELECT 'pedido ' || p.codigo_consulta || ': ' || COALESCE(t.anterior, 'início') || ' -> ' || t.status
    INTO problema
    FROM (
        SELECT pedido_id, status, LAG(status) OVER (PARTITION BY pedido_id ORDER BY data_hora, id) AS anterior
        FROM pedido_historico
    ) t
    JOIN pedidos p ON p.id = t.pedido_id
    WHERE NOT ((t.anterior IS NULL AND t.status = 'CRIADO')
        OR (t.anterior = 'CRIADO' AND t.status IN ('EM_SEPARACAO', 'CANCELADO'))
        OR (t.anterior = 'EM_SEPARACAO' AND t.status IN ('DESPACHADO', 'CANCELADO'))
        OR (t.anterior = 'DESPACHADO' AND t.status = 'EM_TRANSITO')
        OR (t.anterior = 'EM_TRANSITO' AND t.status = 'ENTREGUE'))
    LIMIT 1;
    IF problema IS NOT NULL THEN
        RAISE EXCEPTION 'Dados de demonstração inválidos (RN01): %', problema;
    END IF;

    -- A criação do pedido coincide com o registro Criado, e nada fica no futuro.
    SELECT 'pedido ' || p.codigo_consulta INTO problema
    FROM pedidos p
    WHERE p.criado_em <> (SELECT MIN(h.data_hora) FROM pedido_historico h WHERE h.pedido_id = p.id)
       OR EXISTS (SELECT 1 FROM pedido_historico h WHERE h.pedido_id = p.id AND h.data_hora > now())
    LIMIT 1;
    IF problema IS NOT NULL THEN
        RAISE EXCEPTION 'Dados de demonstração inválidos (datas do histórico): %', problema;
    END IF;

    -- Ocorrências só são aceitas enquanto o pedido não foi entregue nem cancelado.
    SELECT 'pedido ' || p.codigo_consulta INTO problema
    FROM pedido_ocorrencias o
    JOIN pedidos p ON p.id = o.pedido_id
    WHERE o.data_hora > now() OR EXISTS (
        SELECT 1 FROM pedido_historico h
        WHERE h.pedido_id = o.pedido_id AND h.status IN ('ENTREGUE', 'CANCELADO') AND h.data_hora <= o.data_hora)
    LIMIT 1;
    IF problema IS NOT NULL THEN
        RAISE EXCEPTION 'Dados de demonstração inválidos (ocorrência após encerramento): %', problema;
    END IF;

    -- RN03: o saldo nunca fica negativo, nem no meio do histórico.
    SELECT 'produto ' || pr.codigo INTO problema
    FROM movimentacoes_estoque m
    JOIN produtos pr ON pr.id = m.produto_id
    WHERE m.saldo_apos < 0
    LIMIT 1;
    IF problema IS NOT NULL THEN
        RAISE EXCEPTION 'Dados de demonstração inválidos (saldo negativo): %', problema;
    END IF;
END $$;
