import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

// Club schema for validation
const ClubSchema = z.object({
  name: z.string().min(1),
  description: z.string().optional(),
  type: z.enum([
    "cycling",
    "climbing",
    "running",
    "hiking",
    "skiing",
    "surfing",
    "tennis",
    "general",
  ]),
  location: z.string().min(1),
  website: z.string().url().optional(),
  contact_email: z.string().email().optional(),
});

const JoinRequestSchema = z.object({
  message: z.string().optional(),
});

const UpdateRoleSchema = z.object({
  role: z.enum(["member", "manager"]),
});

export const handleGetClubs = async (req: Request, res: Response) => {
  try {
    const { userId } = req.query as { userId?: string };

    if (userId) {
      // Get user's clubs with JOIN
      const result = await db.query(
        `SELECT 
          cm.role,
          cm.status,
          c.*,
          cm.role as "userRole"
        FROM public.club_memberships cm
        JOIN public.clubs c ON c.id = cm.club_id
        WHERE cm.user_id = $1 AND cm.status = 'approved'
        ORDER BY c.name`,
        [userId]
      );

      return res.json(result.rows || []);
    }

    // Get all clubs
    const { data: clubs, error } = await from("clubs")
      .select("*")
      .orderBy("name")
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to fetch clubs" });
    }

    res.json(clubs || []);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch clubs" });
  }
};

export const handleGetClub = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;

    // Get club with members and pending requests using JOIN
    const result = await db.query(
      `SELECT 
        c.*,
        json_agg(
          CASE WHEN cm.status = 'approved' THEN
            json_build_object(
              'id', p.id,
              'name', p.full_name,
              'email', p.email,
              'role', cm.role
            )
          END
        ) FILTER (WHERE cm.status = 'approved') as members,
        json_agg(
          CASE WHEN cm.status = 'pending' THEN
            json_build_object(
              'id', cm.id,
              'userId', p.id,
              'userName', p.full_name,
              'userEmail', p.email,
              'message', cm.message,
              'requestedAt', cm.requested_at
            )
          END
        ) FILTER (WHERE cm.status = 'pending') as "pendingRequests"
      FROM public.clubs c
      LEFT JOIN public.club_memberships cm ON cm.club_id = c.id
      LEFT JOIN auth.users p ON p.id = cm.user_id
      WHERE c.id = $1
      GROUP BY c.id`,
      [id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Club not found" });
    }

    const club = result.rows[0];
    club.members = club.members || [];
    club.pendingRequests = club.pendingRequests || [];

    res.json(club);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch club" });
  }
};

export const handleUpdateClub = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Check if user is a manager
    const { data: membership, error: membershipError } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .eq("role", "manager")
      .eq("status", "approved")
      .execute();

    if (membershipError || !membership || membership.length === 0) {
      return res
        .status(403)
        .json({ error: "Only club managers can update club information" });
    }

    const validatedUpdates = ClubSchema.partial().parse(req.body);

    const { data: updatedClub, error } = await from("clubs")
      .update(validatedUpdates)
      .eq("id", id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to update club" });
    }

    res.json(updatedClub && updatedClub.length > 0 ? updatedClub[0] : {});
  } catch (error) {
    if (error instanceof z.ZodError) {
      res
        .status(400)
        .json({ error: "Invalid club data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to update club" });
    }
  }
};

export const handleJoinRequest = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const requestData = JoinRequestSchema.parse(req.body);

    // Check if club exists
    const { data: club, error: clubError } = await from("clubs")
      .select("id")
      .eq("id", id)
      .execute();

    if (clubError || !club || club.length === 0) {
      return res.status(404).json({ error: "Club not found" });
    }

    // Check for existing membership
    const { data: existingMembership } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .execute();

    if (existingMembership && existingMembership.length > 0) {
      const membership = existingMembership[0];
      if (membership.status === "approved") {
        return res
          .status(400)
          .json({ error: "You are already a member of this club" });
      } else if (membership.status === "pending") {
        return res
          .status(400)
          .json({ error: "You already have a pending request for this club" });
      }
    }

    // Create join request with user info
    const result = await db.query(
      `INSERT INTO public.club_memberships (club_id, user_id, message, status)
       VALUES ($1, $2, $3, 'pending')
       RETURNING 
         id,
         club_id,
         user_id,
         message,
         status,
         requested_at,
         (SELECT full_name FROM auth.users WHERE id = $2) as user_full_name,
         (SELECT email FROM auth.users WHERE id = $2) as user_email`,
      [id, user.id, requestData.message || null]
    );

    const newRequest = result.rows[0];

    res.status(201).json({
      id: newRequest.id,
      userId: newRequest.user_id,
      userName: newRequest.user_full_name,
      userEmail: newRequest.user_email,
      message: newRequest.message,
      requestedAt: newRequest.requested_at,
      status: newRequest.status,
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      res
        .status(400)
        .json({ error: "Invalid request data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to create join request" });
    }
  }
};

