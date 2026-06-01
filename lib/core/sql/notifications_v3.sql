-- ==========================================
-- SISTEMA DE NOTIFICAÇÕES V3: OMNICHANNEL E KANBAN COMPLETO (FINAL CONSOLIDADO)
-- ==========================================

-- 0. Tabela Base de Notificações
CREATE TABLE IF NOT EXISTS public.notifications (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id uuid REFERENCES auth.users(id), -- Removido NOT NULL para permitir canais externos sem login
    title text NOT NULL,
    body text NOT NULL,
    is_read boolean DEFAULT false,
    type text DEFAULT 'info', -- 'info', 'broadcast', 'event'
    channel text DEFAULT 'push', -- 'push', 'email', 'whatsapp'
    route text,
    data jsonb DEFAULT '{}',
    created_at timestamptz DEFAULT now(),
    administradora_id uuid, -- Para multi-tenancy
    pessoa_id bigint, -- Referência à pessoa (opcional, caso não tenha user_id)
    status text DEFAULT 'pending', -- 'pending', 'sent', 'error'
    processed_at timestamptz
);
ALTER TABLE public.notifications ALTER COLUMN user_id DROP NOT NULL;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS administradora_id uuid;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS pessoa_id bigint;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS is_read boolean DEFAULT false;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS type text DEFAULT 'info';
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS channel text DEFAULT 'push';
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS route text;
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS data jsonb DEFAULT '{}';

-- 2. Expansão de Papéis do Condomínio (V12)
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS sindico_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS gerente_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS sub_gerente_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS construtora_id bigint REFERENCES public.pessoas(id);

-- 1. Tabela de Templates
CREATE TABLE IF NOT EXISTS public.notification_templates (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    administradora_id uuid, -- Para multi-tenancy
    slug text UNIQUE NOT NULL,
    title_template text NOT NULL,
    body_template text NOT NULL,
    description text,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now()
);
ALTER TABLE public.notification_templates ADD COLUMN IF NOT EXISTS administradora_id uuid;

-- 2. Tabela de Grupos Manuais (Novo!)
CREATE TABLE IF NOT EXISTS public.notification_groups (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    administradora_id uuid, -- Para multi-tenancy
    condominio_id bigint NOT NULL,
    name text NOT NULL,
    slug text NOT NULL,
    created_at timestamptz DEFAULT now(),
    UNIQUE(condominio_id, slug)
);
ALTER TABLE public.notification_groups ADD COLUMN IF NOT EXISTS administradora_id uuid;

CREATE TABLE IF NOT EXISTS public.notification_group_members (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    administradora_id uuid, -- Para multi-tenancy
    group_id uuid REFERENCES public.notification_groups(id) ON DELETE CASCADE,
    pessoa_id bigint NOT NULL REFERENCES public.pessoas(id),
    created_at timestamptz DEFAULT now(),
    UNIQUE(group_id, pessoa_id)
);
ALTER TABLE public.notification_group_members ADD COLUMN IF NOT EXISTS administradora_id uuid;

-- 3. Expansão de Campanhas para Agendamento e Multi-Canal
ALTER TABLE public.notification_campaigns 
ADD COLUMN IF NOT EXISTS template_id uuid REFERENCES public.notification_templates(id),
ADD COLUMN IF NOT EXISTS scheduled_start timestamptz,
ADD COLUMN IF NOT EXISTS scheduled_end timestamptz,
ADD COLUMN IF NOT EXISTS frequency text DEFAULT 'once',
ADD COLUMN IF NOT EXISTS preferred_channels text[] DEFAULT '{push}',
ADD COLUMN IF NOT EXISTS status text DEFAULT 'sent',
ADD COLUMN IF NOT EXISTS last_sent_at timestamptz,
ADD COLUMN IF NOT EXISTS administradora_id uuid;

