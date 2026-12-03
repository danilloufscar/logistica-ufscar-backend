-- Base de demonstração (profile "demo"): pedidos, itens, histórico de status e ocorrências.
-- Dias relativos ao dia em que a base é populada: -3 = três dias atrás, 5 = daqui a cinco dias.
--
-- Cenários para a apresentação:
--   7 pedidos Entregues (5 no prazo e 2 com atraso) alimentam o relatório (RF18/RF19);
--   2N7QK4PX está Em trânsito com prazo vencido e 638GEHVN, Em separação com prazo vencido (RF15);
--   PKFTYEYY pede 10 rolos de plástico bolha com apenas 6 em estoque: o despacho é bloqueado (RN03);
--   GNFGX3B3 e TY4PHK89 estão em Criado e podem ser editados, cancelados ou avançados (RF05/RF07);
--   UGMU9MBA foi cancelado e não entra nos indicadores (RN07).

INSERT INTO pedidos (codigo_consulta, cliente_id, endereco_entrega, prazo_entrega, status, criado_em)
SELECT p.codigo, c.id, COALESCE(p.endereco, c.endereco), b.hoje + p.prazo, 'CRIADO',
       ((b.hoje + p.dia) + p.hora::time) AT TIME ZONE 'America/Sao_Paulo'
FROM (VALUES
    ('CH5NABSY', 'Papelaria Ponto Azul', NULL, -26, -30, '09:10'),
    ('PDMQMNHM', 'Mercado Bom Preço', NULL, -25, -27, '08:45'),
    ('8YDQZSYA', 'Colégio Horizonte', NULL, -18, -22, '10:00'),
    ('FWWGX4V3', 'Farmácia Vida Plena', NULL, -15, -18, '13:20'),
    ('FTFAKUTC', 'Oficina Engrenagem', NULL, -10, -14, '09:00'),
    ('UGMU9MBA', 'Colégio Horizonte', 'Rua do Saber, 45 – Quadra esportiva, Vila Nova, Votorantim/SP', -4, -10, '10:00'),
    ('CTMCGXYY', 'Laboratório Ômega Análises', 'Rua Pasteur, 88 – Bloco B, Jardim Europa, Sorocaba/SP', -5, -9, '08:30'),
    ('2N7QK4PX', 'Mercado Bom Preço', NULL, -3, -8, '11:00'),
    ('638GEHVN', 'Laboratório Ômega Análises', NULL, -2, -7, '09:40'),
    ('BVJN9LJG', 'Papelaria Ponto Azul', NULL, -2, -6, '10:30'),
    ('LUVWYKV4', 'Colégio Horizonte', NULL, 3, -4, '09:20'),
    ('UNJSZ9WF', 'Farmácia Vida Plena', NULL, 4, -3, '14:00'),
    ('PKFTYEYY', 'Oficina Engrenagem', NULL, 5, -2, '08:50'),
    ('GNFGX3B3', 'Papelaria Ponto Azul', NULL, 6, -1, '15:30'),
    ('TY4PHK89', 'Mercado Bom Preço', NULL, 7, -1, '17:05')
) AS p(codigo, cliente, endereco, prazo, dia, hora)
JOIN clientes c ON c.nome = p.cliente
CROSS JOIN (SELECT (now() AT TIME ZONE 'America/Sao_Paulo')::date AS hoje) b
ORDER BY p.dia, p.hora;

INSERT INTO pedido_itens (pedido_id, produto_id, quantidade)
SELECT pe.id, pr.id, i.quantidade
FROM (VALUES
    ('CH5NABSY', 'CX-M', 20), ('CH5NABSY', 'FIT-48', 10),
    ('PDMQMNHM', 'CX-G', 15), ('PDMQMNHM', 'PLT-01', 4),
    ('8YDQZSYA', 'CX-P', 30), ('8YDQZSYA', 'ETQ-100', 5),
    ('FWWGX4V3', 'LUV-M', 20), ('FWWGX4V3', 'CX-P', 10),
    ('FTFAKUTC', 'PLT-01', 6), ('FTFAKUTC', 'FIT-48', 12),
    ('UGMU9MBA', 'PLT-01', 2),
    ('CTMCGXYY', 'CX-P', 15), ('CTMCGXYY', 'LUV-M', 10), ('CTMCGXYY', 'ETQ-100', 3),
    ('2N7QK4PX', 'CX-G', 10), ('2N7QK4PX', 'PLB-1M', 4),
    ('638GEHVN', 'CX-P', 12), ('638GEHVN', 'LUV-M', 6),
    ('BVJN9LJG', 'CX-M', 25), ('BVJN9LJG', 'FIT-48', 8),
    ('LUVWYKV4', 'CX-M', 15), ('LUVWYKV4', 'ETQ-100', 4),
    ('UNJSZ9WF', 'LUV-M', 15), ('UNJSZ9WF', 'CX-P', 20),
    ('PKFTYEYY', 'PLB-1M', 10), ('PKFTYEYY', 'FIT-48', 6),
    ('GNFGX3B3', 'CX-M', 10), ('GNFGX3B3', 'ETQ-100', 2),
    ('TY4PHK89', 'CX-G', 5), ('TY4PHK89', 'FIT-48', 4)
) AS i(codigo, produto, quantidade)
JOIN pedidos pe ON pe.codigo_consulta = i.codigo
JOIN produtos pr ON pr.codigo = i.produto
ORDER BY pe.id, pr.id;

