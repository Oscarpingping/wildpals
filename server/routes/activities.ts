import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";
import { createNotification } from "./notifications";

// Helper function to get authenticated user
async function getAuthenticatedUser(req: Request) {
  const authHeader = req.headers.authorization;
  if (!authHeader) {
    return null;
  }

  return await getUserFromToken(authHeader);
}

// Join request schema
const JoinActivityRequestSchema = z.object({
  message: z.string().max(500).optional(),
});

// Enhanced Activity schema for validation
const ActivitySchema = z.object({
  title: z.string().min(1).max(255),
  description: z.string().optional(),
  activity_type: z.enum([
    "cycling",
    "climbing",
    "running",
    "hiking",
    "skiing",
    "surfing",
    "tennis",
    "general",
  ]),
  date_time: z.string().datetime(), // ISO 8601 format
  location: z.string().min(1).max(255),
  coordinates: z
    .object({
      lat: z.number(),
      lng: z.number(),
    })
    .optional(),
  max_participants: z.number().positive().default(10),
  difficulty_level: z
    .enum(["beginner", "intermediate", "advanced", "all"])
    .default("beginner"),
  activity_image: z.string().url().optional(),
  route_link: z.string().url().optional(),
  special_requirements: z.string().optional(),
  price_per_person: z.number().min(0).default(0),
  club_id: z.string().uuid().optional(),
  activity_data: z.record(z.any()).optional(), // Flexible JSONB data
});

// Schema for updating activities (all fields optional except organizer validation)
const UpdateActivitySchema = ActivitySchema.partial();

// Schema for listing activities with filters
const ListActivitiesSchema = z.object({
  club_id: z.string().uuid().optional(),
  activity_type: z.string().optional(),
  location: z.string().optional(),
  difficulty_level: z.string().optional(),
  date_from: z.string().datetime().optional(),
  date_to: z.string().datetime().optional(),
  status: z.enum(["upcoming", "ongoing", "completed", "cancelled"]).optional(),
  limit: z
    .string()
    .transform((val) => parseInt(val) || 20)
    .optional(),
  offset: z
    .string()
    .transform((val) => parseInt(val) || 0)
    .optional(),
});

// GET /api/activities - List activities with filtering/search
// GET /api/activities/:id/participants - Get activity participants
export const handleGetActivityParticipants = async (
  req: Request,
  res: Response,
) => {
  try {
    const { id: activityId } = req.params;

    // Use raw SQL for JOIN query
    const result = await db.query(
      `SELECT 
        ap.id,
        ap.activity_id,
        ap.user_id,
        ap.status,
        ap.joined_at,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image
        ) as user
      FROM activity_participants ap
      JOIN profiles p ON ap.user_id = p.id
      WHERE ap.activity_id = $1 AND ap.status = 'joined'
      ORDER BY ap.joined_at ASC`,
      [activityId]
    );

    res.json({
      success: true,
      data: result.rows || [],
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch activity participants",
    });
  }
};

export const handleGetActivities = async (req: Request, res: Response) => {
  try {
    const filters = ListActivitiesSchema.parse(req.query);

    // Build WHERE conditions
    const conditions: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    // Default to showing only upcoming activities
    if (filters.status) {
      conditions.push(`a.status = $${paramIndex}`);
      params.push(filters.status);
      paramIndex++;
    } else {
      conditions.push(`a.status IN ('upcoming', 'ongoing')`);
    }

    if (filters.club_id) {
      conditions.push(`a.club_id = $${paramIndex}`);
      params.push(filters.club_id);
      paramIndex++;
    }

    if (filters.activity_type) {
      conditions.push(`a.activity_type = $${paramIndex}`);
      params.push(filters.activity_type);
      paramIndex++;
    }

    if (filters.location) {
      conditions.push(`a.location ILIKE $${paramIndex}`);
      params.push(`%${filters.location}%`);
      paramIndex++;
    }

    if (filters.difficulty_level) {
      conditions.push(`a.difficulty_level = $${paramIndex}`);
      params.push(filters.difficulty_level);
      paramIndex++;
    }

    if (filters.date_from) {
      conditions.push(`a.date_time >= $${paramIndex}`);
      params.push(filters.date_from);
      paramIndex++;
    }

    if (filters.date_to) {
      conditions.push(`a.date_time <= $${paramIndex}`);
      params.push(filters.date_to);
      paramIndex++;
    }

    const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';

    // Get total count
    const countResult = await db.query(
      `SELECT COUNT(*) as total FROM activities a ${whereClause}`,
      params
    );

    const total = parseInt(countResult.rows[0]?.total || '0');

    // Apply pagination
    const limit = filters.limit || 20;
    const offset = filters.offset || 0;

    // Main query with JOIN
    const result = await db.query(
      `SELECT 
        a.*,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image
        ) as organizer,
        CASE WHEN a.club_id IS NOT NULL THEN
          json_build_object(
            'id', c.id,
            'name', c.name,
            'profile_image', c.profile_image
          )
        ELSE NULL END as club,
        (SELECT COUNT(*) FROM activity_participants WHERE activity_id = a.id AND status = 'joined') as current_participants
      FROM activities a
      JOIN profiles p ON a.organizer_id = p.id
      LEFT JOIN clubs c ON a.club_id = c.id
      ${whereClause}
      ORDER BY a.date_time ASC
      LIMIT $${paramIndex} OFFSET $${paramIndex + 1}`,
      [...params, limit, offset]
    );

    res.json({
      success: true,
      data: result.rows || [],
      pagination: {
        total,
        limit,
        offset,
      },
    });
  } catch (error) {
    console.error("Server error:", error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({
        success: false,
        error: "Invalid query parameters",
        details: error.errors,
      });
    }
    res.status(500).json({
      success: false,
      error: "Failed to fetch activities",
    });
  }
};

