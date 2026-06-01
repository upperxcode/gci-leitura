-- 1. Tabela de Campanhas
CREATE TABLE IF NOT EXISTS public.notification_campaigns (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    condominio_id int REFERENCES public.condominios(id),
    title text NOT NULL,
    body text NOT NULL,
    grupos text[] DEFAULT '{}',
    pessoas_ids int[] DEFAULT '{}',
    slug_evento text,
    created_at timestamptz DEFAULT now(),
    created_by uuid REFERENCES auth.users(id)
);

ALTER TABLE public.notification_campaigns ENABLE ROW LEVEL SECURITY;

-- 2. Função de Resolução de Destinatários (The Brain)
CREATE OR REPLACE FUNCTION public.resolve_notification_targets(
    p_condominio_id int,
    p_grupos text[],
    p_pessoas_ids int[]
)
RETURNS TABLE (
    pessoa_id int,
    user_id uuid,
    email text,
    telefone text,
    nome text
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    final_pessoa_ids int[];
BEGIN
    -- A. Resolve Moradores
    IF 'moradores' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT lp.pessoa_id 
            FROM public.lotes_pessoas lp
            WHERE lp.condominio_id = p_condominio_id AND lp.eh_morador = true
        ));
    END IF;

    -- B. Resolve Titulares
    IF 'titulares' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT lp.pessoa_id 
            FROM public.lotes_pessoas lp
            WHERE lp.condominio_id = p_condominio_id AND (lp.eh_proprietario = true OR lp.eh_responsavel = true)
        ));
    END IF;

    -- C. Resolve Funcionários
    IF 'funcionarios' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT f.pessoa_id 
            FROM public.funcionarios f
            WHERE f.condominio_id = p_condominio_id AND f.ativo = true
        ));
    END IF;

    -- D. Geral Moradores
    IF 'geral_moradores' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT lp.pessoa_id FROM public.lotes_pessoas lp WHERE lp.eh_morador = true
        ));
    END IF;

    -- E. Geral Funcionários
    IF 'geral_funcionarios' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT f.pessoa_id FROM public.funcionarios f WHERE f.ativo = true
        ));
    END IF;

    -- F. Adiciona IDs individuais
    final_pessoa_ids := array_cat(final_pessoa_ids, p_pessoas_ids);

    -- G. Retorna lista única vinculando com profiles
    RETURN QUERY
    WITH unique_ids AS (
        SELECT DISTINCT unnest(final_pessoa_ids) as p_id
    )
    SELECT 
        u.p_id as pessoa_id,
        p.id as user_id,
        pe.email,
        pe.telefone,
        pe.nome
    FROM unique_ids u
    LEFT JOIN public.profiles p ON p.pessoa_id = u.p_id
    LEFT JOIN public.pessoas pe ON pe.id = u.p_id;
END;
$$;