-- 4. Regras de Eventos Omnichannel
CREATE TABLE IF NOT EXISTS public.notification_event_rules (
    id uuid DEFAULT gen_random_uuid() PRIMARY KEY,
    administradora_id uuid, -- Para multi-tenancy
    event_name text NOT NULL,
    status_target text,
    template_id uuid REFERENCES public.notification_templates(id),
    target_roles text[] NOT NULL,
    target_groups text[] DEFAULT '{}',
    target_people_ids bigint[] DEFAULT '{}',
    preferred_channels text[] DEFAULT '{push}',
    is_active boolean DEFAULT true,
    created_at timestamptz DEFAULT now()
);
ALTER TABLE public.notification_event_rules ADD COLUMN IF NOT EXISTS administradora_id uuid;

-- Garantir colunas para tabelas existentes
ALTER TABLE public.notification_event_rules ADD COLUMN IF NOT EXISTS target_groups text[] DEFAULT '{}';
ALTER TABLE public.notification_event_rules ADD COLUMN IF NOT EXISTS target_people_ids int[] DEFAULT '{}';
ALTER TABLE public.notification_event_rules ADD COLUMN IF NOT EXISTS preferred_channels text[] DEFAULT '{push}';

-- 5. Função de Resolução de Destinatários (Refatorada para Grupos Manuais)
DROP FUNCTION IF EXISTS public.resolve_notification_targets(bigint, text[], bigint[]);
CREATE OR REPLACE FUNCTION public.resolve_notification_targets(
    p_condominio_id bigint,
    p_grupos text[],
    p_pessoas_ids bigint[]
)
RETURNS TABLE (
    pessoa_id bigint,
    nome text,
    user_id uuid,
    email text,
    telefone text
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    final_pessoa_ids bigint[] := '{}';
    v_grupo_slug text;
    v_condo_sindico_id bigint;
    v_condo_gerente_id bigint;
    v_condo_sub_gerente_id bigint;
    v_condo_construtora_id bigint;
BEGIN
    -- 1. Buscar roles vinculadas ao condomínio se for passado p_condominio_id
    IF p_condominio_id IS NOT NULL THEN
        SELECT 
            sindico_id, gerente_id, sub_gerente_id, construtora_id 
        INTO 
            v_condo_sindico_id, v_condo_gerente_id, v_condo_sub_gerente_id, v_condo_construtora_id
        FROM public.condominios 
        WHERE id = p_condominio_id;
    END IF;

    -- --- GRUPOS SISTÊMICOS (AUTOMÁTICOS) ---
    IF 'moradores' = ANY(p_grupos) OR 'grupo_moradores' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT lp.pessoa_id FROM public.lotes_pessoas lp WHERE lp.condominio_id = p_condominio_id AND lp.eh_morador = true
        ));
    END IF;

    IF 'titulares' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT lp.pessoa_id FROM public.lotes_pessoas lp WHERE lp.condominio_id = p_condominio_id AND (lp.eh_proprietario = true OR lp.eh_responsavel = true)
        ));
    END IF;

    IF 'funcionarios' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT f.pessoa_id FROM public.funcionarios f WHERE f.condominio_id = p_condominio_id AND f.ativo = true
        ));
    END IF;

    IF 'prestadores' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT p.pessoa_id FROM public.prestadores p WHERE p.ativo = true
        ));
    END IF;

    IF 'fornecedores' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT f.pessoa_id FROM public.fornecedores f WHERE f.ativo = true
        ));
    END IF;

    -- --- PAPÉIS VINCULADOS AO CONDOMÍNIO (Novos!) ---
    IF ('sindicos' = ANY(p_grupos) OR 'grupo_condominio' = ANY(p_grupos)) AND v_condo_sindico_id IS NOT NULL THEN
        final_pessoa_ids := array_append(final_pessoa_ids, v_condo_sindico_id);
    END IF;

    IF 'gerentes' = ANY(p_grupos) AND v_condo_gerente_id IS NOT NULL THEN
        final_pessoa_ids := array_append(final_pessoa_ids, v_condo_gerente_id);
    END IF;

    IF 'sub_gerentes' = ANY(p_grupos) AND v_condo_sub_gerente_id IS NOT NULL THEN
        final_pessoa_ids := array_append(final_pessoa_ids, v_condo_sub_gerente_id);
    END IF;

    IF 'construtoras' = ANY(p_grupos) AND v_condo_construtora_id IS NOT NULL THEN
        final_pessoa_ids := array_append(final_pessoa_ids, v_condo_construtora_id);
    END IF;

    -- --- PAPÉIS ESPECÍFICOS (PODE SER PASSADO VIA target_roles) ---
    -- 'gestao' representa os admins da administradora
    IF 'gestao' = ANY(p_grupos) THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT pr.pessoa_id 
            FROM public.profiles pr 
            JOIN public.condominios c ON c.id = p_condominio_id
            WHERE pr.administradora_id = c.administradora_id 
              AND pr.role @> '{admin}'::text[]
        ));
    END IF;

    -- --- GRUPOS MANUAIS (CADASTRADOS NO BANCO) ---
    FOREACH v_grupo_slug IN ARRAY p_grupos LOOP
        final_pessoa_ids := array_cat(final_pessoa_ids, ARRAY(
            SELECT m_inner.pessoa_id 
            FROM public.notification_group_members m_inner
            JOIN public.notification_groups g_inner ON g_inner.id = m_inner.group_id
            WHERE g_inner.condominio_id = p_condominio_id AND g_inner.slug = v_grupo_slug
        ));
    END LOOP;

    -- F. Adiciona IDs individuais (Garantindo que NULL não invalide a lista)
    IF p_pessoas_ids IS NOT NULL THEN
        final_pessoa_ids := array_cat(final_pessoa_ids, p_pessoas_ids);
    END IF;

    -- --- RETORNO ÚNICO ---
    RETURN QUERY
    WITH unique_ids AS (
        SELECT DISTINCT p_id 
        FROM unnest(final_pessoa_ids) as p_id 
        WHERE p_id IS NOT NULL
    )
    SELECT 
        u.p_id as pessoa_id,
        pes.nome,
        pr.id as user_id,
        COALESCE(pr.email, pes.email) as email,
        COALESCE(cc_inner.valor, pes.telefone) as telefone
    FROM unique_ids u
    JOIN public.pessoas pes ON pes.id = u.p_id
    LEFT JOIN public.profiles pr ON pr.pessoa_id = u.p_id
    LEFT JOIN LATERAL (
        SELECT valor 
        FROM public.canais_contato cc_sub
        WHERE cc_sub.pessoa_id = u.p_id AND cc_sub.tipo = 'WHATSAPP'
        ORDER BY cc_sub.created_at DESC 
        LIMIT 1
    ) cc_inner ON true;