// GET /api/activities/:id - Get activity details
export const handleGetActivity = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;

    // Use raw SQL for complex JOIN query
    const result = await db.query(
      `SELECT 
        a.*,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image,
          'email', p.email
        ) as organizer,
        CASE WHEN a.club_id IS NOT NULL THEN
          json_build_object(
            'id', c.id,
            'name', c.name,
            'profile_image', c.profile_image
          )
        ELSE NULL END as club,
        (SELECT COUNT(*) FROM activity_participants WHERE activity_id = a.id AND status = 'joined') as current_participants,
        (SELECT json_agg(
          json_build_object(
            'id', ap.id,
            'joined_at', ap.joined_at,
            'status', ap.status,
            'user', json_build_object(
              'id', pu.id,
              'full_name', pu.full_name,
              'profile_image', pu.profile_image
            )
          )
        ) FROM activity_participants ap
        JOIN profiles pu ON ap.user_id = pu.id
        WHERE ap.activity_id = a.id AND ap.status = 'joined') as participants
      FROM activities a
      JOIN profiles p ON a.organizer_id = p.id
      LEFT JOIN clubs c ON a.club_id = c.id
      WHERE a.id = $1`,
      [id]
    );

    if (!result.rows || result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: "Activity not found",
      });
    }

    res.json({
      success: true,
      data: result.rows[0],
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch activity",
    });
  }
};

// POST /api/activities - Create new activities
export const handleCreateActivity = async (req: Request, res: Response) => {
  try {
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    const validatedData = ActivitySchema.parse(req.body);

    // If club_id is provided, verify user is a member of that club
    if (validatedData.club_id) {
      const membershipResult = await db.query(
        `SELECT * FROM club_memberships 
         WHERE club_id = $1 AND user_id = $2 AND status = 'approved'`,
        [validatedData.club_id, user.id]
      );

      if (!membershipResult.rows || membershipResult.rows.length === 0) {
        return res.status(403).json({
          success: false,
          error:
            "You must be a member of this club to create activities for it",
        });
      }
    }

    // Ensure date_time is in the future
    const activityDateTime = new Date(validatedData.date_time);
    if (activityDateTime <= new Date()) {
      return res.status(400).json({
        success: false,
        error: "Activity date must be in the future",
      });
    }

    // Ensure profile exists before creating activity
    const profileResult = await db.query(
      `SELECT id FROM profiles WHERE id = $1`,
      [user.id]
    );

    if (!profileResult.rows || profileResult.rows.length === 0) {
      // Profile doesn't exist, create one
      console.log("Profile doesn't exist for user, creating one...");
      await db.query(
        `INSERT INTO profiles (id, email, full_name, created_at, updated_at)
         VALUES ($1, $2, $3, NOW(), NOW())`,
        [user.id, user.email, user.email?.split("@")[0] || "User"]
      );
      console.log("Profile created successfully");
    }

    // Insert activity
    const activityId = crypto.randomUUID();
    const insertResult = await db.query(
      `INSERT INTO activities (
        id, title, description, activity_type, organizer_id, club_id,
        date_time, location, coordinates, max_participants, difficulty_level,
        activity_image, route_link, special_requirements, price_per_person,
        activity_data, status, created_at, updated_at
      ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, 'upcoming', NOW(), NOW())
      RETURNING *`,
      [
        activityId,
        validatedData.title,
        validatedData.description || null,
        validatedData.activity_type,
        user.id,
        validatedData.club_id || null,
        validatedData.date_time,
        validatedData.location,
        validatedData.coordinates ? JSON.stringify(validatedData.coordinates) : null,
        validatedData.max_participants,
        validatedData.difficulty_level,
        validatedData.activity_image || null,
        validatedData.route_link || null,
        validatedData.special_requirements || null,
        validatedData.price_per_person,
        validatedData.activity_data ? JSON.stringify(validatedData.activity_data) : '{}',
      ]
    );

    // Fetch with organizer info
    const result = await db.query(
      `SELECT 
        a.*,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image
        ) as organizer
      FROM activities a
      JOIN profiles p ON a.organizer_id = p.id
      WHERE a.id = $1`,
      [activityId]
    );

    res.status(201).json({
      success: true,
      data: result.rows[0],
      message: "Activity created successfully",
    });
  } catch (error) {
    console.error("Create activity error:", error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({
        success: false,
        error: "Invalid activity data",
        details: error.errors,
      });
    }
    res.status(500).json({
      success: false,
      error: "Failed to create activity",
    });
  }
};

