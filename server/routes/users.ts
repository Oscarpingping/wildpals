import { Request, Response } from "express";
import { z } from "zod";
import { hashPassword, verifyPassword, generateToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

const UserRegistrationSchema = z.object({
  email: z.string().email("Invalid email format"),
  password: z.string().min(6, "Password must be at least 6 characters"),
  full_name: z.string().min(2, "Name must be at least 2 characters"),
  university: z.string().optional(),
  bio: z.string().optional(),
});

const UserLoginSchema = z.object({
  email: z.string().email("Invalid email format"),
  password: z.string().min(1, "Password is required"),
});

export const handleUserRegistration = async (req: Request, res: Response) => {
  try {
    console.log("=== USER REGISTRATION REQUEST ===");
    console.log("Request body:", JSON.stringify(req.body, null, 2));

    // Validate request data
    const validatedData = UserRegistrationSchema.parse(req.body);
    console.log("Validated data:", validatedData);

    // Check if user already exists
    const { data: existingUser } = await from("auth.users")
      .select("id")
      .eq("email", validatedData.email)
      .execute();

    if (existingUser && existingUser.length > 0) {
      return res.status(400).json({
        success: false,
        error: "User with this email already exists",
      });
    }

    // Hash password
    const hashedPassword = await hashPassword(validatedData.password);

    // Create user in auth.users table
    const userId = crypto.randomUUID();
    const { error: authError } = await from("auth.users")
      .insert({
        id: userId,
        email: validatedData.email,
        encrypted_password: hashedPassword,
        email_confirmed_at: new Date().toISOString(), // Auto-confirm in development
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .execute();

    if (authError) {
      console.error("Auth creation error:", authError);
      return res.status(400).json({
        success: false,
        error: "Failed to create user account",
        details: authError,
      });
    }

    console.log("User created successfully:", userId);

    // Create profile in profiles table
    const { data: profile, error: profileError } = await from("profiles")
      .insert({
        id: userId,
        email: validatedData.email,
        full_name: validatedData.full_name,
        university: validatedData.university || null,
        bio: validatedData.bio || null,
        profile_image: null,
        created_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .execute();

    if (profileError) {
      console.error("Profile creation error:", profileError);

      // Try to clean up the auth user if profile creation failed
      try {
        await from("auth.users").delete().eq("id", userId).execute();
      } catch (cleanupError) {
        console.error(
          "Failed to cleanup auth user after profile error:",
          cleanupError,
        );
      }

      return res.status(500).json({
        success: false,
        error: "Failed to create user profile",
        details: profileError,
      });
    }

    console.log("Profile created successfully:", profile);

    // Generate JWT token
    const token = generateToken({ id: userId, email: validatedData.email });

    // Return success response
    res.status(201).json({
      success: true,
      message: "Account created successfully",
      user: {
        id: userId,
        email: validatedData.email,
        created_at: new Date().toISOString(),
      },
      profile: profile && profile.length > 0 ? profile[0] : null,
      session: {
        access_token: token,
        user: { id: userId, email: validatedData.email },
      },
    });
  } catch (error) {
    console.error("Registration error:", error);

    if (error instanceof z.ZodError) {
      return res.status(400).json({
        success: false,
        error: "Invalid registration data",
        details: error.errors,
      });
    }

    res.status(500).json({
      success: false,
      error: "Internal server error during registration",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleUserLogin = async (req: Request, res: Response) => {
  try {
    console.log("=== USER LOGIN REQUEST ===");
    console.log("Request body email:", req.body.email);

    // Validate request data
    const validatedData = UserLoginSchema.parse(req.body);
    console.log("Login attempt for:", validatedData.email);

    // Find user by email
    const { data: authUser, error: authError } = await from("auth.users")
      .select("id, email, encrypted_password, created_at")
      .eq("email", validatedData.email)
      .execute();

    if (authError || !authUser || authUser.length === 0) {
      console.error("User not found:", validatedData.email);
      return res.status(401).json({
        success: false,
        error: "Invalid login credentials",
      });
    }

    const user = authUser[0];

    // Verify password
    const isValidPassword = await verifyPassword(
      validatedData.password,
      user.encrypted_password
    );

    if (!isValidPassword) {
      console.error("Invalid password for user:", validatedData.email);
      return res.status(401).json({
        success: false,
        error: "Invalid login credentials",
      });
    }

    console.log("Login successful for user:", user.id);

    // Fetch user profile
    const { data: profile, error: profileError } = await from("profiles")
      .select("*")
      .eq("id", user.id)
      .execute();

    if (profileError || !profile || profile.length === 0) {
      console.error("Profile fetch error:", profileError);
      return res.status(500).json({
        success: false,
        error: "Failed to fetch user profile",
      });
    }

    // Generate JWT token
    const token = generateToken({ id: user.id, email: user.email });

    // Return success response with user and profile data
    res.json({
      success: true,
      message: "Login successful",
      user: {
        id: user.id,
        email: user.email,
        created_at: user.created_at,
      },
      profile: profile[0],
      session: {
        access_token: token,
        user: { id: user.id, email: user.email },
      },
    });
  } catch (error) {
    console.error("Login error:", error);

    if (error instanceof z.ZodError) {
      return res.status(400).json({
        success: false,
        error: "Invalid login data",
        details: error.errors,
      });
    }

    res.status(500).json({
      success: false,
      error: "Internal server error during login",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleGetUserProfile = async (req: Request, res: Response) => {
  try {
    console.log("=== GET USER PROFILE REQUEST ===");

    // Extract user ID from auth token or params
    const userId = (req as any).params?.id || (req as any).params?.userId || (req as any).user?.id;

    if (!userId) {
      return res.status(400).json({
        success: false,
        error: "User ID is required",
      });
    }

    console.log("Fetching profile for user:", userId);

    // Fetch user profile from database
    const { data: profile, error: profileError } = await from("profiles")
      .select("*")
      .eq("id", userId)
      .execute();

    if (profileError || !profile || profile.length === 0) {
      console.error("Profile fetch error:", profileError);
      return res.status(404).json({
        success: false,
        error: "Profile not found",
      });
    }

    res.json({
      success: true,
      profile: profile[0],
    });
  } catch (error) {
    console.error("Get profile error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch profile",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleUpdateUserProfile = async (req: Request, res: Response) => {
  try {
    console.log("=== UPDATE USER PROFILE REQUEST ===");
    console.log("Request body:", JSON.stringify(req.body, null, 2));

    const userId = (req as any).params?.id || (req as any).params?.userId || (req as any).user?.id;

    if (!userId) {
      return res.status(400).json({
        success: false,
        error: "User ID is required",
      });
    }

    console.log("Updating profile for user:", userId);

    // Filter valid profile fields
    const allowedFields = ["full_name", "university", "bio", "profile_image"];
    const updateData: any = {};
    
    for (const [key, value] of Object.entries(req.body)) {
      if (allowedFields.includes(key)) {
        updateData[key] = value;
      }
    }

    // Add updated timestamp
    updateData.updated_at = new Date().toISOString();

    console.log("Update data:", updateData);

    // Update profile in database
    const { data: updatedProfile, error: updateError } = await from("profiles")
      .update(updateData)
      .eq("id", userId)
      .execute();

    if (updateError) {
      console.error("Profile update error:", updateError);
      return res.status(500).json({
        success: false,
        error: "Failed to update profile",
        details: updateError,
      });
    }

    // Fetch updated profile
    const { data: profile } = await from("profiles")
      .select("*")
      .eq("id", userId)
      .execute();

    res.json({
      success: true,
      message: "Profile updated successfully",
      profile: profile && profile.length > 0 ? profile[0] : null,
    });
  } catch (error) {
    console.error("Update profile error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to update profile",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleGetUsers = async (req: Request, res: Response) => {
  try {
    console.log("=== GET USERS REQUEST ===");

    // Fetch users from database
    const { data: users, error: usersError } = await from("profiles")
      .select("id, email, full_name, university, bio, profile_image, created_at")
      .execute();

    if (usersError) {
      console.error("Users fetch error:", usersError);
      return res.status(500).json({
        success: false,
        error: "Failed to fetch users",
      });
    }

    // Apply ordering and limit
    const sortedUsers = (users || [])
      .sort((a, b) => new Date(b.created_at).getTime() - new Date(a.created_at).getTime())
      .slice(0, 50);

    res.json({
      success: true,
      users: sortedUsers,
      total: sortedUsers.length,
    });
  } catch (error) {
    console.error("Get users error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch users",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleClubCreation = async (req: Request, res: Response) => {
  try {
    console.log("=== CLUB CREATION REQUEST ===");
    console.log("Request body:", JSON.stringify(req.body, null, 2));

    const { name, description, type, location, isPrivate = false } = req.body;

    if (!name || !description || !type || !location) {
      return res.status(400).json({
        success: false,
        error: "Name, description, type, and location are required",
      });
    }

    // Check if Supabase is configured
    if (!supabaseAdmin) {
      console.log("Supabase not configured, returning demo response");

      const demoClub = {
        id: `demo-club-${Date.now()}`,
        name,
        description,
        type,
        location,
        isPrivate,
        memberCount: 1,
        managerId: "demo-user-current",
        created_at: new Date().toISOString(),
      };

      return res.status(201).json({
        success: true,
        message: "Demo club created successfully",
        club: demoClub,
      });
    }

    // In a real implementation, this would create a club in the database
    const clubData = {
      name,
      description,
      type,
      location,
      is_private: isPrivate,
      member_count: 1,
      manager_id: req.user?.id || "unknown",
      created_at: new Date().toISOString(),
    };

    // For now, return a demo response since we don't have clubs table
    const demoClub = {
      id: `club-${Date.now()}`,
      ...clubData,
    };

    res.status(201).json({
      success: true,
      message: "Club created successfully",
      club: demoClub,
    });
  } catch (error) {
    console.error("Club creation error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to create club",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

export const handleGetUserClubs = async (req: Request, res: Response) => {
  try {
    console.log("=== GET USER CLUBS REQUEST ===");

    const userId = (req as any).params?.id || (req as any).params?.userId || (req as any).user?.id;

    if (!userId) {
      return res.status(400).json({
        success: false,
        error: "User ID is required",
      });
    }

    console.log("Fetching clubs for user:", userId);

    // Use raw SQL for JOIN query
    const result = await db.query(
      `SELECT 
        c.id,
        c.name,
        c.description,
        c.type,
        c.location,
        c.member_count as "memberCount",
        cm.role,
        cm.requested_at as "joinedAt"
      FROM club_memberships cm
      JOIN clubs c ON cm.club_id = c.id
      WHERE cm.user_id = $1 AND cm.status = 'approved'
      ORDER BY cm.requested_at DESC`,
      [userId]
    );

    res.json({
      success: true,
      clubs: result.rows || [],
      total: result.rows?.length || 0,
    });
  } catch (error) {
    console.error("Get user clubs error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch user clubs",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};

// Add missing functions that server index expects
export const handleCreateUser = async (req: Request, res: Response) => {
  // Alias to handleUserRegistration
  return handleUserRegistration(req, res);
};

export const handleGetUser = async (req: Request, res: Response) => {
  // Alias to handleGetUserProfile
  return handleGetUserProfile(req, res);
};

export const handleUpdateUser = async (req: Request, res: Response) => {
  // Alias to handleUpdateUserProfile
  return handleUpdateUserProfile(req, res);
};

export const handleGetUserActivityHistory = async (
  req: Request,
  res: Response,
) => {
  try {
    const {
      user_id,
      status = "completed",
      limit = 20,
      offset = 0,
      include_reviews,
    } = req.query;

    console.log("=== GET USER ACTIVITY HISTORY ===");
    console.log("Query params:", {
      user_id,
      status,
      limit,
      offset,
      include_reviews,
    });

    const userId = user_id || (req as any).user?.id;

    if (!userId) {
      return res.status(400).json({
        success: false,
        error: "User ID is required",
      });
    }

    // Use raw SQL for complex JOIN query
    const result = await db.query(
      `SELECT 
        a.id,
        a.title,
        a.activity_type,
        a.date_time as date,
        a.location,
        a.organizer_id,
        p.full_name as organizer_name,
        (SELECT COUNT(*) FROM activity_participants WHERE activity_id = a.id AND status = 'joined') as participant_count,
        ap.status,
        COALESCE(AVG(ar.rating), 0) as average_rating,
        COUNT(ar.id) as total_reviews
      FROM activity_participants ap
      JOIN activities a ON ap.activity_id = a.id
      JOIN profiles p ON a.organizer_id = p.id
      LEFT JOIN activity_reviews ar ON a.id = ar.activity_id
      WHERE ap.user_id = $1 AND ap.status = $2
      GROUP BY a.id, a.title, a.activity_type, a.date_time, a.location, a.organizer_id, p.full_name, ap.status
      ORDER BY a.date_time DESC
      LIMIT $3 OFFSET $4`,
      [userId, status, Number(limit), Number(offset)]
    );

    res.json({
      success: true,
      data: result.rows || [],
    });
  } catch (error) {
    console.error("Get user activity history error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch activity history",
    });
  }
};

export const handleGetActivitiesNeedingReview = async (
  req: Request,
  res: Response,
) => {
  try {
    console.log("=== GET ACTIVITIES NEEDING REVIEW ===");

    const userId = (req as any).user?.id;

    if (!userId) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Find completed activities that user participated in but hasn't reviewed
    const result = await db.query(
      `SELECT 
        a.id,
        a.title,
        a.activity_type,
        a.date_time as date,
        a.location,
        a.organizer_id,
        p.full_name as organizer_name
      FROM activity_participants ap
      JOIN activities a ON ap.activity_id = a.id
      JOIN profiles p ON a.organizer_id = p.id
      LEFT JOIN activity_reviews ar ON a.id = ar.activity_id AND ar.reviewer_id = $1
      WHERE ap.user_id = $1 
        AND ap.status = 'completed'
        AND a.date_time < NOW()
        AND ar.id IS NULL
      ORDER BY a.date_time DESC`,
      [userId]
    );

    res.json({
      success: true,
      data: result.rows || [],
    });
  } catch (error) {
    console.error("Get activities needing review error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch activities needing review",
    });
  }
};

export const handleProfileOnboarding = async (req: Request, res: Response) => {
  try {
    console.log("=== PROFILE ONBOARDING REQUEST ===");
    console.log("Request body:", JSON.stringify(req.body, null, 2));

    const userId = (req as any).user?.id;

    if (!userId) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    console.log("Creating/updating profile from onboarding for user:", userId);

    // Prepare profile data
    const profileData: any = {
      full_name: req.body.full_name || req.body.name,
      email: req.body.email,
      university: req.body.university || null,
      bio: req.body.bio || null,
      updated_at: new Date().toISOString(),
    };

    // Use UPSERT with raw SQL
    const result = await db.query(
      `INSERT INTO profiles (id, email, full_name, university, bio, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, NOW(), NOW())
       ON CONFLICT (id) 
       DO UPDATE SET 
         full_name = EXCLUDED.full_name,
         email = EXCLUDED.email,
         university = EXCLUDED.university,
         bio = EXCLUDED.bio,
         updated_at = NOW()
       RETURNING *`,
      [
        userId,
        profileData.email,
        profileData.full_name,
        profileData.university,
        profileData.bio,
      ]
    );

    if (!result.rows || result.rows.length === 0) {
      return res.status(500).json({
        success: false,
        error: "Failed to create/update profile",
      });
    }

    console.log("Profile onboarding successful:", result.rows[0]);

    res.json({
      success: true,
      message: "Profile created/updated successfully",
      profile: result.rows[0],
    });
  } catch (error) {
    console.error("Profile onboarding error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to process onboarding",
      details: error instanceof Error ? error.message : "Unknown error",
    });
  }
};
