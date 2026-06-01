-- SCRIPT DE TESTE: VERIFICAÇÃO DA FILA DE MENSAGENS (V4)

-- 1. Inserir uma campanha de teste (Envio Único Imediato)
INSERT INTO public.notification_campaigns (condominio_id, title, body, status, preferred_channels)
VALUES (1, 'Teste Imediato', 'Corpo do teste imediato', 'sent', '{whatsapp}')
RETURNING id;

-- 2. Simular o "cutucão" do n8n (Update no verification_timestamp)
-- Substitua 'ID_DA_CAMPANHA' pelo ID retornado acima se estiver rodando manualmente
UPDATE public.notification_campaigns 
SET verification_timestamp = NOW() 
WHERE title = 'Teste Imediato';

-- 3. Verificar se caiu na outbox_queue
SELECT * FROM public.outbox_queue WHERE title = 'Teste Imediato';

-- 4. Verificar se o status da campanha mudou para 'sent_final'
SELECT status, last_sent_at FROM public.notification_campaigns WHERE title = 'Teste Imediato';

-- 5. Teste de Campanha Agendada (Simulação de tempo)
INSERT INTO public.notification_campaigns (condominio_id, title, body, status, scheduled_start, frequency)
VALUES (1, 'Teste Agendado', 'Corpo do teste agendado', 'scheduled', NOW() - INTERVAL '1 minute', 'once')
RETURNING id;

-- Cutucão
UPDATE public.notification_campaigns 
SET verification_timestamp = NOW() 
WHERE title = 'Teste Agendado';

-- 6. Teste de Anti-Duplicação (O CORAÇÃO DO FIX)
-- Se dermos outro cutucão, NÃO deve inserir novos registros se já houver pendentes
UPDATE public.notification_campaigns 
SET verification_timestamp = NOW() + INTERVAL '1 second'
WHERE title = 'Teste Imediato';

-- Verificar contagem: DEVE ser a mesma de antes, sem duplicatas
SELECT count(*) as total_pendentes_apos_repoke FROM public.outbox_queue WHERE title = 'Teste Imediato' AND status = 'pending';

-- 7. Verificar a View
SELECT * FROM public.vw_outbox_pending WHERE title = 'Teste Imediato';
