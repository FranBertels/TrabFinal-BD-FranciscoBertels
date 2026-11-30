CREATE OR REPLACE VIEW vw_elenco_equipes AS
SELECT e.id AS idequipe, e.nome AS equipe, e.tag, r.nome AS regiao,
       j.id AS idjogador, j.nome AS jogador, j.nickname,
       je.funcao, je.data_entrada
FROM equipe e
JOIN regiao r ON r.id = e.idregiao
LEFT JOIN jogador_equipe je ON je.idequipe = e.id AND je.data_saida IS NULL
LEFT JOIN jogador j ON j.id = je.idjogador;

CREATE OR REPLACE VIEW vw_ranking_jogadores AS
SELECT ROW_NUMBER() OVER (ORDER BY t.kda DESC, t.media_dano DESC, t.series DESC, t.nickname) AS posicao,
       t.idjogador, t.jogador, t.nickname, t.equipe, t.funcao,
       t.series, t.abates, t.mortes, t.assistencias,
       t.ouro, t.dano, t.kda, t.media_abates, t.media_dano
FROM (
    SELECT j.id AS idjogador, j.nome AS jogador, j.nickname,
           e.nome AS equipe, je.funcao,
           COUNT(*) AS series,
           SUM(ej.abates) AS abates,
           SUM(ej.mortes) AS mortes,
           SUM(ej.assistencias) AS assistencias,
           SUM(ej.ouro) AS ouro,
           SUM(ej.dano) AS dano,
           ROUND((SUM(ej.abates) + SUM(ej.assistencias))::NUMERIC /
                 GREATEST(SUM(ej.mortes), 1), 2) AS kda,
           ROUND(AVG(ej.abates), 2) AS media_abates,
           ROUND(AVG(ej.dano), 2) AS media_dano
    FROM estatistica_jogador ej
    JOIN jogador j ON j.id = ej.idjogador
    LEFT JOIN jogador_equipe je ON je.idjogador = j.id AND je.data_saida IS NULL
    LEFT JOIN equipe e ON e.id = je.idequipe
    GROUP BY j.id, j.nome, j.nickname, e.nome, je.funcao
) t;

CREATE OR REPLACE VIEW vw_desempenho_equipes AS
SELECT e.id AS idequipe, e.nome AS equipe, r.nome AS regiao,
       COUNT(pe.id) AS series,
       COUNT(CASE WHEN pe.vencedor THEN 1 END) AS vitorias,
       COUNT(CASE WHEN pe.vencedor = FALSE THEN 1 END) AS derrotas,
       COALESCE(ROUND(100.0 * COUNT(CASE WHEN pe.vencedor THEN 1 END) /
                      NULLIF(COUNT(pe.id), 0), 2), 0) AS aproveitamento,
       COALESCE(SUM(pe.abates), 0) AS abates,
       COALESCE(SUM(pe.mortes), 0) AS mortes,
       COALESCE(SUM(pe.assistencias), 0) AS assistencias,
       COALESCE(SUM(pe.ouro_total), 0) AS ouro_total
FROM equipe e
JOIN regiao r ON r.id = e.idregiao
LEFT JOIN partida_equipe pe ON pe.idequipe = e.id
GROUP BY e.id, e.nome, r.nome;

CREATE OR REPLACE VIEW vw_audiencia_equipes AS
SELECT ROW_NUMBER() OVER (ORDER BY COALESCE(SUM(t.total), 0) DESC, e.nome) AS posicao,
       e.id AS idequipe, e.nome AS equipe, r.nome AS regiao,
       COUNT(pe.id) AS series_disputadas,
       COALESCE(SUM(t.total), 0)::BIGINT AS visualizacoes
FROM equipe e
JOIN regiao r ON r.id = e.idregiao
LEFT JOIN partida_equipe pe ON pe.idequipe = e.id
LEFT JOIN (
    SELECT idpartida, SUM(visualizacoes) AS total
    FROM transmissao
    GROUP BY idpartida
) t ON t.idpartida = pe.idpartida
GROUP BY e.id, e.nome, r.nome;

