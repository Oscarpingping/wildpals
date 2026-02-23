import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

// Review schema for validation
const ReviewSchema = z.object({
  activity_id: z.string().uuid(),
  reviewee_id: z.string().uuid(),
  rating: z.number().min(1).max(5),
  comment: z.string().optional(),
});

export const handleGetReviews = async (req: Request, res: Response) => {
  try {
    console.log("=== GET REVIEWS REQUEST ===");
    console.log("Query params:", req.query);

    const { activity_id, user_id } = req.query as {
      activity_id?: string;
      user_id?: string;
    };

    // Build query with JOIN for reviewer, reviewee, and activity info
    let query = `
      SELECT 
        ar.*,
        json_build_object(
          'id', reviewer.id,
          'full_name', reviewer.full_name,
          'profile_image', reviewer.profile_image
        ) as reviewer,
        json_build_object(
          'id', reviewee.id,
          'full_name', reviewee.full_name,
          'profile_image', reviewee.profile_image
        ) as reviewee,
        json_build_object(
          'id', a.id,
          'title', a.title,
          'date_time', a.date_time
        ) as activity
      FROM public.activity_reviews ar
      JOIN auth.users reviewer ON reviewer.id = ar.reviewer_id
      JOIN auth.users reviewee ON reviewee.id = ar.reviewee_id
      JOIN public.activities a ON a.id = ar.activity_id
      WHERE 1=1
    `;

    const params: string[] = [];
    let paramIndex = 1;

    if (activity_id) {
      query += ` AND ar.activity_id = $${paramIndex}`;
      params.push(activity_id);
      paramIndex++;
    }

    if (user_id) {
      query += ` AND ar.reviewee_id = $${paramIndex}`;
      params.push(user_id);
      paramIndex++;
    }

    query += ` ORDER BY ar.created_at DESC`;

    const result = await db.query(query, params);

    console.log(`Found ${result.rows.length} reviews`);
    res.json(result.rows || []);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch reviews" });
  }
};

export const handleCreateReview = async (req: Request, res: Response) => {
  try {
    console.log("=== CREATE REVIEW REQUEST ===");
    console.log("Request body:", JSON.stringify(req.body, null, 2));

    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const validatedData = ReviewSchema.parse(req.body);
    console.log("Validated review data:", validatedData);

    // Check if activity exists and has passed
    const { data: activity, error: activityError } = await from("activities")
      .select("id, date_time, organizer_id")
      .eq("id", validatedData.activity_id)
      .execute();

    if (activityError || !activity || activity.length === 0) {
      return res.status(404).json({ error: "Activity not found" });
    }

    const activityDate = new Date(activity[0].date_time);
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    if (activityDate >= today) {
      return res
        .status(400)
        .json({ error: "Cannot review activity before it has passed" });
    }

    // Check if user participated in the activity
    const { data: participation } = await from("activity_participants")
      .select("id")
      .eq("activity_id", validatedData.activity_id)
      .eq("user_id", user.id)
      .execute();

    if (!participation || participation.length === 0) {
      return res.status(403).json({
        error: "You must have participated in this activity to leave a review",
      });
    }

    // Check if user already reviewed this activity
    const { data: existingReview } = await from("activity_reviews")
      .select("id")
      .eq("activity_id", validatedData.activity_id)
      .eq("reviewer_id", user.id)
      .execute();

    if (existingReview && existingReview.length > 0) {
      return res
        .status(400)
        .json({ error: "You have already reviewed this activity" });
    }

    // Create the review with user info
    const result = await db.query(
      `INSERT INTO public.activity_reviews 
        (activity_id, reviewer_id, reviewee_id, rating, comment, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, $6)
       RETURNING 
         *,
         (SELECT json_build_object(
           'id', u.id,
           'full_name', u.full_name,
           'profile_image', u.profile_image
         ) FROM auth.users u WHERE u.id = $2) as reviewer,
         (SELECT json_build_object(
           'id', u.id,
           'full_name', u.full_name,
           'profile_image', u.profile_image
         ) FROM auth.users u WHERE u.id = $3) as reviewee`,
      [
        validatedData.activity_id,
        user.id,
        validatedData.reviewee_id,
        validatedData.rating,
        validatedData.comment || null,
        new Date().toISOString(),
      ]
    );

    const newReview = result.rows[0];

    console.log("Review created successfully:", newReview.id);
    res.status(201).json(newReview);
  } catch (error) {
    if (error instanceof z.ZodError) {
      console.error("Validation error:", error.errors);
      res
        .status(400)
        .json({ error: "Invalid review data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to create review" });
    }
  }
};

export const handleUpdateReview = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const updates = ReviewSchema.partial().parse(req.body);

    // Update review with user info
    const result = await db.query(
      `UPDATE public.activity_reviews
       SET rating = COALESCE($1, rating),
           comment = COALESCE($2, comment),
           updated_at = $3
       WHERE id = $4 AND reviewer_id = $5
       RETURNING 
         *,
         (SELECT json_build_object(
           'id', u.id,
           'full_name', u.full_name,
           'profile_image', u.profile_image
         ) FROM auth.users u WHERE u.id = reviewer_id) as reviewer,
         (SELECT json_build_object(
           'id', u.id,
           'full_name', u.full_name,
           'profile_image', u.profile_image
         ) FROM auth.users u WHERE u.id = reviewee_id) as reviewee`,
      [
        updates.rating,
        updates.comment,
        new Date().toISOString(),
        id,
        user.id,
      ]
    );

    if (result.rows.length === 0) {
      return res
        .status(404)
        .json({ error: "Review not found or permission denied" });
    }

    res.json(result.rows[0]);
  } catch (error) {
    if (error instanceof z.ZodError) {
      res
        .status(400)
        .json({ error: "Invalid update data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to update review" });
    }
  }
};

export const handleDeleteReview = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { error } = await from("activity_reviews")
      .delete()
      .eq("id", id)
      .eq("reviewer_id", user.id) // Only allow deleting own reviews
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to delete review" });
    }

    res.json({ message: "Review deleted successfully" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to delete review" });
  }
};