// PUT /api/activities/:id - Update activity (for organizers)
export const handleUpdateActivity = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Check if activity exists and user has permission
    const activityResult = await db.query(
      `SELECT a.*, c.id as club_exists 
       FROM activities a
       LEFT JOIN clubs c ON a.club_id = c.id
       WHERE a.id = $1`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: "Activity not found",
      });
    }

    const activity = activityResult.rows[0];

    // Check if user is the organizer or a club manager
    let hasPermission = activity.organizer_id === user.id;

    if (!hasPermission && activity.club_id) {
      const membershipResult = await db.query(
        `SELECT * FROM club_memberships 
         WHERE club_id = $1 AND user_id = $2 AND role = 'manager' AND status = 'approved'`,
        [activity.club_id, user.id]
      );

      hasPermission = membershipResult.rows && membershipResult.rows.length > 0;
    }

    if (!hasPermission) {
      return res.status(403).json({
        success: false,
        error: "You don't have permission to update this activity",
      });
    }

    const updates = UpdateActivitySchema.parse(req.body);

    // Validate date_time if provided
    if (updates.date_time) {
      const activityDateTime = new Date(updates.date_time);
      if (activityDateTime <= new Date()) {
        return res.status(400).json({
          success: false,
          error: "Activity date must be in the future",
        });
      }
    }

    // Build update query dynamically
    const updateFields: string[] = [];
    const updateValues: any[] = [];
    let paramIndex = 1;

    const allowedFields = [
      'title', 'description', 'activity_type', 'date_time', 'location',
      'coordinates', 'max_participants', 'difficulty_level', 'activity_image',
      'route_link', 'special_requirements', 'price_per_person', 'activity_data'
    ];

    for (const [key, value] of Object.entries(updates)) {
      if (allowedFields.includes(key) && value !== undefined) {
        updateFields.push(`${key} = $${paramIndex}`);
        updateValues.push(key === 'coordinates' || key === 'activity_data' ? JSON.stringify(value) : value);
        paramIndex++;
      }
    }

    if (updateFields.length === 0) {
      return res.status(400).json({
        success: false,
        error: "No valid fields to update",
      });
    }

    updateFields.push(`updated_at = NOW()`);
    updateValues.push(id);

    await db.query(
      `UPDATE activities SET ${updateFields.join(', ')} WHERE id = $${paramIndex}`,
      updateValues
    );

    // Fetch updated activity with organizer info
    const result = await db.query(
      `SELECT 
        a.*,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image
        ) as organizer
      FROM activities a
      JOIN profiles p ON a.organizer_id = p.id
      WHERE a.id = $1`,
      [id]
    );

    res.json({
      success: true,
      data: result.rows[0],
      message: "Activity updated successfully",
    });
  } catch (error) {
    console.error("Update activity error:", error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({
        success: false,
        error: "Invalid update data",
        details: error.errors,
      });
    }
    res.status(500).json({
      success: false,
      error: "Failed to update activity",
    });
  }
};