-- Histórico (RF07): uma linha por mudança de status, com data, hora e usuário (RN01).
INSERT INTO pedido_historico (pedido_id, status, data_hora, usuario_id)
SELECT pe.id, h.status, ((b.hoje + h.dia) + h.hora::time) AT TIME ZONE 'America/Sao_Paulo', u.id
FROM (VALUES
    ('CH5NABSY', 'CRIADO', -30, '09:10', 'admin@sglu.example'),
    ('CH5NABSY', 'EM_SEPARACAO', -29, '10:30', 'operador@sglu.example'),
    ('CH5NABSY', 'DESPACHADO', -29, '15:00', 'operador@sglu.example'),
    ('CH5NABSY', 'EM_TRANSITO', -28, '08:20', 'juliana.prado@sglu.example'),
    ('CH5NABSY', 'ENTREGUE', -27, '14:40', 'juliana.prado@sglu.example'),

    ('PDMQMNHM', 'CRIADO', -27, '08:45', 'operador@sglu.example'),
    ('PDMQMNHM', 'EM_SEPARACAO', -26, '09:00', 'operador@sglu.example'),
    ('PDMQMNHM', 'DESPACHADO', -26, '16:10', 'operador@sglu.example'),
    ('PDMQMNHM', 'EM_TRANSITO', -25, '07:50', 'juliana.prado@sglu.example'),
    ('PDMQMNHM', 'ENTREGUE', -24, '11:30', 'juliana.prado@sglu.example'),

    ('8YDQZSYA', 'CRIADO', -22, '10:00', 'admin@sglu.example'),
    ('8YDQZSYA', 'EM_SEPARACAO', -21, '09:30', 'operador@sglu.example'),
    ('8YDQZSYA', 'DESPACHADO', -21, '14:00', 'operador@sglu.example'),
    ('8YDQZSYA', 'EM_TRANSITO', -20, '08:00', 'juliana.prado@sglu.example'),
    ('8YDQZSYA', 'ENTREGUE', -19, '10:15', 'juliana.prado@sglu.example'),

    ('FWWGX4V3', 'CRIADO', -18, '13:20', 'operador@sglu.example'),
    ('FWWGX4V3', 'EM_SEPARACAO', -17, '08:40', 'operador@sglu.example'),
    ('FWWGX4V3', 'DESPACHADO', -17, '11:00', 'operador@sglu.example'),
    ('FWWGX4V3', 'EM_TRANSITO', -17, '13:30', 'juliana.prado@sglu.example'),
    ('FWWGX4V3', 'ENTREGUE', -16, '09:50', 'juliana.prado@sglu.example'),

    ('FTFAKUTC', 'CRIADO', -14, '09:00', 'admin@sglu.example'),
    ('FTFAKUTC', 'EM_SEPARACAO', -13, '10:00', 'operador@sglu.example'),
    ('FTFAKUTC', 'DESPACHADO', -12, '15:30', 'operador@sglu.example'),
    ('FTFAKUTC', 'EM_TRANSITO', -11, '08:10', 'juliana.prado@sglu.example'),
    ('FTFAKUTC', 'ENTREGUE', -8, '16:20', 'juliana.prado@sglu.example'),

    ('UGMU9MBA', 'CRIADO', -10, '10:00', 'operador@sglu.example'),
    ('UGMU9MBA', 'CANCELADO', -9, '09:00', 'admin@sglu.example'),

    ('CTMCGXYY', 'CRIADO', -9, '08:30', 'admin@sglu.example'),
    ('CTMCGXYY', 'EM_SEPARACAO', -8, '09:15', 'operador@sglu.example'),
    ('CTMCGXYY', 'DESPACHADO', -8, '14:00', 'operador@sglu.example'),
    ('CTMCGXYY', 'EM_TRANSITO', -7, '08:00', 'juliana.prado@sglu.example'),
    ('CTMCGXYY', 'ENTREGUE', -6, '11:00', 'juliana.prado@sglu.example'),

    ('2N7QK4PX', 'CRIADO', -8, '11:00', 'operador@sglu.example'),
    ('2N7QK4PX', 'EM_SEPARACAO', -7, '09:30', 'operador@sglu.example'),
    ('2N7QK4PX', 'DESPACHADO', -6, '15:00', 'operador@sglu.example'),
    ('2N7QK4PX', 'EM_TRANSITO', -5, '08:15', 'juliana.prado@sglu.example'),

    ('638GEHVN', 'CRIADO', -7, '09:40', 'admin@sglu.example'),
    ('638GEHVN', 'EM_SEPARACAO', -6, '11:00', 'operador@sglu.example'),

    ('BVJN9LJG', 'CRIADO', -6, '10:30', 'operador@sglu.example'),
    ('BVJN9LJG', 'EM_SEPARACAO', -5, '09:00', 'operador@sglu.example'),
    ('BVJN9LJG', 'DESPACHADO', -5, '13:40', 'operador@sglu.example'),
    ('BVJN9LJG', 'EM_TRANSITO', -4, '08:30', 'juliana.prado@sglu.example'),
    ('BVJN9LJG', 'ENTREGUE', -2, '15:10', 'juliana.prado@sglu.example'),

    ('LUVWYKV4', 'CRIADO', -4, '09:20', 'admin@sglu.example'),
    ('LUVWYKV4', 'EM_SEPARACAO', -3, '10:00', 'operador@sglu.example'),
    ('LUVWYKV4', 'DESPACHADO', -2, '14:20', 'operador@sglu.example'),
    ('LUVWYKV4', 'EM_TRANSITO', -1, '08:00', 'juliana.prado@sglu.example'),

    ('UNJSZ9WF', 'CRIADO', -3, '14:00', 'operador@sglu.example'),
    ('UNJSZ9WF', 'EM_SEPARACAO', -2, '09:10', 'operador@sglu.example'),
    ('UNJSZ9WF', 'DESPACHADO', -1, '16:30', 'operador@sglu.example'),

    ('PKFTYEYY', 'CRIADO', -2, '08:50', 'admin@sglu.example'),
    ('PKFTYEYY', 'EM_SEPARACAO', -1, '10:20', 'operador@sglu.example'),

    ('GNFGX3B3', 'CRIADO', -1, '15:30', 'admin@sglu.example'),

    ('TY4PHK89', 'CRIADO', -1, '17:05', 'operador@sglu.example')
) AS h(codigo, status, dia, hora, email)
JOIN pedidos pe ON pe.codigo_consulta = h.codigo
JOIN usuarios u ON u.email = h.email
CROSS JOIN (SELECT (now() AT TIME ZONE 'America/Sao_Paulo')::date AS hoje) b
ORDER BY pe.id, h.dia, h.hora;

