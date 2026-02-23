-- Migration: Add 'teacher' role to users table
-- Description: Extends the role constraint to include 'teacher' role for teacher management system

-- Drop existing role constraint
ALTER TABLE users DROP CONSTRAINT IF EXISTS users_role_check;

-- Add new role constraint with 'teacher' included
ALTER TABLE users ADD CONSTRAINT users_role_check 
    CHECK (role IN ('user', 'teacher', 'admin', 'super_admin'));

-- Add comment
COMMENT ON CONSTRAINT users_role_check ON users IS 'Valid user roles: user, teacher, admin, super_admin';