// DELETE /api/activities/:id - Cancel activity
export const handleDeleteActivity = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Check if activity exists and user has permission
    const activityResult = await db.query(
      `SELECT * FROM activities WHERE id = $1`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: "Activity not found",
      });
    }

    const activity = activityResult.rows[0];

    // Check if user is the organizer or a club manager
    let hasPermission = activity.organizer_id === user.id;

    if (!hasPermission && activity.club_id) {
      const membershipResult = await db.query(
        `SELECT * FROM club_memberships 
         WHERE club_id = $1 AND user_id = $2 AND role = 'manager' AND status = 'approved'`,
        [activity.club_id, user.id]
      );

      hasPermission = membershipResult.rows && membershipResult.rows.length > 0;
    }

    if (!hasPermission) {
      return res.status(403).json({
        success: false,
        error: "You don't have permission to delete this activity",
      });
    }

    // Instead of deleting, mark as cancelled to preserve history
    await db.query(
      `UPDATE activities SET status = 'cancelled', updated_at = NOW() WHERE id = $1`,
      [id]
    );

    res.json({
      success: true,
      message: "Activity cancelled successfully",
    });
  } catch (error) {
    console.error("Delete activity error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to cancel activity",
    });
  }
};

// POST /api/activities/:id/request-join - Request to join an activity (with waitlist)
export const handleRequestJoinActivity = async (
  req: Request,
  res: Response,
) => {
  try {
    const { id } = req.params; // activity id
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res
        .status(401)
        .json({ success: false, error: "Authentication required" });
    }

    const { message } = JoinActivityRequestSchema.parse(req.body || {});

    // Fetch activity
    const activityResult = await db.query(
      `SELECT * FROM activities WHERE id = $1 AND status = 'upcoming'`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res
        .status(404)
        .json({ success: false, error: "Activity not found or not open" });
    }

    const activity = activityResult.rows[0];

    // Prevent duplicate requests
    const existingResult = await db.query(
      `SELECT * FROM activity_participants WHERE activity_id = $1 AND user_id = $2`,
      [id, user.id]
    );

    if (existingResult.rows && existingResult.rows.length > 0) {
      const existing = existingResult.rows[0];
      if (existing.status === "joined") {
        return res
          .status(400)
          .json({ success: false, error: "Already joined" });
      }
      if (existing.status === "pending") {
        return res
          .status(400)
          .json({ success: false, error: "Request already pending" });
      }
      if (existing.status === "waitlisted") {
        return res
          .status(400)
          .json({ success: false, error: "Already on waitlist" });
      }
    }

    // Count joined participants
    const countResult = await db.query(
      `SELECT COUNT(*) as count FROM activity_participants 
       WHERE activity_id = $1 AND status = 'joined'`,
      [id]
    );

    const joinedCount = parseInt(countResult.rows[0]?.count || '0');
    const isFull = activity.max_participants && joinedCount >= activity.max_participants;
    const status = isFull ? "waitlisted" : "pending";

    // Insert join request
    const requestId = crypto.randomUUID();
    const insertResult = await db.query(
      `INSERT INTO activity_participants (id, activity_id, user_id, status, joined_at)
       VALUES ($1, $2, $3, $4, NOW())
       RETURNING *`,
      [requestId, id, user.id, status]
    );

    // Notify organizer
    try {
      await createNotification(
        activity.organizer_id,
        "activity_join_request",
        "New join request",
        "A user requested to join your activity",
        { activity_id: id, requester_id: user.id, status },
      );
    } catch (e) {
      console.warn("Notification error (join request):", e);
    }

    return res.status(201).json({ 
      success: true, 
      data: insertResult.rows[0] 
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return res
        .status(400)
        .json({
          success: false,
          error: "Invalid request data",
          details: error.errors,
        });
    }
    console.error("Request-join error:", error);
    res.status(500).json({ success: false, error: "Failed to request join" });
  }
};

