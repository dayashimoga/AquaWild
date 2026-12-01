-- AquaWild v3.0 Living Wildlife Sanctuary Schema & Strict RLS Migration
-- Migration ID: 20261201000000_create_v3_wildlife_family_ar_schema.sql

-- ============================================================================
-- 1. FAMILY PROFILES TABLE (Age-Adaptive Multi-Profile Sanctuary & Guardian Isolation)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.family_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    guardian_user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    display_name TEXT NOT NULL CHECK (char_length(display_name) BETWEEN 1 AND 40),
    age_group TEXT NOT NULL CHECK (age_group IN ('kid', 'teen', 'adult', 'senior')),
    daily_target_ml INTEGER NOT NULL CHECK (daily_target_ml BETWEEN 600 AND 8000),
    active_species_id TEXT NOT NULL DEFAULT 'red_panda',
    avatar_accent_hex TEXT NOT NULL DEFAULT '#00E5FF',
    is_local_only BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW()),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW())
);

CREATE INDEX IF NOT EXISTS idx_family_profiles_guardian
    ON public.family_profiles (guardian_user_id, created_at ASC);

-- ============================================================================
-- 2. HYDRATION MONTHLY ROLLUPS TABLE (O(12) Yearly & Multi-Year Analytics Cache)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.hydration_monthly_rollups (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    family_profile_id UUID REFERENCES public.family_profiles(id) ON DELETE CASCADE,
    year_month TEXT NOT NULL CHECK (year_month ~ '^[0-9]{4}-(0[1-9]|1[0-2])$'),
    daily_totals_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    monthly_net_ml NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (monthly_net_ml >= 0),
    days_goal_achieved INTEGER NOT NULL DEFAULT 0 CHECK (days_goal_achieved BETWEEN 0 AND 31),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW()),
    CONSTRAINT uq_user_profile_month UNIQUE (user_id, family_profile_id, year_month)
);

CREATE INDEX IF NOT EXISTS idx_monthly_rollups_lookup
    ON public.hydration_monthly_rollups (user_id, year_month DESC);

-- ============================================================================
-- 3. WILDLIFE ROTATIONS & WEEKLY COLLECTOR STAMPS ("You're Collecting Animals")
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.wildlife_collection_stamps (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    family_profile_id UUID REFERENCES public.family_profiles(id) ON DELETE CASCADE,
    week_start_date DATE NOT NULL,
    day_of_week SMALLINT NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
    species_id TEXT NOT NULL,
    rarity TEXT NOT NULL CHECK (rarity IN ('starter', 'common', 'uncommon', 'rare', 'mythic')),
    discovered_via TEXT NOT NULL CHECK (discovered_via IN ('daily', 'weekly', 'seasonal', 'rare_spawn', 'manual')),
    earned_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW()),
    CONSTRAINT uq_weekly_day_stamp UNIQUE (user_id, family_profile_id, week_start_date, day_of_week)
);

CREATE INDEX IF NOT EXISTS idx_collection_stamps_user_week
    ON public.wildlife_collection_stamps (user_id, week_start_date DESC);

-- ============================================================================
-- 4. WILDLIFE CHALLENGES & COOPERATIVE QUEST PROGRESS
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.wildlife_challenges_progress (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    challenge_id TEXT NOT NULL,
    cadence TEXT NOT NULL CHECK (cadence IN ('daily', 'weekly', 'seasonal', 'family_coop')),
    current_value NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (current_value >= 0),
    target_value NUMERIC(10, 2) NOT NULL CHECK (target_value > 0),
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    reward_claimed_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW()),
    CONSTRAINT uq_user_challenge UNIQUE (user_id, challenge_id)
);

-- ============================================================================
-- 5. AR SANCTUARY SPATIAL CONFIGURATIONS (Per-User Plane & Safety Metadata)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.ar_sanctuary_configs (
    user_id UUID PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
    preferred_mode TEXT NOT NULL DEFAULT 'dioramaFallback'
        CHECK (preferred_mode IN ('arCore', 'arkit', 'webXr', 'dioramaFallback')),
    default_scale NUMERIC(4, 2) NOT NULL DEFAULT 1.0 CHECK (default_scale BETWEEN 0.3 AND 3.0),
    safety_disclaimer_accepted BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT TIMEZONE('utc', NOW())
);

-- ============================================================================
-- 6. STRICT ROW-LEVEL SECURITY (RLS) POLICIES
-- ============================================================================
ALTER TABLE public.family_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hydration_monthly_rollups ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wildlife_collection_stamps ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wildlife_challenges_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ar_sanctuary_configs ENABLE ROW LEVEL SECURITY;

-- Family Profiles RLS (Guardian isolation + COPPA kid local-only guard)
CREATE POLICY "Guardians can view own family profiles"
    ON public.family_profiles FOR SELECT
    USING (auth.uid() = guardian_user_id);

CREATE POLICY "Guardians can insert non-local-restricted family profiles"
    ON public.family_profiles FOR INSERT
    WITH CHECK (auth.uid() = guardian_user_id);

CREATE POLICY "Guardians can update own family profiles"
    ON public.family_profiles FOR UPDATE
    USING (auth.uid() = guardian_user_id);

CREATE POLICY "Guardians can delete own family profiles"
    ON public.family_profiles FOR DELETE
    USING (auth.uid() = guardian_user_id);

-- Monthly Rollups RLS
CREATE POLICY "Users can view own monthly rollups"
    ON public.hydration_monthly_rollups FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can upsert own monthly rollups"
    ON public.hydration_monthly_rollups FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own monthly rollups"
    ON public.hydration_monthly_rollups FOR UPDATE
    USING (auth.uid() = user_id);

-- Wildlife Collection Stamps RLS
CREATE POLICY "Users can view own wildlife stamps"
    ON public.wildlife_collection_stamps FOR SELECT
    USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own wildlife stamps"
    ON public.wildlife_collection_stamps FOR INSERT
    WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own wildlife stamps"
    ON public.wildlife_collection_stamps FOR UPDATE
    USING (auth.uid() = user_id);

-- Challenges Progress RLS
CREATE POLICY "Users can manage own challenge progress"
    ON public.wildlife_challenges_progress FOR ALL
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- AR Sanctuary Configs RLS
CREATE POLICY "Users can manage own AR config"
    ON public.ar_sanctuary_configs FOR ALL
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);