END;
$$;

-- 5.1 View Auxiliar para Filtro de Pessoas no Seletor de Membros
-- Esta view consolida os papéis (morador, funcionário, etc) para facilitar a busca
-- Fornecedores e Prestadores aparecem para todos os condomínios da mesma administradora
CREATE OR REPLACE VIEW public.pessoas_condo_filter_view AS
WITH condo_people AS (
    -- Moradores (Vínculo direto via lote)
    SELECT lp.pessoa_id, lp.condominio_id, lp.eh_morador, false as eh_funcionario, false as eh_prestador, false as eh_fornecedor
    FROM public.lotes_pessoas lp WHERE lp.eh_morador = true
    UNION ALL
    -- Funcionários (Vínculo direto)
    SELECT f.pessoa_id, f.condominio_id, false, true, false, false
    FROM public.funcionarios f WHERE f.ativo = true
    UNION ALL
    -- Perfis Administrativos/Síndicos (Vínculo via profile -> Global da Administradora)
    SELECT pr.pessoa_id, c.id, false, false, false, false
    FROM public.profiles pr
    JOIN public.condominios c ON c.administradora_id = pr.administradora_id
    WHERE pr.pessoa_id IS NOT NULL
    UNION ALL
    -- Fornecedores (Global da Administradora -> Todos os Condomínios)
    SELECT foc.pessoa_id, c.id, false, false, false, true
    FROM public.fornecedores foc
    JOIN public.condominios c ON c.administradora_id = foc.administradora_id
    WHERE foc.ativo = true
    UNION ALL
    -- Prestadores (Global da Administradora -> Todos os Condomínios)
    SELECT pre.pessoa_id, c.id, false, false, true, false
    FROM public.prestadores pre
    JOIN public.condominios c ON c.administradora_id = pre.administradora_id
    WHERE pre.ativo = true
)
SELECT 
    p.id,
    p.nome,
    p.email,
    COALESCE(cc.valor, p.telefone) as telefone,
    p.administradora_id,
    cp.condominio_id,
    bool_or(cp.eh_morador) as eh_morador,
    bool_or(cp.eh_funcionario) as eh_funcionario,
    bool_or(cp.eh_prestador) as eh_prestador,
    bool_or(cp.eh_fornecedor) as eh_fornecedor