-- O status atual é o da última mudança registrada no histórico.
UPDATE pedidos pe
SET status = (
    SELECT h.status FROM pedido_historico h
    WHERE h.pedido_id = pe.id
    ORDER BY h.data_hora DESC, h.id DESC
    LIMIT 1
);

-- Ocorrências (RF14): registradas antes de o pedido ser encerrado; não mudam o status.
INSERT INTO pedido_ocorrencias (pedido_id, tipo, descricao, data_ocorrencia, data_hora, usuario_id)
SELECT pe.id, o.tipo, o.descricao, b.hoje + o.dia,
       ((b.hoje + o.dia) + o.hora::time) AT TIME ZONE 'America/Sao_Paulo', u.id
FROM (VALUES
    ('PDMQMNHM', 'ATRASO', 'Caminhão retido na vistoria da rodovia. Entrega reagendada para o dia seguinte.',
        -25, '17:00', 'juliana.prado@sglu.example'),
    ('FWWGX4V3', 'AVARIA', 'Uma caixa chegou amassada na descarga. Conteúdo conferido com o cliente, sem perdas.',
        -16, '09:40', 'juliana.prado@sglu.example'),
    ('FTFAKUTC', 'DESTINATARIO_AUSENTE', 'Portão fechado e ninguém atendeu no horário combinado. Nova tentativa agendada.',
        -10, '15:00', 'juliana.prado@sglu.example'),
    ('2N7QK4PX', 'ATRASO', 'Rota interditada por obras. Previsão de entrega em dois dias úteis.',
        -3, '17:30', 'juliana.prado@sglu.example')
) AS o(codigo, tipo, descricao, dia, hora, email)
JOIN pedidos pe ON pe.codigo_consulta = o.codigo
JOIN usuarios u ON u.email = o.email
CROSS JOIN (SELECT (now() AT TIME ZONE 'America/Sao_Paulo')::date AS hoje) b
ORDER BY pe.id;
