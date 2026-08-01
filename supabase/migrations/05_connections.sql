-- ============================================================
-- SISTEMA DE CONEXÕES ENTRE USUÁRIOS
-- Execute no SQL Editor do Supabase
-- ============================================================

-- 1. Tabela de conexões
CREATE TABLE IF NOT EXISTS user_connections (
  id              uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id         uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  connected_user_id uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  connection_type text NOT NULL DEFAULT 'outros'
                  CHECK (connection_type IN ('casal', 'amigo', 'outros')),
  -- Controle de visibilidade: o dono decide se vê os gastos do connected em conjunto
  show_combined   boolean NOT NULL DEFAULT false,
  created_at      timestamptz DEFAULT now(),
  UNIQUE(user_id, connected_user_id)
);

-- Índices
CREATE INDEX IF NOT EXISTS conn_user_id_idx ON user_connections (user_id);
CREATE INDEX IF NOT EXISTS conn_connected_idx ON user_connections (connected_user_id);

-- RLS
ALTER TABLE user_connections ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own connections"
  ON user_connections FOR SELECT
  USING (auth.uid() = user_id OR auth.uid() = connected_user_id);

CREATE POLICY "Users can insert own connections"
  ON user_connections FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own connections"
  ON user_connections FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own connections"
  ON user_connections FOR DELETE
  USING (auth.uid() = user_id);

-- 2. Campo para transações compartilhadas
ALTER TABLE transactions
  ADD COLUMN IF NOT EXISTS shared_with_user_id uuid REFERENCES auth.users(id);

-- Índice para buscar transações recebidas
CREATE INDEX IF NOT EXISTS transactions_shared_idx
  ON transactions (shared_with_user_id)
  WHERE shared_with_user_id IS NOT NULL;

-- 3. Atualiza RLS de transactions para incluir recebidas
DROP POLICY IF EXISTS "transactions_select" ON transactions;

CREATE POLICY "transactions_select"
  ON transactions FOR SELECT
  USING (
    auth.uid() = user_id
    OR auth.uid() = shared_with_user_id
  );

-- 4. RPC: criar conexão bilateral
-- Quando A conecta B, cria registro de A→B E B→A
CREATE OR REPLACE FUNCTION connect_user_by_code(
  code_input text,
  conn_type text DEFAULT 'outros'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  target_user_id uuid;
  target_email   text;
  my_id          uuid := auth.uid();
BEGIN
  -- Encontra o usuário pelo partner_code
  SELECT id, email INTO target_user_id, target_email
  FROM profiles
  WHERE partner_code = code_input
  LIMIT 1;

  IF target_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Código inválido');
  END IF;

  IF target_user_id = my_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Você não pode se conectar a si mesmo');
  END IF;

  -- Cria conexão A → B (ou atualiza tipo se já existe)
  INSERT INTO user_connections (user_id, connected_user_id, connection_type)
  VALUES (my_id, target_user_id, conn_type)
  ON CONFLICT (user_id, connected_user_id)
  DO UPDATE SET connection_type = EXCLUDED.connection_type;

  -- Cria conexão B → A (recíproca)
  INSERT INTO user_connections (user_id, connected_user_id, connection_type)
  VALUES (target_user_id, my_id, conn_type)
  ON CONFLICT (user_id, connected_user_id)
  DO UPDATE SET connection_type = EXCLUDED.connection_type;

  -- Se tipo for casal, atualiza também o family_id (compatibilidade com sistema atual)
  IF conn_type = 'casal' THEN
    PERFORM connect_partner_by_code(code_input);
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'connected_user_id', target_user_id,
    'email', target_email
  );
END;
$$;

-- 5. RPC: atualizar visibilidade conjunta
CREATE OR REPLACE FUNCTION toggle_combined_view(
  target_user_id uuid,
  show_combined boolean
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  UPDATE user_connections
  SET show_combined = toggle_combined_view.show_combined
  WHERE user_id = auth.uid()
    AND connected_user_id = target_user_id;
END;
$$;

-- 6. RPC: remover conexão
CREATE OR REPLACE FUNCTION remove_connection(target_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  DELETE FROM user_connections
  WHERE user_id = auth.uid()
    AND connected_user_id = target_user_id;

  -- Remove também a recíproca
  DELETE FROM user_connections
  WHERE user_id = target_user_id
    AND connected_user_id = auth.uid();
END;
$$;
