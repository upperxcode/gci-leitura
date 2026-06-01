-- Roteiro de Teste para Resolução de Destinatários
-- Verifique se a sua campanha ID 'SUA-CAMPANHA-ID' retorna pessoas

-- 1. Teste a função de resolução direto para ver se ela acha alguém
SELECT * FROM public.resolve_notification_targets(
    (SELECT condominio_id FROM notification_campaigns LIMIT 1), -- Pega o condominio da primeira campanha
    (SELECT grupos FROM notification_campaigns LIMIT 1), -- Pega os grupos da primeira campanha
    (SELECT pessoas_ids FROM notification_campaigns LIMIT 1) -- Pega os IDs da primeira campanha
);

-- 2. Se o resultado acima for vazio, verifique se existem pessoas vinculadas aos grupos da campanha
-- Ex: Se a campanha for para o grupo 'moradores'
SELECT lp.pessoa_id 
FROM public.lotes_pessoas lp 
WHERE lp.condominio_id = (SELECT condominio_id FROM notification_campaigns LIMIT 1) 
  AND lp.eh_morador = true;

-- 3. Verifique se as pessoas encontradas têm telefone ou email cadastrado
SELECT nome, email, telefone 
FROM public.pessoas 
WHERE id IN (
    SELECT lp.pessoa_id FROM public.lotes_pessoas lp WHERE lp.eh_morador = true
);