// POST /api/activities/:id/join - Join an activity
export const handleJoinActivity = async (req: Request, res: Response) => {
  try {
    const { id } = req.params; // activity id
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Check if activity exists
    const activityResult = await db.query(
      `SELECT * FROM activities WHERE id = $1 AND status = 'upcoming'`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res.status(404).json({
        success: false,
        error: "Activity not found or not available for joining",
      });
    }

    const activity = activityResult.rows[0];

    // If activity is club-only, ensure requester is an approved member
    if (activity.club_id) {
      const membershipResult = await db.query(
        `SELECT * FROM club_memberships 
         WHERE club_id = $1 AND user_id = $2 AND status = 'approved'`,
        [activity.club_id, user.id]
      );
      
      if (!membershipResult.rows || membershipResult.rows.length === 0) {
        return res.status(403).json({
          success: false,
          error: "You must be a member of this club to join its activities",
        });
      }
    }

    // Get current participant count
    const countResult = await db.query(
      `SELECT COUNT(*) as count FROM activity_participants 
       WHERE activity_id = $1 AND status = 'joined'`,
      [id]
    );
    const currentCount = parseInt(countResult.rows[0]?.count || '0');

    // Check if user already joined
    const existingResult = await db.query(
      `SELECT * FROM activity_participants WHERE activity_id = $1 AND user_id = $2`,
      [id, user.id]
    );

    if (existingResult.rows && existingResult.rows.length > 0) {
      const existingParticipation = existingResult.rows[0];
      
      if (existingParticipation.status === "joined") {
        return res.status(400).json({
          success: false,
          error: "You are already a participant in this activity",
        });
      } else if (existingParticipation.status === "left") {
        // User previously left, allow them to rejoin
        await db.query(
          `UPDATE activity_participants 
           SET status = 'joined', joined_at = NOW() 
           WHERE activity_id = $1 AND user_id = $2`,
          [id, user.id]
        );

        return res.json({
          success: true,
          message: "Successfully rejoined activity",
        });
      }
    }

    // Check if activity is full
    if (activity.max_participants && currentCount >= activity.max_participants) {
      return res.status(400).json({
        success: false,
        error: "Activity is full",
      });
    }

    // Check if activity date has passed
    const activityDateTime = new Date(activity.date_time);
    if (activityDateTime <= new Date()) {
      return res.status(400).json({
        success: false,
        error: "Cannot join past activities",
      });
    }

    // Add user to activity
    const participantId = crypto.randomUUID();
    await db.query(
      `INSERT INTO activity_participants (id, activity_id, user_id, status, joined_at)
       VALUES ($1, $2, $3, 'joined', NOW())`,
      [participantId, id, user.id]
    );

    // Create notification for organizer (if different from user)
    if (activity.organizer_id !== user.id) {
      try {
        await createNotification(
          activity.organizer_id,
          "activity_joined",
          "New participant joined your activity",
          `Someone joined "${activity.title}"`,
          {
            activity_id: id,
            participant_id: user.id,
            activity_title: activity.title,
          },
        );
      } catch (e) {
        console.warn("Notification error:", e);
      }
    }

    res.json({
      success: true,
      message: "Successfully joined activity",
    });
  } catch (error) {
    console.error("Join activity error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to join activity",
    });
  }
};

// DELETE /api/activities/:id/leave - Leave an activity
export const handleApproveActivityRequest = async (
  req: Request,
  res: Response,
) => {
  try {
    const { id, requestId } = req.params;
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res
        .status(401)
        .json({ success: false, error: "Authentication required" });
    }

    // Verify organizer owns activity
    const activityResult = await db.query(
      `SELECT * FROM activities WHERE id = $1`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res
        .status(404)
        .json({ success: false, error: "Activity not found" });
    }

    const activity = activityResult.rows[0];

    if (activity.organizer_id !== user.id) {
      return res
        .status(403)
        .json({ success: false, error: "Only the organizer can approve" });
    }

    // Check capacity
    const countResult = await db.query(
      `SELECT COUNT(*) as count FROM activity_participants 
       WHERE activity_id = $1 AND status = 'joined'`,
      [id]
    );

    const joinedCount = parseInt(countResult.rows[0]?.count || '0');
    const isFull = activity.max_participants && joinedCount >= activity.max_participants;
    
    if (isFull) {
      return res
        .status(400)
        .json({ success: false, error: "Activity is full" });
    }

    // Update request status
    const updateResult = await db.query(
      `UPDATE activity_participants 
       SET status = 'joined', joined_at = NOW() 
       WHERE id = $1 AND activity_id = $2
       RETURNING *`,
      [requestId, id]
    );

    if (!updateResult.rows || updateResult.rows.length === 0) {
      return res
        .status(404)
        .json({ success: false, error: "Request not found" });
    }

    const updated = updateResult.rows[0];

    // Notify user
    try {
      await createNotification(
        updated.user_id,
        "activity_request_approved",
        "Request approved",
        "Your request was approved",
        { activity_id: id },
      );
    } catch (e) {
      console.warn("Notification error:", e);
    }

    return res.json({
      success: true,
      data: updated,
      message: "Request approved",
    });
  } catch (error) {
    console.error("Approve request error:", error);
    res
      .status(500)
      .json({ success: false, error: "Failed to approve request" });
  }
};

