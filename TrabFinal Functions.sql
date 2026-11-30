CREATE OR REPLACE FUNCTION buscar_jogador_ou_equipe(p_busca VARCHAR(50))
RETURNS TABLE (jogador VARCHAR(50), nickname VARCHAR(50), funcao VARCHAR(50), equipe VARCHAR(50))
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM jogador j
        JOIN jogador_equipe je ON je.idjogador = j.id
        WHERE LOWER(j.nickname) = LOWER(p_busca) AND je.data_saida IS NULL
    ) THEN
        RETURN QUERY
        SELECT j.nome, j.nickname, je.funcao, e.nome
        FROM jogador j
        JOIN jogador_equipe je ON je.idjogador = j.id
        JOIN equipe e ON e.id = je.idequipe
        WHERE LOWER(j.nickname) = LOWER(p_busca) AND je.data_saida IS NULL;
    ELSE
        RETURN QUERY
        SELECT j.nome, j.nickname, je.funcao, e.nome
        FROM equipe e
        JOIN jogador_equipe je ON je.idequipe = e.id
        JOIN jogador j ON j.id = je.idjogador
        WHERE LOWER(e.nome) = LOWER(p_busca) AND je.data_saida IS NULL;
    END IF;
END;
$$;

CREATE OR REPLACE FUNCTION calcular_kda(
    p_nickname VARCHAR(50), p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS NUMERIC
LANGUAGE plpgsql AS $$
DECLARE
    v_kda NUMERIC;
BEGIN
    SELECT ROUND((SUM(ej.abates) + SUM(ej.assistencias))::NUMERIC /
                 GREATEST(SUM(ej.mortes), 1), 2)
    INTO v_kda
    FROM estatistica_jogador ej
    JOIN jogador j ON j.id = ej.idjogador
    JOIN partida p ON p.id = ej.idpartida
    JOIN fase f ON f.id = p.idfase
    JOIN evento ev ON ev.id = f.idevento
    WHERE LOWER(j.nickname) = LOWER(p_nickname)
      AND (p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento));

    RETURN v_kda;
END;
$$;

CREATE OR REPLACE FUNCTION recomendar_jogadores(
    p_funcao VARCHAR(50), p_equipe_excluir VARCHAR(50) DEFAULT NULL,
    p_limite INTEGER DEFAULT 10
)
RETURNS TABLE (
    nickname VARCHAR(50), equipe_atual VARCHAR(50), funcao VARCHAR(50),
    series BIGINT, kda NUMERIC, dano_medio NUMERIC, abates_medios NUMERIC
)
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT j.nickname, COALESCE(e.nome, 'Sem equipe')::VARCHAR(50), je.funcao,
           COUNT(*),
           ROUND((SUM(ej.abates) + SUM(ej.assistencias))::NUMERIC /
                 GREATEST(SUM(ej.mortes), 1), 2),
           ROUND(AVG(ej.dano), 2),
           ROUND(AVG(ej.abates), 2)
    FROM jogador j
    JOIN jogador_equipe je ON je.id = (
        SELECT je2.id
        FROM jogador_equipe je2
        WHERE je2.idjogador = j.id
        ORDER BY (je2.data_saida IS NULL) DESC,
                 je2.data_entrada DESC, je2.id DESC
        LIMIT 1
    )
    LEFT JOIN equipe e ON e.id = je.idequipe AND je.data_saida IS NULL
    JOIN estatistica_jogador ej ON ej.idjogador = j.id
    WHERE LOWER(je.funcao) = LOWER(p_funcao)
      AND (p_equipe_excluir IS NULL OR e.id IS NULL OR
           LOWER(e.nome) <> LOWER(p_equipe_excluir))
    GROUP BY j.id, j.nickname, e.nome, je.funcao
    ORDER BY 5 DESC, 6 DESC
    LIMIT GREATEST(p_limite, 0);
END;
$$;

