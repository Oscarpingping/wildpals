import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

const ProfileUpdateSchema = z.object({
  // Basic Info
  full_name: z.string().optional(),
  bio: z.string().optional(),
  profile_image: z.string().optional(),
  email: z.string().email().optional(),
  phone: z.string().optional(),

  // Personal Details
  gender: z.string().optional(),
  age: z.number().min(13).max(120).optional(),
  date_of_birth: z.string().optional(),
  nationality: z.string().optional(),
  institution: z.string().optional(),
  university: z.string().optional(), // Keep for backward compatibility
  occupation: z.string().optional(),
  location: z.string().optional(),

  // Visibility Settings
  visibility_settings: z.object({
    profile_image: z.boolean().optional(),
    full_name: z.boolean().optional(),
    bio: z.boolean().optional(),
    email: z.boolean().optional(),
    phone: z.boolean().optional(),
    gender: z.boolean().optional(),
    age: z.boolean().optional(),
    date_of_birth: z.boolean().optional(),
    nationality: z.boolean().optional(),
    institution: z.boolean().optional(),
    occupation: z.boolean().optional(),
    location: z.boolean().optional(),
    sports: z.boolean().optional(),
    achievements: z.boolean().optional(),
    activities: z.boolean().optional(),
    reviews: z.boolean().optional(),
    followers: z.boolean().optional(),
    following: z.boolean().optional(),
  }).optional(),

  // Sports and Achievements (will be handled separately)
  sports: z.array(z.object({
    id: z.string(),
    sport: z.string(),
    level: z.string(),
    experience: z.string().optional(),
    maxGrade: z.string().optional(),
    certifications: z.array(z.string()).optional(),
    specialties: z.array(z.string()).optional(),
    preferences: z.array(z.string()).optional(),
  })).optional(),

  achievements: z.array(z.object({
    id: z.string(),
    title: z.string(),
    description: z.string().optional(),
    date: z.string().optional(),
    category: z.string().optional(),
    verified: z.boolean().optional(),
  })).optional(),
});

export const handleGetProfile = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { data: profile, error } = await from("profiles")
      .select("*")
      .eq("id", user.id)
      .single()
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to fetch profile" });
    }

    res.json(profile);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch profile" });
  }
};

export const handleUpdateProfile = async (req: Request, res: Response) => {
  try {
    console.log('=== PROFILE UPDATE REQUEST ===');
    console.log('Request body:', JSON.stringify(req.body, null, 2));
    console.log('Request headers authorization:', req.headers.authorization);

    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    console.log('Profile update request body:', req.body);

    const validatedData = ProfileUpdateSchema.parse(req.body);
    console.log('Validated data:', validatedData);

    // Extract sports and achievements data
    const { sports, achievements, ...profileData } = validatedData;
    console.log('Profile data to update:', profileData);

    // Filter out undefined values and prepare clean update data
    const cleanProfileData = Object.fromEntries(
      Object.entries(profileData).filter(([_, value]) => value !== undefined)
    );

    // Add institution mapping for backward compatibility
    if (cleanProfileData.institution || cleanProfileData.university) {
      cleanProfileData.institution = cleanProfileData.institution || cleanProfileData.university;
    }

    console.log('Clean profile data for update:', cleanProfileData);

    // Update profile
    const { data: updatedProfile, error: profileError } = await from("profiles")
      .update(cleanProfileData)
      .eq("id", user.id)
      .execute();

    if (profileError) {
      console.error("Profile update error:", profileError);
      console.error("Profile update data that failed:", profileData);
      return res.status(500).json({
        error: "Failed to update profile",
        details: profileError instanceof Error ? profileError.message : "Unknown error"
      });
    }

    const profile = updatedProfile && updatedProfile.length > 0 ? updatedProfile[0] : null;

    if (!profile) {
      return res.status(404).json({ error: "Profile not found" });
    }

    // Update sports if provided (skip if tables don't exist)
    if (sports && Array.isArray(sports)) {
      try {
        // Delete existing sports
        await from("profile_sports")
          .delete()
          .eq("profile_id", user.id)
          .execute();

        // Insert new sports
        if (sports.length > 0) {
          const sportsData = sports.map(sport => ({
            profile_id: user.id,
            sport: sport.sport || '',
            level: sport.level || 'Beginner',
            experience: sport.experience || '',
            max_grade: sport.maxGrade || '',
            certifications: sport.certifications || [],
            specialties: sport.specialties || [],
            preferences: sport.preferences || [],
          }));

          await from("profile_sports")
            .insert(sportsData)
            .execute();
        }
      } catch (sportsError) {
        console.error("Sports table may not exist, skipping sports update:", sportsError);
      }
    }

    // Update achievements if provided (skip if tables don't exist)
    if (achievements && Array.isArray(achievements)) {
      try {
        // Delete existing achievements
        await from("profile_achievements")
          .delete()
          .eq("profile_id", user.id)
          .execute();

        // Insert new achievements
        if (achievements.length > 0) {
          const achievementsData = achievements.map(achievement => ({
            profile_id: user.id,
            title: achievement.title || '',
            description: achievement.description || '',
            date: achievement.date || null,
            category: achievement.category || '',
            verified: achievement.verified || false,
          }));

          await from("profile_achievements")
            .insert(achievementsData)
            .execute();
        }
      } catch (achievementsError) {
        console.error("Achievements table may not exist, skipping achievements update:", achievementsError);
      }
    }

    // Return the updated profile with related data
    const response = {
      ...profile,
      sports: sports || [],
      achievements: achievements || [],
    };

    res.json(response);
  } catch (error) {
    console.error("Profile update error caught:", error);

    if (error instanceof z.ZodError) {
      console.error("Validation error details:", error.errors);
      res
        .status(400)
        .json({ error: "Invalid profile data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({
        error: "Failed to update profile",
        details: error instanceof Error ? error.message : "Unknown error"
      });
    }
  }
};

export const handleGetUserClubs = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Use raw SQL for JOIN query
    const result = await db.query(
      `SELECT 
        cm.role,
        cm.status,
        json_build_object(
          'id', c.id,
          'name', c.name,
          'description', c.description,
          'type', c.type,
          'location', c.location,
          'profile_image', c.profile_image,
          'website', c.website,
          'contact_email', c.contact_email,
          'member_count', c.member_count,
          'created_by', c.created_by,
          'created_at', c.created_at,
          'updated_at', c.updated_at
        ) as club
       FROM public.club_memberships cm
       JOIN public.clubs c ON cm.club_id = c.id
       WHERE cm.user_id = $1 AND cm.status = 'approved'`,
      [user.id]
    );

    const clubs = result.rows.map((row) => ({
      ...row.club,
      userRole: row.role,
    }));

    res.json(clubs);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch user clubs" });
  }
};

export const handleGetUserActivities = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Use raw SQL for JOIN query
    const result = await db.query(
      `SELECT 
        a.*,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'email', p.email
        ) as organizer,
        json_build_object(
          'id', c.id,
          'name', c.name
        ) as club
       FROM public.activities a
       LEFT JOIN public.profiles p ON a.organizer_id = p.id
       LEFT JOIN public.clubs c ON a.club_id = c.id
       WHERE a.organizer_id = $1
       ORDER BY a.date ASC`,
      [user.id]
    );

    res.json(result.rows);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch user activities" });
  }
};
