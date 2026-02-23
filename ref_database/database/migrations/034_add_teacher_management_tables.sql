-- 034_add_teacher_management_tables.sql
-- Create tables for teacher management system

-- 1. Create classes table
CREATE TABLE IF NOT EXISTS classes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  teacher_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name VARCHAR(50) NOT NULL,
  description VARCHAR(200),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  deleted_at TIMESTAMP
);

-- 2. Create class_members table
CREATE TABLE IF NOT EXISTS class_members (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  class_id UUID NOT NULL REFERENCES classes(id) ON DELETE CASCADE,
  student_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  removed_at TIMESTAMP,
  UNIQUE(class_id, student_id)
);

-- 3. Add indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_classes_teacher_id ON classes(teacher_id);
CREATE INDEX IF NOT EXISTS idx_classes_deleted_at ON classes(deleted_at);
CREATE INDEX IF NOT EXISTS idx_class_members_class_id ON class_members(class_id);
CREATE INDEX IF NOT EXISTS idx_class_members_student_id ON class_members(student_id);
CREATE INDEX IF NOT EXISTS idx_class_members_removed_at ON class_members(removed_at);

-- 4. Add comments
COMMENT ON TABLE classes IS '教师创建的班级';
COMMENT ON TABLE class_members IS '班级成员关系表';
COMMENT ON COLUMN classes.teacher_id IS '创建班级的教师ID';
COMMENT ON COLUMN classes.name IS '班级名称';
COMMENT ON COLUMN classes.description IS '班级描述';
COMMENT ON COLUMN classes.is_active IS '班级是否激活';
COMMENT ON COLUMN classes.deleted_at IS '软删除时间';
COMMENT ON COLUMN class_members.class_id IS '班级ID';
COMMENT ON COLUMN class_members.student_id IS '学生ID';
COMMENT ON COLUMN class_members.joined_at IS '加入班级时间';
COMMENT ON COLUMN class_members.removed_at IS '移出班级时间（软删除）';
