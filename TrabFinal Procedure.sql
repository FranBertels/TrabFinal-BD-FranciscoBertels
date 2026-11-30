CREATE OR REPLACE PROCEDURE contratar_jogador(
    p_nickname VARCHAR(50), p_equipe VARCHAR(50), p_funcao VARCHAR(50),
    p_data_entrada DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_jogador INT;
    v_equipe INT;
    v_funcao VARCHAR(50);
BEGIN
    SELECT id INTO v_jogador FROM jogador
    WHERE LOWER(nickname) = LOWER(p_nickname);

    SELECT id INTO v_equipe FROM equipe
    WHERE LOWER(nome) = LOWER(p_equipe);

    v_funcao := INITCAP(BTRIM(p_funcao));

    IF v_jogador IS NULL OR v_equipe IS NULL THEN
        RAISE EXCEPTION 'Jogador ou equipe não encontrado.';
    END IF;

    IF v_funcao IS NULL OR v_funcao NOT IN
       ('Topo', 'Selva', 'Meio', 'Atirador', 'Suporte') THEN
        RAISE EXCEPTION 'Função inválida.';
    END IF;

    IF EXISTS (SELECT 1 FROM jogador_equipe
               WHERE idjogador = v_jogador AND data_saida IS NULL) THEN
        RAISE EXCEPTION 'Jogador já possui uma equipe. Use transferir_jogador.';
    END IF;

    INSERT INTO jogador_equipe (data_entrada, data_saida, funcao, idjogador, idequipe)
    VALUES (p_data_entrada, NULL, v_funcao, v_jogador, v_equipe);
END;
$$;

CREATE OR REPLACE PROCEDURE transferir_jogador(
    p_nickname VARCHAR(50), p_nova_equipe VARCHAR(50), p_funcao VARCHAR(50),
    p_data_transferencia DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
DECLARE
    v_jogador INT;
    v_equipe_atual INT;
    v_equipe_nova INT;
    v_entrada DATE;
BEGIN
    SELECT j.id, je.idequipe, je.data_entrada
    INTO v_jogador, v_equipe_atual, v_entrada
    FROM jogador j
    JOIN jogador_equipe je ON je.idjogador = j.id
    WHERE LOWER(j.nickname) = LOWER(p_nickname) AND je.data_saida IS NULL;

    SELECT id INTO v_equipe_nova FROM equipe
    WHERE LOWER(nome) = LOWER(p_nova_equipe);

    IF v_jogador IS NULL OR v_equipe_nova IS NULL THEN
        RAISE EXCEPTION 'Jogador sem equipe ativa ou destino inexistente.';
    END IF;

    IF v_equipe_atual = v_equipe_nova THEN
        RAISE EXCEPTION 'O jogador já está nessa equipe.';
    END IF;

    IF p_data_transferencia IS NULL OR p_data_transferencia < v_entrada THEN
        RAISE EXCEPTION 'Data de transferência inválida.';
    END IF;

    UPDATE jogador_equipe
    SET data_saida = p_data_transferencia
    WHERE idjogador = v_jogador AND data_saida IS NULL;

    CALL contratar_jogador(p_nickname, p_nova_equipe, p_funcao, p_data_transferencia);
END;
$$;

CREATE OR REPLACE PROCEDURE dispensar_jogador(
    p_nickname VARCHAR(50), p_data_saida DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql AS $$
BEGIN
    UPDATE jogador_equipe je
    SET data_saida = p_data_saida
    FROM jogador j
    WHERE j.id = je.idjogador
      AND LOWER(j.nickname) = LOWER(p_nickname)
      AND je.data_saida IS NULL
      AND p_data_saida >= je.data_entrada;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Jogador sem vínculo ativo ou data inválida.';
    END IF;
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_resultado(
    p_idpartida INT, p_equipe_1 VARCHAR(50), p_equipe_2 VARCHAR(50),
    p_vencedora VARCHAR(50),
    p_abates_1 INT, p_mortes_1 INT, p_assistencias_1 INT, p_ouro_1 INT,
    p_abates_2 INT, p_mortes_2 INT, p_assistencias_2 INT, p_ouro_2 INT
)
LANGUAGE plpgsql AS $$
DECLARE
    v_equipe_1 INT;
    v_equipe_2 INT;
    v_vencedora INT;
BEGIN
    SELECT id INTO v_equipe_1 FROM equipe
    WHERE LOWER(nome) = LOWER(p_equipe_1);

    SELECT id INTO v_equipe_2 FROM equipe
    WHERE LOWER(nome) = LOWER(p_equipe_2);

    SELECT id INTO v_vencedora FROM equipe
    WHERE LOWER(nome) = LOWER(p_vencedora);

    IF v_equipe_1 IS NULL OR v_equipe_2 IS NULL OR v_equipe_1 = v_equipe_2 THEN
        RAISE EXCEPTION 'Equipes inválidas.';
    END IF;

    IF v_vencedora IS NULL OR v_vencedora NOT IN (v_equipe_1, v_equipe_2) THEN
        RAISE EXCEPTION 'A vencedora deve ser uma das duas equipes.';
    END IF;

    IF EXISTS (SELECT 1 FROM partida_equipe WHERE idpartida = p_idpartida) THEN
        RAISE EXCEPTION 'Esta partida já possui resultado.';
    END IF;

    IF LEAST(p_abates_1, p_mortes_1, p_assistencias_1, p_ouro_1,
             p_abates_2, p_mortes_2, p_assistencias_2, p_ouro_2) < 0 THEN
        RAISE EXCEPTION 'Estatísticas não podem ser negativas.';
    END IF;

    INSERT INTO partida_equipe
        (idpartida, idequipe, vencedor, abates, mortes, assistencias, ouro_total)
    VALUES
        (p_idpartida, v_equipe_1, v_equipe_1 = v_vencedora,
         p_abates_1, p_mortes_1, p_assistencias_1, p_ouro_1),
        (p_idpartida, v_equipe_2, v_equipe_2 = v_vencedora,
         p_abates_2, p_mortes_2, p_assistencias_2, p_ouro_2);
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_estatisticas_jogador(
    p_nickname VARCHAR(50), p_idpartida INT, p_abates INT, p_mortes INT,
    p_assistencias INT, p_ouro INT, p_dano INT
)
LANGUAGE plpgsql AS $$
DECLARE
    v_jogador INT;
BEGIN
    SELECT id INTO v_jogador FROM jogador
    WHERE LOWER(nickname) = LOWER(p_nickname);

    IF v_jogador IS NULL THEN
        RAISE EXCEPTION 'Jogador não encontrado.';
    END IF;

    IF EXISTS (SELECT 1 FROM estatistica_jogador
               WHERE idjogador = v_jogador AND idpartida = p_idpartida) THEN
        RAISE EXCEPTION 'Já existem estatísticas desse jogador nesta partida.';
    END IF;

    IF LEAST(p_abates, p_mortes, p_assistencias, p_ouro, p_dano) < 0 THEN
        RAISE EXCEPTION 'Estatísticas não podem ser negativas.';
    END IF;

    INSERT INTO estatistica_jogador
        (idjogador, idpartida, abates, mortes, assistencias, ouro, dano)
    VALUES (v_jogador, p_idpartida, p_abates, p_mortes,
            p_assistencias, p_ouro, p_dano);
END;
$$;

CREATE OR REPLACE PROCEDURE cadastrar_transmissao(
    p_idpartida INT, p_plataforma VARCHAR(50),
    p_visualizacoes BIGINT DEFAULT 0
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_plataforma IS NULL OR BTRIM(p_plataforma) = '' OR
       p_visualizacoes IS NULL OR p_visualizacoes < 0 THEN
        RAISE EXCEPTION 'Plataforma ou quantidade de visualizações inválida.';
    END IF;

    IF EXISTS (SELECT 1 FROM transmissao
               WHERE idpartida = p_idpartida
                 AND LOWER(plataforma) = LOWER(p_plataforma)) THEN
        RAISE EXCEPTION 'Transmissão já cadastrada nesta plataforma.';
    END IF;

    INSERT INTO transmissao (plataforma, visualizacoes, idpartida)
    VALUES (p_plataforma, p_visualizacoes, p_idpartida);
END;
$$;

CREATE OR REPLACE PROCEDURE registrar_premiacao(
    p_idevento INT, p_equipe VARCHAR(50), p_posicao INT, p_valor NUMERIC
)
LANGUAGE plpgsql AS $$
DECLARE
    v_equipe INT;
BEGIN
    SELECT id INTO v_equipe FROM equipe
    WHERE LOWER(nome) = LOWER(p_equipe);

    IF v_equipe IS NULL THEN
        RAISE EXCEPTION 'Equipe não encontrada.';
    END IF;

    IF p_posicao IS NULL OR p_posicao < 1 OR p_valor IS NULL OR p_valor < 0 THEN
        RAISE EXCEPTION 'Posição ou valor inválido.';
    END IF;

    IF EXISTS (SELECT 1 FROM premiacao
               WHERE idevento = p_idevento AND idequipe = v_equipe) THEN
        RAISE EXCEPTION 'A equipe já tem premiação neste evento.';
    END IF;

    INSERT INTO premiacao (posicao, valor, idevento, idequipe)
    VALUES (p_posicao, p_valor::MONEY, p_idevento, v_equipe);
END;
$$;
