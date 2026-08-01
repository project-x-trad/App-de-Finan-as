-- ============================================================
-- FORECAST APP — SCHEMA BASE
-- Execute PRIMEIRO, antes de todos os outros scripts
-- ============================================================

-- ── 1. TABELA: profiles ──────────────────────────────────────
CREATE TABLE IF NOT EXISTS profiles (
  id              uuid REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  email           text,
  display_name    text,
  partner_code    text UNIQUE,
  family_id       text,
  is_premium      boolean NOT NULL DEFAULT false,
  is_admin        boolean NOT NULL DEFAULT false,
  is_banned       boolean NOT NULL DEFAULT false,
  premium_expiry  timestamptz,
  created_at      timestamptz DEFAULT now(),
  updated_at      timestamptz DEFAULT now()
);

-- ── 2. TABELA: transactions ──────────────────────────────────
CREATE TABLE IF NOT EXISTS transactions (
  id          uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id     uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  title       text NOT NULL,
  amount      numeric(12, 2) NOT NULL DEFAULT 0,
  date        date NOT NULL DEFAULT CURRENT_DATE,
  is_income   boolean NOT NULL DEFAULT false,
  family_id   text,
  is_private  boolean NOT NULL DEFAULT false,
  author_name text DEFAULT 'U',
  created_at  timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS transactions_user_id_idx  ON transactions (user_id);
CREATE INDEX IF NOT EXISTS transactions_date_idx     ON transactions (date DESC);
CREATE INDEX IF NOT EXISTS transactions_family_id_idx ON transactions (family_id)
  WHERE family_id IS NOT NULL;

-- ── 3. TABELA: suggestions (Comunidade) ──────────────────────
CREATE TABLE IF NOT EXISTS suggestions (
  id          uuid DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id     uuid REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  title       text NOT NULL,
  description text,
  votes       int NOT NULL DEFAULT 0,
  voted_by    uuid[] NOT NULL DEFAULT '{}',
  status      text NOT NULL DEFAULT 'open'
                CHECK (status IN ('open', 'planned', 'done', 'rejected')),
  created_at  timestamptz DEFAULT now()
);

ALTER TABLE suggestions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read suggestions"
  ON suggestions FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert suggestions"
  ON suggestions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Owner can update own suggestion"
  ON suggestions FOR UPDATE
  USING (auth.uid() = user_id);

-- ── 4. TABELA: app_config (Remote Config) ────────────────────
CREATE TABLE IF NOT EXISTS app_config (
  id            text PRIMARY KEY DEFAULT 'main',
  solo_price    numeric(8, 2) DEFAULT 19.90,
  duo_price     numeric(8, 2) DEFAULT 29.90,
  promo_text    text DEFAULT '',
  global_alert  text DEFAULT '',
  enable_ai     boolean DEFAULT true,
  enable_scanner boolean DEFAULT true,
  enable_community boolean DEFAULT true,
  updated_at    timestamptz DEFAULT now()
);

-- Inserir configuração inicial (se não existir)
INSERT INTO app_config (id)
VALUES ('main')
ON CONFLICT (id) DO NOTHING;

-- Apenas admins (service_role) podem alterar app_config
ALTER TABLE app_config ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can read app_config"
  ON app_config FOR SELECT USING (true);

-- ── 5. RLS em profiles e transactions ─────────────────────────
ALTER TABLE profiles     ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;

-- profiles: leitura pública (necessário para social/leaderboard)
CREATE POLICY "Profiles are publicly readable"
  ON profiles FOR SELECT USING (true);

-- profiles: usuário só insere o próprio perfil
CREATE POLICY "Users can insert own profile"
  ON profiles FOR INSERT
  WITH CHECK (auth.uid() = id);

-- transactions: usuário vê as próprias + do casal (quando joint view)
CREATE POLICY "Users can view own transactions"
  ON transactions FOR SELECT
  USING (
    auth.uid() = user_id
    OR (
      family_id IS NOT NULL
      AND family_id = (
        SELECT family_id FROM profiles WHERE id = auth.uid()
      )
      AND is_private = false
    )
  );

CREATE POLICY "Users can insert own transactions"
  ON transactions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own transactions"
  ON transactions FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own transactions"
  ON transactions FOR DELETE
  USING (auth.uid() = user_id);

-- ── 6. AUTO-CRIAR PROFILE AO CADASTRAR ───────────────────────
-- Trigger que cria automaticamente um perfil quando um usuário
-- se registra via Supabase Auth
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  random_code text;
BEGIN
  -- Gera um código de parceiro único (ex: ABCD-123)
  random_code := upper(substring(md5(random()::text), 1, 4))
                 || '-'
                 || (floor(random() * 900) + 100)::text;

  INSERT INTO public.profiles (id, email, partner_code)
  VALUES (
    NEW.id,
    NEW.email,
    random_code
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Remove trigger anterior se existir (para re-execução segura)
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION handle_new_user();