FROM public.pessoas p
JOIN condo_people cp ON cp.pessoa_id = p.id
LEFT JOIN LATERAL (
    SELECT valor 
    FROM public.canais_contato 
    WHERE pessoa_id = p.id AND tipo = 'WHATSAPP'
    ORDER BY created_at ASC 
    LIMIT 1
) cc ON true
WHERE p.ativo = true
GROUP BY p.id, p.nome, p.email, p.telefone, p.administradora_id, cp.condominio_id, cc.valor;

-- 5.2 Função de Renderização de Templates
CREATE OR REPLACE FUNCTION public.render_notification_template(
    p_template_id uuid,
    p_vars jsonb
)
RETURNS TABLE (title text, body text) 
LANGUAGE plpgsql
AS $$
DECLARE
    v_title_temp text;
    v_body_temp text;
    v_key text;
    v_val text;
BEGIN
    SELECT title_template, body_template INTO v_title_temp, v_body_temp
    FROM public.notification_templates WHERE id = p_template_id;

    IF v_title_temp IS NULL OR v_body_temp IS NULL THEN
        RETURN QUERY SELECT 'Template não encontrado'::text, 'Corpo não encontrado'::text;
        RETURN;
    END IF;

    FOR v_key, v_val IN SELECT * FROM jsonb_each_text(p_vars) LOOP
        v_title_temp := replace(v_title_temp, '{{' || v_key || '}}', COALESCE(v_val, ''));
        v_body_temp := replace(v_body_temp, '{{' || v_key || '}}', COALESCE(v_val, ''));
    END LOOP;

    RETURN QUERY SELECT v_title_temp, v_body_temp;
END;
$$;

-- 6. Função de Gatilho para Status de Chamados (Integrada)
DROP TRIGGER IF EXISTS trg_chamado_status_notify ON public.chamados;
DROP FUNCTION IF EXISTS public.on_chamado_status_change_notify();
CREATE OR REPLACE FUNCTION public.on_chamado_status_change_notify()
RETURNS TRIGGER AS $$
DECLARE
    v_rule RECORD;
    v_title text;
    v_body text;
    v_vars jsonb;
    v_record RECORD;
    v_channel text;
    v_solicitante_id bigint;
    v_responsavel_id bigint;
    v_condo_sindico_id bigint;
    v_condo_gerente_id bigint;
    v_condo_sub_gerente_id bigint;
    v_condo_construtora_id bigint;
    v_target_groups text[];
    v_target_people_ids bigint[];
    v_administradora_id uuid;
