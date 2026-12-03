-- =====================================================================================
-- Base de demonstração do SGLU (RNF06): somente dados fictícios.
--
-- Estes scripts ficam fora de db/migration e só rodam com o profile "demo"
-- (application-demo.properties acrescenta classpath:db/demo às localizações do Flyway).
-- Não rodam nos testes nem nas bases normais.
--
-- Ordem: V10_1 cadastros -> V10_2 pedidos -> V10_3 estoque e conferência final.
-- As datas são relativas ao dia em que a base é populada (fuso America/Sao_Paulo),
-- para que atrasos, prazos e relatórios façam sentido em qualquer data de apresentação.
--
-- Senha de todos os usuários de demonstração: Demo@SGLU2026 (guardada só como hash BCrypt).
-- Nunca ative o profile "demo" em uma base com dados reais.
-- =====================================================================================

-- A demonstração precisa de uma base nova: só o Administrador inicial (bootstrap) pode existir.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM clientes) OR EXISTS (SELECT 1 FROM produtos) OR EXISTS (SELECT 1 FROM pedidos)
            OR EXISTS (SELECT 1 FROM movimentacoes_estoque) THEN
        RAISE EXCEPTION 'Dados de demonstração não aplicados: a base já tem clientes, produtos, pedidos ou movimentações. '
            'Use o profile demo somente em uma base nova (docker compose down -v apaga o volume atual).';
    END IF;
END $$;

INSERT INTO usuarios (nome, email, senha_hash, perfil) VALUES
    ('Mariana Costa', 'admin@sglu.example', '$2a$10$d.dOnJjViR/XrgDjCwIm/OsbtNTo0akZL3bFmrRNzvxpMJwqIrp1q', 'ADMINISTRADOR'),
    ('Rafael Lima', 'operador@sglu.example', '$2a$10$d.dOnJjViR/XrgDjCwIm/OsbtNTo0akZL3bFmrRNzvxpMJwqIrp1q', 'OPERADOR'),
    ('Juliana Prado', 'juliana.prado@sglu.example', '$2a$10$d.dOnJjViR/XrgDjCwIm/OsbtNTo0akZL3bFmrRNzvxpMJwqIrp1q', 'OPERADOR');

INSERT INTO clientes (nome, telefone, endereco) VALUES
    ('Papelaria Ponto Azul', '(15) 3333-0101', 'Rua das Acácias, 120 – Centro, Sorocaba/SP'),
    ('Mercado Bom Preço', '(15) 3333-0202', 'Avenida dos Ipês, 2450 – Jardim Primavera, Sorocaba/SP'),
    ('Colégio Horizonte', '(15) 3333-0303', 'Rua do Saber, 45 – Vila Nova, Votorantim/SP'),
    ('Farmácia Vida Plena', '(15) 99876-0404', 'Rua Sete Lagoas, 300 – Centro, Itu/SP'),
    ('Oficina Engrenagem', '(15) 3333-0505', 'Estrada do Ferreiro, km 3 – Zona Rural, Araçoiaba da Serra/SP'),
    ('Laboratório Ômega Análises', '(15) 98765-0606', 'Rua Pasteur, 88 – Jardim Europa, Sorocaba/SP');

-- O saldo começa em zero (V5) e é calculado em V10_3 a partir das movimentações.
INSERT INTO produtos (codigo, nome, estoque_minimo) VALUES
    ('CX-P', 'Caixa de papelão P', 40),
    ('CX-M', 'Caixa de papelão M', 50),
    ('CX-G', 'Caixa de papelão G', 30),
    ('ETQ-100', 'Etiqueta térmica 100 × 150 mm (rolo)', 20),
    ('FIT-48', 'Fita adesiva 48 mm', 60),
    ('PLB-1M', 'Plástico bolha 1 m (rolo)', 10),
    ('PLT-01', 'Pallet de madeira', 8),
    ('LUV-M', 'Luva de proteção tamanho M (par)', 25);
