-- Add user profiles table for onboarding status and user preferences
CREATE TABLE IF NOT EXISTS user_profiles (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  onboarding_completed BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index for better performance (drop if exists first to avoid errors)
DROP INDEX IF EXISTS idx_user_profiles_onboarding;
CREATE INDEX idx_user_profiles_onboarding ON user_profiles(onboarding_completed);

-- Row Level Security (RLS) policy
ALTER TABLE user_profiles ENABLE ROW LEVEL SECURITY;

-- Drop policy if exists, then create (to allow re-running)
DROP POLICY IF EXISTS "Users can manage their own profile" ON user_profiles;
CREATE POLICY "Users can manage their own profile" ON user_profiles
  FOR ALL USING (auth.uid() = user_id);

-- Trigger for updated_at (drop if exists first)
DROP TRIGGER IF EXISTS update_user_profiles_updated_at ON user_profiles;
CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE ON user_profiles
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();