BEGIN
    -- 1. Buscar roles do condomínio
    SELECT 
        sindico_id, gerente_id, sub_gerente_id, construtora_id, administradora_id
    INTO 
        v_condo_sindico_id, v_condo_gerente_id, v_condo_sub_gerente_id, v_condo_construtora_id, v_administradora_id
    FROM public.condominios 
    WHERE id = NEW.condominio_id;

    -- Obter IDs de forma robusta
    v_solicitante_id := NEW.solicitante_id::bigint;
    
    -- Tenta pegar id do responsável
    v_responsavel_id := NEW.responsavel_id::bigint;

    -- Dispara no INSERT ou quando o status muda
    IF (TG_OP = 'INSERT' OR OLD.status IS DISTINCT FROM NEW.status) THEN
        
        -- Busca regras ativas para este evento e status
        FOR v_rule IN 
            SELECT * FROM public.notification_event_rules 
            WHERE event_name = 'chamado.status_change' 
              AND (status_target IS NULL OR status_target = NEW.status)
              AND (administradora_id IS NULL OR administradora_id = NEW.administradora_id)
              AND is_active = true
        LOOP
            -- Prepara variáveis para o template
            v_vars := jsonb_build_object(
                'id', NEW.id,
                'titulo', NEW.titulo,
                'status', NEW.status,
                'prioridade', NEW.prioridade,
                'condominio_id', NEW.condominio_id
            );

            -- Renderiza o Template usando a nova função
            SELECT r.title, r.body INTO v_title, v_body 
            FROM public.render_notification_template(v_rule.template_id, v_vars) r;

            -- Inicializa listas de destino da regra (Garantindo que nunca sejam NULL)
            v_target_groups := COALESCE(v_rule.target_groups, '{}');
            v_target_people_ids := COALESCE(v_rule.target_people_ids::bigint[], '{}');

            -- Adiciona papéis dinâmicos (Autor/Responsável/Gestão)
            IF ('autor' = ANY(v_rule.target_roles)) AND v_solicitante_id IS NOT NULL THEN
                v_target_people_ids := array_append(v_target_people_ids, v_solicitante_id);
            END IF;
            
            IF ('responsavel' = ANY(v_rule.target_roles)) AND v_responsavel_id IS NOT NULL THEN
                v_target_people_ids := array_append(v_target_people_ids, v_responsavel_id);
            END IF;

            IF ('gestao' = ANY(v_rule.target_roles) OR 'gestão' = ANY(v_rule.target_roles)) THEN
                v_target_groups := array_append(v_target_groups, 'gestao');
            END IF;

            IF ('sindico' = ANY(v_rule.target_roles) OR 'sindicos' = ANY(v_rule.target_roles)) THEN
                v_target_groups := array_append(v_target_groups, 'sindicos');
            END IF;

            IF ('gerente' = ANY(v_rule.target_roles) OR 'gerentes' = ANY(v_rule.target_roles)) THEN
                v_target_groups := array_append(v_target_groups, 'gerentes');
            END IF;

            IF ('sub_gerente' = ANY(v_rule.target_roles) OR 'sub_gerentes' = ANY(v_rule.target_roles)) THEN
                v_target_groups := array_append(v_target_groups, 'sub_gerentes');
            END IF;

            IF ('construtora' = ANY(v_rule.target_roles) OR 'construtoras' = ANY(v_rule.target_roles)) THEN
                v_target_groups := array_append(v_target_groups, 'construtoras');
            END IF;

            -- Nota: Papéis dinâmicos específicos (V12) já são resolvidos via resolve_notification_targets 
            -- quando adicionamos 'sindicos', 'gerentes', etc. aos grupos acima.
            -- Não precisamos mais do bloco de "array_append(v_target_people_ids, v_condo_sindico_id)" aqui
            -- pois a função resolve_notification_targets já faz isso se o grupo estiver presente.

            -- Resolve todos os destinatários (Sistêmicos + Manuais + Individuais)
            -- V4: Vamos inserir apenas UMA campanha com todos os grupos e pessoas agregados
            -- O novo gatilho V4 na notification_campaigns cuidará de explodir isso para cada canal
            INSERT INTO public.notification_campaigns (
                condominio_id, 
                administradora_id, 
                title, 
                body, 
                template_id, 
                grupos, 
                pessoas_ids, 
                preferred_channels, 
                status, 
                frequency, 
                scheduled_start, 
                created_by,
                verification_timestamp -- O CUTUCÃO PARA V4
            )
            VALUES (
                NEW.condominio_id, 
                COALESCE(NEW.administradora_id, v_administradora_id), 
                v_title, 
                v_body, 
                v_rule.template_id, 
                v_target_groups, 
                v_target_people_ids::int4[], 
                v_rule.preferred_channels, 
                'sent', 
                'once', 
                now(), 
                auth.uid(),
                now()
            );
            
        END LOOP;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 7. Trigger