export const handleApproveRequest = async (req: Request, res: Response) => {
  try {
    const { id, requestId } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Check if user is a manager
    const { data: membership, error: membershipError } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .eq("role", "manager")
      .eq("status", "approved")
      .execute();

    if (membershipError || !membership || membership.length === 0) {
      return res
        .status(403)
        .json({ error: "Only club managers can approve requests" });
    }

    const { error } = await from("club_memberships")
      .update({
        status: "approved",
        approved_at: new Date().toISOString(),
      })
      .eq("id", requestId)
      .eq("club_id", id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to approve request" });
    }

    res.json({ message: "Request approved successfully" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to approve request" });
  }
};

export const handleDenyRequest = async (req: Request, res: Response) => {
  try {
    const { id, requestId } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Check if user is a manager
    const { data: membership, error: membershipError } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .eq("role", "manager")
      .eq("status", "approved")
      .execute();

    if (membershipError || !membership || membership.length === 0) {
      return res
        .status(403)
        .json({ error: "Only club managers can deny requests" });
    }

    const { error } = await from("club_memberships")
      .delete()
      .eq("id", requestId)
      .eq("club_id", id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to deny request" });
    }

    res.json({ message: "Request denied successfully" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to deny request" });
  }
};

export const handleCreateClub = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const validatedData = ClubSchema.parse(req.body);
    const clubId = validatedData.name
      .toLowerCase()
      .replace(/[^a-z0-9]/g, "-")
      .replace(/-+/g, "-");

    // Create club
    const { data: newClub, error: clubError } = await from("clubs")
      .insert({
        id: clubId,
        ...validatedData,
        created_by: user.id,
      })
      .execute();

    if (clubError) {
      if (clubError.message && clubError.message.includes("duplicate key")) {
        return res
          .status(400)
          .json({ error: "A club with this name already exists" });
      }
      console.error("Database error:", clubError);
      return res.status(500).json({ error: "Failed to create club" });
    }

    // Add creator as manager
    const { error: membershipError } = await from("club_memberships")
      .insert({
        club_id: clubId,
        user_id: user.id,
        role: "manager",
        status: "approved",
        approved_at: new Date().toISOString(),
      })
      .execute();

    if (membershipError) {
      console.error("Membership error:", membershipError);
    }

    res.status(201).json(newClub && newClub.length > 0 ? newClub[0] : { id: clubId, ...validatedData });
  } catch (error) {
    if (error instanceof z.ZodError) {
      res
        .status(400)
        .json({ error: "Invalid club data", details: error.errors });
    } else {
      console.error("Server error:", error);
      res.status(500).json({ error: "Failed to create club" });
    }
  }
};

export const handleGetUserClubMemberships = async (
  req: Request,
  res: Response,
) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { data, error } = await from("club_memberships")
      .select("*")
      .eq("user_id", user.id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to fetch memberships" });
    }

    res.json(data || []);
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to fetch memberships" });
  }
};

export const handleLeaveClub = async (req: Request, res: Response) => {
  try {
    const { id } = req.params;
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { error } = await from("club_memberships")
      .delete()
      .eq("club_id", id)
      .eq("user_id", user.id)
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to leave club" });
    }

    res.json({ message: "Left club successfully" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to leave club" });
  }
};

export const handleRemoveMember = async (req: Request, res: Response) => {
  try {
    const { id, userId } = req.params as { id: string; userId: string };
    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Check if user is a manager
    const { data: manager, error: managerError } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .eq("role", "manager")
      .eq("status", "approved")
      .execute();

    if (managerError || !manager || manager.length === 0) {
      return res
        .status(403)
        .json({ error: "Only club managers can remove members" });
    }

    const { error } = await from("club_memberships")
      .delete()
      .eq("club_id", id)
      .eq("user_id", userId)
      .eq("status", "approved")
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to remove member" });
    }

    res.json({ message: "Member removed" });
  } catch (error) {
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to remove member" });
  }
};

export const handleUpdateMemberRole = async (req: Request, res: Response) => {
  try {
    const { id, userId } = req.params as { id: string; userId: string };
    const { role } = UpdateRoleSchema.parse(req.body);

    const user = await getUserFromToken(req.headers.authorization || "");

    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    // Check if user is a manager
    const { data: manager, error: managerError } = await from("club_memberships")
      .select("*")
      .eq("club_id", id)
      .eq("user_id", user.id)
      .eq("role", "manager")
      .eq("status", "approved")
      .execute();

    if (managerError || !manager || manager.length === 0) {
      return res
        .status(403)
        .json({ error: "Only club managers can update roles" });
    }

    const { error } = await from("club_memberships")
      .update({ role })
      .eq("club_id", id)
      .eq("user_id", userId)
      .eq("status", "approved")
      .execute();

    if (error) {
      console.error("Database error:", error);
      return res.status(500).json({ error: "Failed to update role" });
    }

    res.json({ message: "Role updated" });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return res
        .status(400)
        .json({ error: "Invalid role", details: error.errors });
    }
    console.error("Server error:", error);
    res.status(500).json({ error: "Failed to update role" });
  }
};