CREATE OR REPLACE FUNCTION comparar_jogadores(
    p_nickname1 VARCHAR(50), p_nickname2 VARCHAR(50),
    p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS TABLE (
    nickname VARCHAR(50), equipe_atual VARCHAR(50), funcao VARCHAR(50),
    series BIGINT, abates BIGINT, mortes BIGINT, assistencias BIGINT,
    ouro BIGINT, dano BIGINT, kda NUMERIC, dano_medio NUMERIC
)
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT j.nickname, COALESCE(e.nome, 'Sem equipe')::VARCHAR(50), je.funcao,
           COALESCE(t.series, 0), COALESCE(t.abates, 0),
           COALESCE(t.mortes, 0), COALESCE(t.assistencias, 0),
           COALESCE(t.ouro, 0), COALESCE(t.dano, 0),
           ROUND((t.abates + t.assistencias)::NUMERIC /
                 GREATEST(t.mortes, 1), 2),
           ROUND(t.dano::NUMERIC / NULLIF(t.series, 0), 2)
    FROM jogador j
    LEFT JOIN jogador_equipe je ON je.id = (
        SELECT je2.id
        FROM jogador_equipe je2
        WHERE je2.idjogador = j.id
        ORDER BY (je2.data_saida IS NULL) DESC,
                 je2.data_entrada DESC, je2.id DESC
        LIMIT 1
    )
    LEFT JOIN equipe e ON e.id = je.idequipe AND je.data_saida IS NULL
    LEFT JOIN (
        SELECT ej.idjogador, COUNT(*) AS series,
               SUM(ej.abates) AS abates, SUM(ej.mortes) AS mortes,
               SUM(ej.assistencias) AS assistencias,
               SUM(ej.ouro) AS ouro, SUM(ej.dano) AS dano
        FROM estatistica_jogador ej
        JOIN partida p ON p.id = ej.idpartida
        JOIN fase f ON f.id = p.idfase
        JOIN evento ev ON ev.id = f.idevento
        WHERE p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento)
        GROUP BY ej.idjogador
    ) t ON t.idjogador = j.id
    WHERE LOWER(j.nickname) IN (LOWER(p_nickname1), LOWER(p_nickname2))
    ORDER BY CASE WHEN LOWER(j.nickname) = LOWER(p_nickname1) THEN 1 ELSE 2 END, j.nickname;
END;
$$;

CREATE OR REPLACE FUNCTION comparar_equipes(
    p_equipe1 VARCHAR(50), p_equipe2 VARCHAR(50),
    p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS TABLE (
    equipe VARCHAR(50), series BIGINT, vitorias BIGINT, derrotas BIGINT,
    aproveitamento NUMERIC, abates BIGINT, mortes BIGINT,
    assistencias BIGINT, ouro_total BIGINT
)
LANGUAGE plpgsql AS $$
BEGIN
    RETURN QUERY
    SELECT e.nome,
           COALESCE(t.series, 0), COALESCE(t.vitorias, 0),
           COALESCE(t.series - t.vitorias, 0),
           COALESCE(ROUND(100.0 * t.vitorias / NULLIF(t.series, 0), 2), 0),
           COALESCE(t.abates, 0), COALESCE(t.mortes, 0),
           COALESCE(t.assistencias, 0), COALESCE(t.ouro_total, 0)
    FROM equipe e
    LEFT JOIN (
        SELECT pe.idequipe, COUNT(*) AS series,
               COUNT(CASE WHEN pe.vencedor THEN 1 END) AS vitorias,
               SUM(pe.abates) AS abates, SUM(pe.mortes) AS mortes,
               SUM(pe.assistencias) AS assistencias,
               SUM(pe.ouro_total) AS ouro_total
        FROM partida_equipe pe
        JOIN partida p ON p.id = pe.idpartida
        JOIN fase f ON f.id = p.idfase
        JOIN evento ev ON ev.id = f.idevento
        WHERE p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento)
        GROUP BY pe.idequipe
    ) t ON t.idequipe = e.id
    WHERE LOWER(e.nome) IN (LOWER(p_equipe1), LOWER(p_equipe2))
    ORDER BY CASE WHEN LOWER(e.nome) = LOWER(p_equipe1) THEN 1 ELSE 2 END, e.nome;
END;
$$;

CREATE OR REPLACE FUNCTION calcular_taxa_vitorias(
    p_equipe VARCHAR(50), p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS NUMERIC
LANGUAGE plpgsql AS $$
DECLARE
    v_taxa NUMERIC;
BEGIN
    SELECT COALESCE(ROUND(100.0 * COUNT(CASE WHEN pe.vencedor THEN 1 END) /
                          NULLIF(COUNT(*), 0), 2), 0)
    INTO v_taxa
    FROM partida_equipe pe
    JOIN equipe e ON e.id = pe.idequipe
    JOIN partida p ON p.id = pe.idpartida
    JOIN fase f ON f.id = p.idfase
    JOIN evento ev ON ev.id = f.idevento
    WHERE LOWER(e.nome) = LOWER(p_equipe)
      AND (p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento));

    RETURN v_taxa;
