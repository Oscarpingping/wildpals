-- Migration: Create class_members table
-- Description: Creates the class_members junction table for many-to-many relationship between classes and students

-- Create class_members table
CREATE TABLE IF NOT EXISTS class_members (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    class_id UUID NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
    student_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    removed_at TIMESTAMP,
    
    -- Constraint: One student can only have one active membership per class
    CONSTRAINT unique_active_class_member UNIQUE (class_id, student_id, removed_at)
);

-- Create indexes for performance
CREATE INDEX idx_class_members_class_id ON class_members(class_id);
CREATE INDEX idx_class_members_student_id ON class_members(student_id);
CREATE INDEX idx_class_members_removed_at ON class_members(removed_at);
CREATE INDEX idx_class_members_joined_at ON class_members(joined_at);

-- Add table and column comments
COMMENT ON TABLE class_members IS 'Class members junction table - manages student membership in classes';
COMMENT ON COLUMN class_members.id IS 'Unique membership record identifier';
COMMENT ON COLUMN class_members.class_id IS 'ID of the class';
COMMENT ON COLUMN class_members.student_id IS 'ID of the student user';
COMMENT ON COLUMN class_members.joined_at IS 'Timestamp when student joined the class';
COMMENT ON COLUMN class_members.removed_at IS 'Soft delete timestamp (NULL if still a member)';