CREATE TRIGGER trg_chamado_status_notify
AFTER INSERT OR UPDATE ON public.chamados
FOR EACH ROW EXECUTE FUNCTION public.on_chamado_status_change_notify();

-- 8. Templates Básicos (Todos os Status)
INSERT INTO public.notification_templates (slug, title_template, body_template, description, administradora_id)
VALUES 
('chamado_aberto', 'Chamado Aberto #{{id}}', 'Olá! Seu chamado "{{titulo}}" foi registrado.', 'Status: Aberto', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_em_cotacao', 'Em Cotação: Chamado #{{id}}', 'O chamado "{{titulo}}" entrou em fase de cotação.', 'Status: Em Cotação', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_aguardando_aprovacao', 'Aguardando Aprovação: Chamado #{{id}}', 'A cotação para o chamado "{{titulo}}" está pronta e aguarda sua aprovação.', 'Status: Aguardando Aprovação', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_agendado', 'Agendado: Chamado #{{id}}', 'O serviço para o chamado "{{titulo}}" foi agendado.', 'Status: Agendado', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_em_execucao', 'Em Execução: Chamado #{{id}}', 'A manutenção para o chamado "{{titulo}}" foi iniciada.', 'Status: Em Execução', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_impedimento', 'Atenção: Chamado #{{id}}', 'Detectamos um impedimento no chamado "{{titulo}}". Por favor, verifique.', 'Status: Impedimento', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_concluido', 'Chamado Concluído! #{{id}}', 'Boa notícia! O chamado "{{titulo}}" foi finalizado com sucesso.', 'Status: Concluído', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado_cancelado', 'Chamado Cancelado: #{{id}}', 'O chamado "{{titulo}}" foi cancelado.', 'Status: Cancelado', 'a11c1606-c2cc-44e5-b406-9ab3bf339dba')
ON CONFLICT (slug) DO UPDATE SET 
    title_template = EXCLUDED.title_template,
    body_template = EXCLUDED.body_template,
    administradora_id = EXCLUDED.administradora_id;

-- 9. Regras Automáticas Abrangentes (Autor + Gestão)
DELETE FROM public.notification_event_rules WHERE event_name = 'chamado.status_change';

INSERT INTO public.notification_event_rules (event_name, status_target, template_id, target_roles, preferred_channels, administradora_id)
VALUES
('chamado.status_change', 'ABERTO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_aberto'), ARRAY['autor', 'gestao', 'sindico'], ARRAY['push', 'whatsapp', 'email'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'EM_COTACAO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_em_cotacao'), ARRAY['autor', 'gestao'], ARRAY['push'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'AGUARDANDO_APROVACAO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_aguardando_aprovacao'), ARRAY['autor', 'sindico', 'gestao'], ARRAY['whatsapp', 'push', 'email'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'AGENDADO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_agendado'), ARRAY['autor', 'gestao'], ARRAY['push'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'EM_EXECUCAO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_em_execucao'), ARRAY['autor', 'gestao'], ARRAY['push'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'IMPEDIMENTO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_impedimento'), ARRAY['autor', 'responsavel', 'gestao'], ARRAY['whatsapp', 'push', 'email'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'CONCLUIDO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_concluido'), ARRAY['autor', 'sindico', 'gestao'], ARRAY['whatsapp', 'push', 'email'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba'),
('chamado.status_change', 'CANCELADO', (SELECT id FROM public.notification_templates WHERE slug = 'chamado_cancelado'), ARRAY['autor', 'gestao'], ARRAY['push', 'email'], 'a11c1606-c2cc-44e5-b406-9ab3bf339dba');

-- 10. Segurança (RLS)
ALTER TABLE public.notification_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_groups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_group_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_event_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Políticas de Acesso Baseadas em Administradora
DO $$ 
BEGIN
    -- Template Policies
    DROP POLICY IF EXISTS "Enable all for same administradora" ON public.notification_templates;
    CREATE POLICY "Enable all for same administradora" ON public.notification_templates FOR ALL 
    USING (administradora_id = (SELECT administradora_id FROM public.profiles WHERE id = auth.uid()));

    -- Group Policies
    DROP POLICY IF EXISTS "Enable all for same administradora" ON public.notification_groups;
    CREATE POLICY "Enable all for same administradora" ON public.notification_groups FOR ALL 
    USING (administradora_id = (SELECT administradora_id FROM public.profiles WHERE id = auth.uid()));

    -- Member Policies
    DROP POLICY IF EXISTS "Enable all for same administradora" ON public.notification_group_members;
    CREATE POLICY "Enable all for same administradora" ON public.notification_group_members FOR ALL 
    USING (administradora_id = (SELECT administradora_id FROM public.profiles WHERE id = auth.uid()));

    -- Event Rule Policies
    DROP POLICY IF EXISTS "Enable all for same administradora" ON public.notification_event_rules;
    CREATE POLICY "Enable all for same administradora" ON public.notification_event_rules FOR ALL 
    USING (administradora_id = (SELECT administradora_id FROM public.profiles WHERE id = auth.uid()));

    -- Personal Notifications (User can read and delete their own)
    DROP POLICY IF EXISTS "Users can view their own notifications" ON public.notifications;
    CREATE POLICY "Users can view their own notifications" ON public.notifications FOR SELECT 
    USING (auth.uid() = user_id);

    DROP POLICY IF EXISTS "Users can delete their own notifications" ON public.notifications;
    CREATE POLICY "Users can delete their own notifications" ON public.notifications FOR DELETE 
    USING (auth.uid() = user_id);

    -- Allow system to insert notifications
    DROP POLICY IF EXISTS "Allow authenticated inserts" ON public.notifications;
    CREATE POLICY "Allow authenticated inserts" ON public.notifications FOR INSERT 
    WITH CHECK (auth.uid() IS NOT NULL);

    -- Campaign Policies
    DROP POLICY IF EXISTS "Enable all for same administradora" ON public.notification_campaigns;
    CREATE POLICY "Enable all for same administradora" ON public.notification_campaigns FOR ALL 
    USING (administradora_id = (SELECT administradora_id FROM public.profiles WHERE id = auth.uid()));
END $$;

-- 11. Helper de Depuração para Regras
CREATE OR REPLACE FUNCTION public.debug_notification_rule(
    p_rule_id uuid,
    p_chamado_id bigint
)
RETURNS TABLE (
    destinatario_email text,
    destinatario_user_id uuid,
    titulo_renderizado text,
    corpo_renderizado text,
    canais text[]
) 
LANGUAGE plpgsql
AS $$
DECLARE
    v_rule RECORD;
    v_chamado RECORD;
    v_vars jsonb;
    v_solicitante_id bigint;
    v_responsavel_id bigint;
    v_condo_sindico_id bigint;
    v_condo_gerente_id bigint;
    v_condo_sub_gerente_id bigint;
    v_condo_construtora_id bigint;
    v_target_people_ids bigint[];
BEGIN
    SELECT * INTO v_rule FROM public.notification_event_rules WHERE id = p_rule_id;
    SELECT * INTO v_chamado FROM public.chamados WHERE id = p_chamado_id;

    IF v_rule.id IS NULL OR v_chamado.id IS NULL THEN
        RETURN;
    END IF;

    v_solicitante_id := COALESCE(v_chamado.solicitante_id, v_chamado.solicitante)::bigint;
    BEGIN
        v_responsavel_id := v_chamado.responsavel_id::bigint;
    EXCEPTION WHEN OTHERS THEN
        v_responsavel_id := NULL;
    END;

    -- Buscar roles do condomínio
    SELECT 
        sindico_id, gerente_id, sub_gerente_id, construtora_id 
    INTO 
        v_condo_sindico_id, v_condo_gerente_id, v_condo_sub_gerente_id, v_condo_construtora_id
    FROM public.condominios 
    WHERE id = v_chamado.condominio_id;

    v_vars := jsonb_build_object(
        'id', v_chamado.id,
        'titulo', v_chamado.titulo,
        'status', v_chamado.status,
        'prioridade', v_chamado.prioridade,
        'condominio_id', v_chamado.condominio_id
    );

    v_target_people_ids := v_rule.target_people_ids::bigint[];
    IF 'autor' = ANY(v_rule.target_roles) AND v_solicitante_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_solicitante_id);
    END IF;
    IF 'responsavel' = ANY(v_rule.target_roles) AND v_responsavel_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_responsavel_id);
    END IF;

    -- Injetar papéis do condomínio se solicitados em target_roles (V12)
    IF 'sindico' = ANY(v_rule.target_roles) AND v_condo_sindico_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_condo_sindico_id);
    END IF;
    IF 'gerente' = ANY(v_rule.target_roles) AND v_condo_gerente_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_condo_gerente_id);
    END IF;
    IF 'sub_gerente' = ANY(v_rule.target_roles) AND v_condo_sub_gerente_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_condo_sub_gerente_id);
    END IF;
    IF 'construtora' = ANY(v_rule.target_roles) AND v_condo_construtora_id IS NOT NULL THEN
        v_target_people_ids := array_append(v_target_people_ids, v_condo_construtora_id);
    END IF;

    RETURN QUERY
    SELECT 
        res.email,
        res.user_id,
        rend.title,
        rend.body,
        v_rule.preferred_channels
    FROM public.resolve_notification_targets(v_chamado.condominio_id::bigint, v_rule.target_groups, v_target_people_ids) res,
         LATERAL public.render_notification_template(v_rule.template_id, v_vars) rend;
