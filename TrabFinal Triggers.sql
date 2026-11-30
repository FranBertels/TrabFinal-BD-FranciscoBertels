    CREATE OR REPLACE FUNCTION fn_trg_impedir_duplo_vinculo()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.data_saida IS NULL AND EXISTS (
        SELECT 1 FROM jogador_equipe
        WHERE idjogador = NEW.idjogador AND data_saida IS NULL AND id <> NEW.id
    ) THEN
        RAISE EXCEPTION 'O jogador já possui uma equipe ativa.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_impedir_duplo_vinculo
BEFORE INSERT OR UPDATE ON jogador_equipe
FOR EACH ROW EXECUTE FUNCTION fn_trg_impedir_duplo_vinculo();

CREATE OR REPLACE FUNCTION fn_trg_validar_datas_contrato()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.data_saida IS NOT NULL AND NEW.data_saida < NEW.data_entrada THEN
        RAISE EXCEPTION 'A saída não pode ser anterior à entrada.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_validar_datas_contrato
BEFORE INSERT OR UPDATE ON jogador_equipe
FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_datas_contrato();

CREATE OR REPLACE FUNCTION fn_trg_validar_participante()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM jogador_equipe je
        JOIN partida_equipe pe ON pe.idequipe = je.idequipe
        JOIN partida p ON p.id = pe.idpartida
        WHERE je.idjogador = NEW.idjogador
          AND pe.idpartida = NEW.idpartida
          AND je.data_entrada <= p.hor_inicio::DATE
          AND (je.data_saida IS NULL OR je.data_saida >= p.hor_inicio::DATE)
    ) THEN
        RAISE EXCEPTION 'Jogador não participou desta partida.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM estatistica_jogador
        WHERE idjogador = NEW.idjogador AND idpartida = NEW.idpartida
          AND id <> NEW.id
    ) THEN
        RAISE EXCEPTION 'Já existem estatísticas para este jogador na partida.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_validar_participante
BEFORE INSERT OR UPDATE ON estatistica_jogador
FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_participante();

CREATE OR REPLACE FUNCTION fn_trg_impedir_duplo_vencedor()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.vencedor = TRUE AND EXISTS (
        SELECT 1 FROM partida_equipe
        WHERE idpartida = NEW.idpartida AND vencedor = TRUE AND id <> NEW.id
    ) THEN
        RAISE EXCEPTION 'Esta partida já possui uma equipe vencedora.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_impedir_duplo_vencedor
BEFORE INSERT OR UPDATE ON partida_equipe
FOR EACH ROW EXECUTE FUNCTION fn_trg_impedir_duplo_vencedor();

CREATE OR REPLACE FUNCTION fn_trg_validar_equipes_partida()
RETURNS TRIGGER
LANGUAGE plpgsql AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM partida_equipe
        WHERE idpartida = NEW.idpartida AND idequipe = NEW.idequipe
          AND id <> NEW.id
    ) THEN
        RAISE EXCEPTION 'Equipe já registrada nesta partida.';
    END IF;

    IF (SELECT COUNT(*) FROM partida_equipe
        WHERE idpartida = NEW.idpartida AND id <> NEW.id) >= 2 THEN
        RAISE EXCEPTION 'Uma partida só pode ter duas equipes.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_validar_equipes_partida
BEFORE INSERT OR UPDATE ON partida_equipe
FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_equipes_partida();
