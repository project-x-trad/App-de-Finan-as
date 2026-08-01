-- Migration: adicionar coluna is_projected na tabela transactions
-- Execute no SQL Editor do Supabase

ALTER TABLE transactions
  ADD COLUMN IF NOT EXISTS is_projected boolean NOT NULL DEFAULT false;

-- Índice para queries de projetadas por usuário
CREATE INDEX IF NOT EXISTS transactions_is_projected_idx
  ON transactions (user_id, is_projected);
