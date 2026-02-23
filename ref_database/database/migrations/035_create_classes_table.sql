-- Migration: Create classes table
-- Description: Creates the classes table for teacher management system

-- Create classes table
CREATE TABLE IF NOT EXISTS classes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    teacher_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(50) NOT NULL,
    description VARCHAR(200),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP,
    
    -- Constraint: Same teacher cannot have duplicate class names (excluding deleted)
    CONSTRAINT unique_teacher_class_name UNIQUE (teacher_id, name, deleted_at)
);

-- Create indexes for performance
CREATE INDEX idx_classes_teacher_id ON classes(teacher_id);
CREATE INDEX idx_classes_is_active ON classes(is_active);
CREATE INDEX idx_classes_deleted_at ON classes(deleted_at);

-- Add table and column comments
COMMENT ON TABLE classes IS 'Teacher classes table - stores class information created by teachers';
COMMENT ON COLUMN classes.id IS 'Unique class identifier';
COMMENT ON COLUMN classes.teacher_id IS 'ID of the teacher who created this class';
COMMENT ON COLUMN classes.name IS 'Class name (max 50 characters)';
COMMENT ON COLUMN classes.description IS 'Class description (max 200 characters)';
COMMENT ON COLUMN classes.is_active IS 'Whether the class is active';
COMMENT ON COLUMN classes.created_at IS 'Class creation timestamp';
COMMENT ON COLUMN classes.updated_at IS 'Last update timestamp';
COMMENT ON COLUMN classes.deleted_at IS 'Soft delete timestamp (NULL if not deleted)';