export const handleDenyActivityRequest = async (
  req: Request,
  res: Response,
) => {
  try {
    const { id, requestId } = req.params;
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res
        .status(401)
        .json({ success: false, error: "Authentication required" });
    }

    // Verify organizer
    const activityResult = await db.query(
      `SELECT * FROM activities WHERE id = $1`,
      [id]
    );

    if (!activityResult.rows || activityResult.rows.length === 0) {
      return res
        .status(404)
        .json({ success: false, error: "Activity not found" });
    }

    const activity = activityResult.rows[0];

    if (activity.organizer_id !== user.id) {
      return res
        .status(403)
        .json({ success: false, error: "Only the organizer can deny" });
    }

    await db.query(
      `UPDATE activity_participants 
       SET status = 'denied' 
       WHERE id = $1 AND activity_id = $2`,
      [requestId, id]
    );

    return res.json({ success: true, message: "Request denied" });
  } catch (error) {
    console.error("Deny request error:", error);
    res.status(500).json({ success: false, error: "Failed to deny request" });
  }
};

export const handleLeaveActivity = async (req: Request, res: Response) => {
  try {
    const { id } = req.params; // activity id
    const user = await getAuthenticatedUser(req);

    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    // Check if user is actually a participant
    const participationResult = await db.query(
      `SELECT * FROM activity_participants 
       WHERE activity_id = $1 AND user_id = $2 AND status = 'joined'`,
      [id, user.id]
    );

    if (!participationResult.rows || participationResult.rows.length === 0) {
      return res.status(400).json({
        success: false,
        error: "You are not a participant in this activity",
      });
    }

    // Update status to 'left' instead of deleting
    await db.query(
      `UPDATE activity_participants 
       SET status = 'left' 
       WHERE activity_id = $1 AND user_id = $2`,
      [id, user.id]
    );

    res.json({
      success: true,
      message: "Successfully left activity",
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to leave activity",
    });
  }
};

// GET /api/activities/:id/participants - Get participant list
// GET /api/activities/user/history - Get user's past activities
export const handleGetUserActivityHistory = async (
  req: Request,
  res: Response,
) => {
  try {
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({
        success: false,
        error: "Authentication required",
      });
    }

    const { status = "completed", limit = 20, offset = 0 } = req.query;

    // Use raw SQL for complex query
    const result = await db.query(
      `SELECT 
        a.id,
        a.title,
        a.description,
        a.activity_type,
        a.date_time,
        a.location,
        p.full_name as organizer_name,
        ap.status as participation_status,
        COALESCE(AVG(ar.rating), 0) as user_rating,
        COUNT(ar.id) as review_count
      FROM activity_participants ap
      JOIN activities a ON ap.activity_id = a.id
      JOIN profiles p ON a.organizer_id = p.id
      LEFT JOIN activity_reviews ar ON a.id = ar.activity_id
      WHERE ap.user_id = $1 AND ap.status = $2
      GROUP BY a.id, a.title, a.description, a.activity_type, a.date_time, a.location, p.full_name, ap.status
      ORDER BY a.date_time DESC
      LIMIT $3 OFFSET $4`,
      [user.id, status, Number(limit), Number(offset)]
    );

    res.json({
      success: true,
      data: result.rows || [],
      pagination: { 
        total: result.rows?.length || 0, 
        limit: Number(limit), 
        offset: Number(offset) 
      },
    });
  } catch (error) {
    console.error("Get user activity history error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch activity history",
    });
  }
};

export const handleGetParticipants = async (req: Request, res: Response) => {
  try {
    const { id } = req.params; // activity id

    // Use raw SQL for JOIN query
    const result = await db.query(
      `SELECT 
        ap.id,
        ap.user_id,
        ap.activity_id,
        ap.joined_at,
        ap.status,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image,
          'email', p.email
        ) as user
      FROM activity_participants ap
      JOIN profiles p ON ap.user_id = p.id
      WHERE ap.activity_id = $1 AND ap.status = 'joined'
      ORDER BY ap.joined_at ASC`,
      [id]
    );

    res.json({
      success: true,
      data: result.rows || [],
    });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({
      success: false,
      error: "Failed to fetch participants",
    });
  }
};