END;
$$;

CREATE OR REPLACE FUNCTION buscar_melhor_jogador(
    p_estatistica VARCHAR(30), p_funcao VARCHAR(50) DEFAULT NULL,
    p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS TABLE (
    nickname VARCHAR(50), equipe VARCHAR(50), funcao VARCHAR(50),
    series BIGINT, estatistica VARCHAR(30), valor NUMERIC
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_estatistica IS NULL OR LOWER(p_estatistica) NOT IN
       ('abates', 'assistencias', 'ouro', 'dano', 'kda', 'media_abates', 'media_dano') THEN
        RAISE EXCEPTION 'Estatística inválida.';
    END IF;

    RETURN QUERY
    SELECT t.nickname, t.equipe, t.funcao, t.series,
           LOWER(p_estatistica)::VARCHAR(30),
           CASE LOWER(p_estatistica)
               WHEN 'abates' THEN t.abates::NUMERIC
               WHEN 'assistencias' THEN t.assistencias::NUMERIC
               WHEN 'ouro' THEN t.ouro::NUMERIC
               WHEN 'dano' THEN t.dano::NUMERIC
               WHEN 'kda' THEN ROUND((t.abates + t.assistencias)::NUMERIC /
                                    GREATEST(t.mortes, 1), 2)
               WHEN 'media_abates' THEN ROUND(t.abates::NUMERIC / t.series, 2)
               WHEN 'media_dano' THEN ROUND(t.dano::NUMERIC / t.series, 2)
           END AS valor
    FROM (
        SELECT j.nickname, e.nome AS equipe, je.funcao, COUNT(*) AS series,
               SUM(ej.abates) AS abates, SUM(ej.mortes) AS mortes,
               SUM(ej.assistencias) AS assistencias,
               SUM(ej.ouro) AS ouro, SUM(ej.dano) AS dano
        FROM jogador j
        JOIN jogador_equipe je ON je.idjogador = j.id AND je.data_saida IS NULL
        JOIN equipe e ON e.id = je.idequipe
        JOIN estatistica_jogador ej ON ej.idjogador = j.id
        JOIN partida p ON p.id = ej.idpartida
        JOIN fase f ON f.id = p.idfase
        JOIN evento ev ON ev.id = f.idevento
        WHERE (p_funcao IS NULL OR LOWER(je.funcao) = LOWER(p_funcao))
          AND (p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento))
        GROUP BY j.id, j.nickname, e.nome, je.funcao
    ) t
    ORDER BY 6 DESC, t.series DESC, t.nickname
    LIMIT 1;
END;
$$;

CREATE OR REPLACE FUNCTION calcular_audiencia_equipe(
    p_equipe VARCHAR(50), p_plataforma VARCHAR(50) DEFAULT NULL,
    p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql AS $$
DECLARE
    v_audiencia BIGINT;
BEGIN
    SELECT COALESCE(SUM(t.visualizacoes), 0)::BIGINT
    INTO v_audiencia
    FROM equipe e
    JOIN partida_equipe pe ON pe.idequipe = e.id
    JOIN partida p ON p.id = pe.idpartida
    JOIN fase f ON f.id = p.idfase
    JOIN evento ev ON ev.id = f.idevento
    JOIN transmissao t ON t.idpartida = p.id
    WHERE LOWER(e.nome) = LOWER(p_equipe)
      AND (p_plataforma IS NULL OR LOWER(t.plataforma) = LOWER(p_plataforma))
      AND (p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento));

    RETURN v_audiencia;
END;
$$;

CREATE OR REPLACE FUNCTION calcular_premiacao_total(
    p_equipe VARCHAR(50), p_evento VARCHAR(50) DEFAULT NULL
)
RETURNS NUMERIC
LANGUAGE plpgsql AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(pr.valor::NUMERIC), 0)
    INTO v_total
    FROM premiacao pr
    JOIN equipe e ON e.id = pr.idequipe
    JOIN evento ev ON ev.id = pr.idevento
    WHERE LOWER(e.nome) = LOWER(p_equipe)
      AND (p_evento IS NULL OR LOWER(ev.nome) = LOWER(p_evento));

    RETURN v_total;
END;
$$;
