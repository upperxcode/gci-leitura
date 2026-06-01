-- ==========================================
-- SISTEMA DE NOTIFICAÇÕES V4: FILA DE MENSAGENS (OUTBOX QUEUE)
-- ==========================================

-- 1. Tabela de Saída (outbox_queue)
-- Otimizada para o n8n ou outros agentes externos.
CREATE TABLE IF NOT EXISTS public.outbox_queue (
    id uuid NOT NULL DEFAULT gen_random_uuid(),
    campaign_id uuid REFERENCES public.notification_campaigns(id),
    condominio_id int4,
    pessoa_id bigint, -- Adicionado para tracking e anti-duplicação
    title text,
    body text,
    channel text, -- 'whatsapp', 'email', 'push'
    recipient_data jsonb, -- { "nome": "...", "phone": "...", "email": "..." }
    status text DEFAULT 'pending', -- 'pending', 'sent', 'error'
    error_message text, 
    is_active boolean DEFAULT true, -- Controle de atividade para sanitização
    processed_at timestamptz,
    created_at timestamptz DEFAULT now(),
    CONSTRAINT outbox_queue_pkey PRIMARY KEY (id)
);

ALTER TABLE public.outbox_queue ADD COLUMN IF NOT EXISTS pessoa_id bigint;
ALTER TABLE public.outbox_queue ADD COLUMN IF NOT EXISTS status text DEFAULT 'pending';
ALTER TABLE public.outbox_queue ADD COLUMN IF NOT EXISTS error_message text;
ALTER TABLE public.outbox_queue ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true;
ALTER TABLE public.outbox_queue ADD COLUMN IF NOT EXISTS processed_at timestamptz;

-- RLS para outbox_queue
ALTER TABLE public.outbox_queue ENABLE ROW LEVEL SECURITY;

DO $$ 
BEGIN
    DROP POLICY IF EXISTS "Enable all for system/admin" ON public.outbox_queue;
    CREATE POLICY "Enable all for system/admin" ON public.outbox_queue FOR ALL 
    USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role @> '{admin}'::text[]));
END $$;

-- 2. Adicionar campo de "cutucão" na tabela principal
ALTER TABLE public.notification_campaigns 
ADD COLUMN IF NOT EXISTS verification_timestamp timestamptz;

-- 3. Função de Processamento (fn_processar_caixa_postal)
-- Esta função é o core da eleição de quem deve ser enviado.
CREATE OR REPLACE FUNCTION public.fn_processar_caixa_postal()
RETURNS TRIGGER AS $$
DECLARE
    deve_enviar BOOLEAN;
    v_channel text;
    v_target RECORD;
    v_count int;
