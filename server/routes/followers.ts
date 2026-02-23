import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";
import { createNotification } from "./notifications";

// Follow schema for validation
const FollowSchema = z.object({
  following_id: z.string().uuid(),
});

export const handleGetFollowers = async (req: Request, res: Response) => {
  try {
    const { user_id } = req.params;
    console.log("=== GET FOLLOWERS REQUEST ===");
    console.log("User ID:", user_id);

    // Get followers with user profile info using JOIN
    const result = await db.query(
      `SELECT 
        uf.*,
        json_build_object(
          'id', u.id,
          'full_name', u.full_name,
          'profile_image', u.profile_image,
          'university', u.university
        ) as follower
      FROM public.user_followers uf
      JOIN auth.users u ON u.id = uf.follower_id
      WHERE uf.following_id = $1
      ORDER BY uf.created_at DESC`,
      [user_id]
    );

    console.log(
      `Found ${result.rows.length} followers for user ${user_id}`,
    );
    res.json(result.rows || []);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch followers" });
  }
};

export const handleGetFollowing = async (req: Request, res: Response) => {
  try {
    const { user_id } = req.params;

    // Get following with user profile info using JOIN
    const result = await db.query(
      `SELECT 
        uf.*,
        json_build_object(
          'id', u.id,
          'full_name', u.full_name,
          'profile_image', u.profile_image,
          'university', u.university
        ) as following
      FROM public.user_followers uf
      JOIN auth.users u ON u.id = uf.following_id
      WHERE uf.follower_id = $1
      ORDER BY uf.created_at DESC`,
      [user_id]
    );

    res.json(result.rows || []);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch following" });
  }
};

export const handleFollowUser = async (req: Request, res: Response) => {
  try {
    console.log("=== FOLLOW USER REQUEST ===");
    console.log("Request body:", req.body);

    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const validatedData = FollowSchema.parse(req.body);
    console.log("Following user:", validatedData.following_id);

    // Check if user is trying to follow themselves
    if (user.id === validatedData.following_id) {
      return res.status(400).json({ error: "Cannot follow yourself" });
    }

    // Check if already following
    const { data: existingFollow } = await from("user_followers")
      .select("id")
      .eq("follower_id", user.id)
      .eq("following_id", validatedData.following_id)
      .execute();

    if (existingFollow && existingFollow.length > 0) {
      return res.status(400).json({ error: "Already following this user" });
    }

    // Create the follow relationship with user info
    const result = await db.query(
      `INSERT INTO public.user_followers (follower_id, following_id, created_at)
       VALUES ($1, $2, $3)
       RETURNING 
         *,
         (SELECT json_build_object(
           'id', u.id,
           'full_name', u.full_name,
           'profile_image', u.profile_image,
           'university', u.university
         ) FROM auth.users u WHERE u.id = $2) as following`,
      [user.id, validatedData.following_id, new Date().toISOString()]
    );

    const newFollow = result.rows[0];

    // Create notification for the followed user
    try {
      await createNotification(
        validatedData.following_id,
        "new_follower",
        "You have a new follower",
        `${newFollow.following?.full_name || "Someone"} started following you`,
        {
          follower_id: user.id,
          follower_name: newFollow.following?.full_name,
        },
      );
    } catch (notifError) {
      console.warn("Failed to create notification:", notifError);
    }

    console.log("Follow relationship created successfully:", newFollow.id);
    res.status(201).json(newFollow);
  } catch (error) {
    if (error instanceof z.ZodError) {
      console.error("Validation error:", error.errors);
      res
        .status(400)
        .json({ error: "Invalid follow data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to follow user" });
    }
  }
};

export const handleUnfollowUser = async (req: Request, res: Response) => {
  try {
    const { user_id } = req.params; // user to unfollow

    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { error } = await from("user_followers")
      .delete()
      .eq("follower_id", user.id)
      .eq("following_id", user_id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to unfollow user" });
    }

    res.json({ message: "Successfully unfollowed user" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to unfollow user" });
  }
};

export const handleGetFollowStats = async (req: Request, res: Response) => {
  try {
    const { user_id } = req.params;
    console.log("=== GET FOLLOW STATS REQUEST ===");
    console.log("User ID:", user_id);

    // Get follower and following counts
    const result = await db.query(
      `SELECT 
        (SELECT COUNT(*) FROM public.user_followers WHERE following_id = $1) as followers,
        (SELECT COUNT(*) FROM public.user_followers WHERE follower_id = $1) as following`,
      [user_id]
    );

    const stats = result.rows[0];
    const followersCount = parseInt(stats.followers) || 0;
    const followingCount = parseInt(stats.following) || 0;

    console.log(
      `Follow stats for user ${user_id}: ${followersCount} followers, ${followingCount} following`,
    );

    res.json({
      followers: followersCount,
      following: followingCount,
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch follow stats" });
  }
};