END;
$$;

-- 6. Expansão de Papéis do Condomínio
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS sindico_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS gerente_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS sub_gerente_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS construtora_id bigint REFERENCES public.pessoas(id);
ALTER TABLE public.condominios ADD COLUMN IF NOT EXISTS whatsapp_group_id text;

-- 12. Motor Híbrido Multicanal (V6 - Anti-Spam Fail-Safe)
-- Suporta disparos instantâneos (passando p_campaign_id) 
-- ou agendados (p_campaign_id = null).
CREATE OR REPLACE FUNCTION public.get_due_campaigns(p_campaign_id uuid default null)
RETURNS SETOF public.notification_campaigns
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    WITH targets AS (
        SELECT id 
        FROM public.notification_campaigns
        WHERE 
            -- Caso 1: Disparo forçado por ID (Webhook)
            (p_campaign_id IS NOT NULL AND id = p_campaign_id)
            OR
            -- Caso 2: Varredura Geral de Agendados (Cron)
            (
                p_campaign_id IS NULL 
                AND (status IN ('scheduled', 'sent') OR (status = 'processing' AND last_sent_at < NOW() - INTERVAL '1 hour'))
                AND (status != 'sent' OR frequency != 'once')
                AND (scheduled_end IS NULL OR NOW() <= scheduled_end)
                AND NOW() >= scheduled_start
                AND (
                    last_sent_at IS NULL
                    OR 
                    CASE 
                        WHEN frequency = 'daily' THEN last_sent_at <= NOW() - INTERVAL '23 hours'
                        WHEN frequency = 'weekly' THEN last_sent_at <= NOW() - INTERVAL '6 days'
                        WHEN frequency = 'monthly' THEN last_sent_at <= NOW() - INTERVAL '27 days'
                        ELSE false
                    END
                    OR
                    (status = 'processing' AND last_sent_at < NOW() - INTERVAL '1 hour')
                )
            )
        ORDER BY scheduled_start ASC
        FOR UPDATE SKIP LOCKED
    )
    UPDATE public.notification_campaigns
    SET last_sent_at = NOW(),
        status = 'processing'
    WHERE id IN (SELECT id FROM targets)
    RETURNING *;
END;
$$;

-- 10. Limpeza de funções obsoletas (V12)
DROP FUNCTION IF EXISTS public.get_pending_notifications(text);