BEGIN
    -- DEBUG: Informa que a trigger disparou
    RAISE NOTICE 'Trigger disparada para campanha % (Status: %, Channels: %, Op: %)', NEW.id, NEW.status, NEW.preferred_channels, TG_OP;

    -- Só processa se o verification_timestamp mudou OU se é um INSERT com timestamp inicial
    IF (TG_OP = 'INSERT' AND NEW.verification_timestamp IS NOT NULL) OR 
       (TG_OP = 'UPDATE' AND OLD.verification_timestamp IS DISTINCT FROM NEW.verification_timestamp) THEN
        
        RAISE NOTICE 'Evento de processamento detectado. Iniciando eleição...';
        
        deve_enviar := FALSE;

        -- CASO 1: Envio Único imediato
        IF NEW.scheduled_start IS NULL AND NEW.status = 'sent' AND NEW.last_sent_at IS NULL THEN
            deve_enviar := TRUE;
            NEW.status := 'sent_final'; 
            RAISE NOTICE 'Eleito: Caso 1 (Imediato)';
        
        -- CASO 2: Agendado ou Recorrente
        ELSIF (NEW.scheduled_start IS NULL OR NEW.scheduled_start <= NOW()) 
              AND (NEW.scheduled_end IS NULL OR NEW.scheduled_end >= NOW()) THEN
            
            IF NEW.last_sent_at IS NULL THEN
                deve_enviar := TRUE;
                IF NEW.frequency = 'once' THEN 
                    NEW.status := 'sent_final'; 
                END IF;
                RAISE NOTICE 'Eleito: Caso 2 (Primeiro envio)';
            ELSIF NEW.frequency <> 'once' AND NEW.status <> 'sent_final' THEN
                IF (
                    (NEW.frequency = 'daily' AND NEW.last_sent_at <= NOW() - INTERVAL '23 hours') OR
                    (NEW.frequency = 'weekly' AND NEW.last_sent_at <= NOW() - INTERVAL '6 days') OR
                    (NEW.frequency = 'monthly' AND NEW.last_sent_at <= NOW() - INTERVAL '27 days')
                ) THEN
                    deve_enviar := TRUE;
                    RAISE NOTICE 'Eleito: Caso 2 (Recorrente)';
                END IF;
            END IF;
        END IF;

        -- SE FOI ELEITO: Inserir na fila
        IF deve_enviar THEN
            IF NEW.preferred_channels IS NOT NULL AND array_length(NEW.preferred_channels, 1) > 0 THEN
                FOREACH v_channel IN ARRAY NEW.preferred_channels LOOP
                    
                    RAISE NOTICE 'Processando canal: %', v_channel;

                    IF v_channel = 'push' THEN
                        FOR v_target IN 
                            SELECT DISTINCT res_push.pessoa_id, res_push.user_id 
                            FROM public.resolve_notification_targets(NEW.condominio_id, NEW.grupos, NEW.pessoas_ids) res_push
                        LOOP
                            IF v_target.user_id IS NOT NULL THEN
                                INSERT INTO public.notifications (user_id, pessoa_id, title, body, type, channel, administradora_id)
                                VALUES (v_target.user_id, v_target.pessoa_id, NEW.title, NEW.body, 'broadcast', 'push', NEW.administradora_id);
                            END IF;
                        END LOOP;
                    ELSE
                        -- Inserção na outbox_queue com logs
                        INSERT INTO public.outbox_queue (campaign_id, condominio_id, pessoa_id, title, body, channel, recipient_data)
                        SELECT DISTINCT 
                            NEW.id, 
                            NEW.condominio_id, 
                            res.pessoa_id,
                            NEW.title, 
                            replace(NEW.body, '{{nome}}', COALESCE(res.nome, '')), 
                            v_channel, 
                            jsonb_build_object(
                                'nome', res.nome,
                                'email', res.email,
                                'telefone', res.telefone
                            )
                        FROM public.resolve_notification_targets(NEW.condominio_id, NEW.grupos, NEW.pessoas_ids) res
                        WHERE NOT EXISTS (
                            SELECT 1 FROM public.outbox_queue o 
                            WHERE o.campaign_id = NEW.id 
                              AND o.pessoa_id = res.pessoa_id 
                              AND o.channel = v_channel 
                              AND o.status = 'pending'
                              AND o.is_active = true
                        );
                        
                        GET DIAGNOSTICS v_count = ROW_COUNT;
                        RAISE NOTICE 'Inseridos % registros na outbox_queue para o canal %', v_count, v_channel;
                    END IF;
                END LOOP;
            ELSE
                RAISE NOTICE 'Aviso: Campaign % não tem canais preferenciais (preferred_channels)', NEW.id;
            END IF;
            NEW.last_sent_at := NOW();
        ELSE
            RAISE NOTICE 'Aviso: Campaign % não foi eleita para envio (condição de tempo ou status).', NEW.id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 4. O Gatilho (Trigger)
DROP TRIGGER IF EXISTS trg_check_caixa_postal ON public.notification_campaigns;
CREATE TRIGGER trg_check_caixa_postal
BEFORE INSERT OR UPDATE ON public.notification_campaigns
FOR EACH ROW
EXECUTE FUNCTION public.fn_processar_caixa_postal();

-- 5. RPC Poke: A única coisa que o n8n precisa chamar no início
-- Ele aciona o banco para 'pensar' e preencher a outbox_queue
CREATE OR REPLACE FUNCTION public.poke_notifications(p_campaign_id uuid DEFAULT NULL)
RETURNS void AS $$
BEGIN
    -- 1. Sanitização Automática: Limpa o que está inativo há mais de 3 dias
    PERFORM public.fn_cleanup_outbox_queue();

    -- 2. "Cutucão": Dispara o processamento das campanhas
    UPDATE public.notification_campaigns 
    SET verification_timestamp = NOW() 
    WHERE 
        (p_campaign_id IS NULL AND status NOT IN ('sent_final', 'canceled')) -- Varredura Cron
        OR 
        (p_campaign_id IS NOT NULL AND id = p_campaign_id); -- Disparo Webhook
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 6. Sanitização Automática (Limpeza de registros inativos)
-- Pode ser chamada pelo n8n a cada 3 dias ou via pg_cron
CREATE OR REPLACE FUNCTION public.fn_cleanup_outbox_queue()
RETURNS void AS $$
BEGIN
    DELETE FROM public.outbox_queue 
    WHERE is_active = false 
      AND processed_at < (NOW() - INTERVAL '3 days');
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 7. View de Consumo Otimizada
-- O n8n deve SEMPRE ler desta view para evitar auto-looping
CREATE OR REPLACE VIEW public.vw_outbox_pending AS 
SELECT * FROM public.outbox_queue 
WHERE status = 'pending' AND is_active = true;
