import { db } from './postgres.js';
import jwt from 'jsonwebtoken';

const JWT_SECRET = process.env.JWT_SECRET || 'your-secret-key-change-in-production';

export interface User {
  id: string;
  email: string;
  phone?: string;
  user_metadata?: any;
  created_at: string;
}

/**
 * 从 JWT token 获取用户信息
 */
export async function getUserFromToken(authHeader: string): Promise<User | null> {
  if (!authHeader?.startsWith('Bearer ')) {
    return null;
  }

  const token = authHeader.split(' ')[1];

  try {
    // 验证 JWT token
    const decoded = jwt.verify(token, JWT_SECRET) as any;
    
    // 从数据库获取用户信息
    const result = await db.query(
      'SELECT id, email, phone, raw_user_meta_data as user_metadata, created_at FROM auth.users WHERE id = $1',
      [decoded.sub || decoded.userId]
    );

    if (result.rows.length === 0) {
      return null;
    }

    return result.rows[0];
  } catch (error) {
    console.error('Error getting user from token:', error);
    return null;
  }
}

/**
 * 生成 JWT token
 */
export function generateToken(userId: string, email: string): string {
  return jwt.sign(
    {
      sub: userId,
      email: email,
      iat: Math.floor(Date.now() / 1000),
      exp: Math.floor(Date.now() / 1000) + (7 * 24 * 60 * 60), // 7 days
    },
    JWT_SECRET
  );
}

/**
 * 验证用户密码（使用 auth.users 表）
 */
export async function verifyPassword(email: string, password: string): Promise<User | null> {
  try {
    // 从 auth.users 表获取用户
    const result = await db.query(
      `SELECT id, email, phone, encrypted_password, raw_user_meta_data as user_metadata, created_at 
       FROM auth.users 
       WHERE email = $1`,
      [email]
    );

    if (result.rows.length === 0) {
      return null;
    }

    const user = result.rows[0];
    
    // Supabase 使用 bcrypt 加密密码
    const bcrypt = require('bcrypt');
    const isPasswordValid = await bcrypt.compare(password, user.encrypted_password);
    
    if (!isPasswordValid) {
      return null;
    }
    
    return {
      id: user.id,
      email: user.email,
      phone: user.phone,
      user_metadata: user.user_metadata,
      created_at: user.created_at,
    };
  } catch (error) {
    console.error('Error verifying password:', error);
    return null;
  }
}

/**
 * 创建新用户（在 auth.users 表）
 */
export async function createUser(email: string, password: string, metadata?: any): Promise<User | null> {
  try {
    // 使用 bcrypt 加密密码
    const bcrypt = require('bcrypt');
    const saltRounds = 10;
    const hashedPassword = await bcrypt.hash(password, saltRounds);
    
    const result = await db.query(
      `INSERT INTO auth.users (email, encrypted_password, raw_user_meta_data, created_at, updated_at)
       VALUES ($1, $2, $3, NOW(), NOW())
       RETURNING id, email, phone, raw_user_meta_data as user_metadata, created_at`,
      [email, hashedPassword, JSON.stringify(metadata || {})]
    );

    return result.rows[0];
  } catch (error) {
    console.error('Error creating user:', error);
    return null;
  }
}

// Database types
export interface Database {
  public: {
    Tables: {
      profiles: {
        Row: {
          id: string;
          email: string;
          full_name: string | null;
          university: string | null;
          bio: string | null;
          profile_image: string | null;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id: string;
          email: string;
          full_name?: string | null;
          university?: string | null;
          bio?: string | null;
          profile_image?: string | null;
        };
        Update: {
          full_name?: string | null;
          university?: string | null;
          bio?: string | null;
          profile_image?: string | null;
        };
      };
      clubs: {
        Row: {
          id: string;
          name: string;
          description: string | null;
          type: string;
          location: string;
          profile_image: string | null;
          website: string | null;
          contact_email: string | null;
          member_count: number;
          created_by: string | null;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id: string;
          name: string;
          description?: string | null;
          type: string;
          location: string;
          profile_image?: string | null;
          website?: string | null;
          contact_email?: string | null;
          created_by?: string | null;
        };
        Update: {
          name?: string;
          description?: string | null;
          location?: string;
          profile_image?: string | null;
          website?: string | null;
          contact_email?: string | null;
        };
      };
      club_memberships: {
        Row: {
          id: string;
          club_id: string;
          user_id: string;
          role: "member" | "manager";
          status: "pending" | "approved" | "denied";
          requested_at: string;
          approved_at: string | null;
          message: string | null;
        };
        Insert: {
          club_id: string;
          user_id: string;
          role?: "member" | "manager";
          status?: "pending" | "approved" | "denied";
          message?: string | null;
        };
        Update: {
          role?: "member" | "manager";
          status?: "pending" | "approved" | "denied";
          approved_at?: string | null;
        };
      };
      activities: {
        Row: {
          id: string;
          title: string;
          type: string;
          date: string;
          time: string;
          location: string;
          meetup_location: string;
          max_participants: number | null;
          special_comments: string | null;
          difficulty: string | null;
          club_id: string | null;
          organizer_id: string;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          title: string;
          type: string;
          date: string;
          time: string;
          location: string;
          meetup_location: string;
          max_participants?: number | null;
          special_comments?: string | null;
          difficulty?: string | null;
          club_id?: string | null;
          organizer_id: string;
        };
        Update: {
          title?: string;
          type?: string;
          date?: string;
          time?: string;
          location?: string;
          meetup_location?: string;
          max_participants?: number | null;
          special_comments?: string | null;
          difficulty?: string | null;
          club_id?: string | null;
        };
      };
    };
  };
}
