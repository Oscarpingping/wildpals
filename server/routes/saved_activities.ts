import { Router, Request, Response } from "express";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

const router = Router();

// GET /api/saved-activities - Get user's saved activities
export const handleGetSavedActivities = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Get saved activities with full activity details using JOIN
    const result = await db.query(
      `SELECT 
        sa.id,
        sa.saved_at,
        json_build_object(
          'id', a.id,
          'title', a.title,
          'description', a.description,
          'activity_type', a.activity_type,
          'date_time', a.date_time,
          'location', a.location,
          'coordinates', a.coordinates,
          'max_participants', a.max_participants,
          'current_participants', a.current_participants,
          'difficulty_level', a.difficulty_level,
          'activity_image', a.activity_image,
          'route_link', a.route_link,
          'special_requirements', a.special_requirements,
          'price_per_person', a.price_per_person,
          'status', a.status,
          'club_id', a.club_id,
          'activity_data', a.activity_data,
          'created_at', a.created_at,
          'updated_at', a.updated_at,
          'organizer', json_build_object(
            'id', u.id,
            'full_name', u.full_name,
            'profile_image', u.profile_image
          ),
          'club', CASE WHEN c.id IS NOT NULL THEN json_build_object(
            'id', c.id,
            'name', c.name,
            'profile_image', c.profile_image
          ) ELSE NULL END
        ) as activity
      FROM public.saved_activities sa
      JOIN public.activities a ON a.id = sa.activity_id
      JOIN auth.users u ON u.id = a.organizer_id
      LEFT JOIN public.clubs c ON c.id = a.club_id
      WHERE sa.user_id = $1
      ORDER BY sa.saved_at DESC`,
      [user.id]
    );

    res.json({
      success: true,
      data: result.rows || [],
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch saved activities",
    });
  }
};

// POST /api/saved-activities - Save an activity
export const handleSaveActivity = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    const { activity_id } = req.body;
    if (!activity_id) {
      return res.status(400).json({
        success: false,
        error: "Activity ID is required",
      });
    }

    // Check if activity exists
    const { data: activityExists } = await from("activities")
      .select("id")
      .eq("id", activity_id)
      .execute();

    if (!activityExists || activityExists.length === 0) {
      return res.status(404).json({
        success: false,
        error: "Activity not found",
      });
    }

    // Save the activity (use INSERT with ON CONFLICT to handle duplicates)
    const result = await db.query(
      `INSERT INTO public.saved_activities (user_id, activity_id, saved_at)
       VALUES ($1, $2, $3)
       ON CONFLICT (user_id, activity_id) DO UPDATE SET saved_at = $3
       RETURNING *`,
      [user.id, activity_id, new Date().toISOString()]
    );

    res.json({
      success: true,
      data: result.rows[0],
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to save activity",
    });
  }
};

// DELETE /api/saved-activities/:activityId - Unsave an activity
export const handleUnsaveActivity = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    const { activityId } = req.params;
    if (!activityId) {
      return res.status(400).json({
        success: false,
        error: "Activity ID is required",
      });
    }

    // Remove the saved activity
    const { error } = await from("saved_activities")
      .delete()
      .eq("user_id", user.id)
      .eq("activity_id", activityId)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({
        success: false,
        error: "Failed to unsave activity",
      });
    }

    res.json({
      success: true,
      message: "Activity unsaved successfully",
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to unsave activity",
    });
  }
};

// GET /api/saved-activities/check/:activityId - Check if activity is saved
export const handleCheckActivitySaved = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    const { activityId } = req.params;
    if (!activityId) {
      return res.status(400).json({
        success: false,
        error: "Activity ID is required",
      });
    }

    // Check if activity is saved
    const { data: savedActivity } = await from("saved_activities")
      .select("id")
      .eq("user_id", user.id)
      .eq("activity_id", activityId)
      .execute();

    res.json({
      success: true,
      data: {
        is_saved: savedActivity && savedActivity.length > 0,
      },
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to check saved status",
    });
  }
};

// Route definitions
router.get("/", handleGetSavedActivities);
router.post("/", handleSaveActivity);
router.delete("/:activityId", handleUnsaveActivity);
router.get("/check/:activityId", handleCheckActivitySaved);

export default router;