CREATE OR REPLACE VIEW vw_audiencia_plataformas AS
SELECT plataforma,
       COUNT(DISTINCT idpartida) AS series_transmitidas,
       COUNT(*) AS transmissoes_registradas,
       SUM(visualizacoes)::BIGINT AS visualizacoes,
       ROUND(AVG(visualizacoes), 2) AS media_por_transmissao
FROM transmissao
GROUP BY plataforma;

CREATE OR REPLACE VIEW vw_premiacao_equipes AS
SELECT ev.id AS idevento, ev.nome AS evento,
       e.id AS idequipe, e.nome AS equipe, r.nome AS regiao,
       pr.posicao, pr.valor, pr.valor::NUMERIC AS valor_numerico
FROM premiacao pr
JOIN evento ev ON ev.id = pr.idevento
JOIN equipe e ON e.id = pr.idequipe
JOIN regiao r ON r.id = e.idregiao;

CREATE OR REPLACE VIEW vw_jogadores_disponiveis AS
SELECT j.id AS idjogador, j.nome AS jogador, j.nickname, j.email
FROM jogador j
LEFT JOIN jogador_equipe je ON je.idjogador = j.id AND je.data_saida IS NULL
WHERE je.id IS NULL;

CREATE OR REPLACE VIEW vw_ranking_regioes AS
SELECT ROW_NUMBER() OVER (
           ORDER BY COALESCE(ROUND(100.0 * COUNT(CASE WHEN pe.vencedor THEN 1 END) /
                      NULLIF(COUNT(pe.id), 0), 2), 0) DESC, r.nome
       ) AS posicao,
       r.id AS idregiao, r.nome AS regiao,
       COUNT(DISTINCT e.id) AS equipes_cadastradas,
       COUNT(pe.id) AS participacoes_em_series,
       COUNT(CASE WHEN pe.vencedor THEN 1 END) AS vitorias,
       COUNT(CASE WHEN pe.vencedor = FALSE THEN 1 END) AS derrotas,
       COALESCE(ROUND(100.0 * COUNT(CASE WHEN pe.vencedor THEN 1 END) /
                      NULLIF(COUNT(pe.id), 0), 2), 0) AS aproveitamento,
       COALESCE(SUM(pe.abates), 0) AS abates
FROM regiao r
LEFT JOIN equipe e ON e.idregiao = r.id
LEFT JOIN partida_equipe pe ON pe.idequipe = e.id
GROUP BY r.id, r.nome;

CREATE OR REPLACE VIEW vw_historico_partidas AS
SELECT p.id AS idpartida, ev.nome AS evento,
       f.nome AS fase, f.formato, p.hor_inicio,
       p.duracao AS duracao_minutos,
       e1.nome::VARCHAR AS equipe_1, e2.nome::VARCHAR AS equipe_2,
       (CASE WHEN pe1.vencedor THEN e1.nome
             WHEN pe2.vencedor THEN e2.nome END)::VARCHAR AS vencedora
FROM partida p
JOIN fase f ON f.id = p.idfase
JOIN evento ev ON ev.id = f.idevento
LEFT JOIN partida_equipe pe1 ON pe1.id = (
    SELECT MIN(id) FROM partida_equipe WHERE idpartida = p.id
)
LEFT JOIN partida_equipe pe2 ON pe2.id = (
    SELECT MAX(id) FROM partida_equipe
    WHERE idpartida = p.id AND id <> pe1.id
)
LEFT JOIN equipe e1 ON e1.id = pe1.idequipe
LEFT JOIN equipe e2 ON e2.id = pe2.idequipe;

CREATE OR REPLACE VIEW vw_melhores_por_funcao AS
SELECT ROW_NUMBER() OVER (
           PARTITION BY funcao ORDER BY kda DESC, media_dano DESC, series DESC, nickname
       ) AS posicao_na_funcao,
       funcao, nickname, equipe, series, abates, mortes,
       assistencias, kda, media_abates, media_dano
FROM vw_ranking_jogadores
WHERE funcao IS NOT NULL;
