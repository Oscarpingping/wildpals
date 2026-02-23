import { Request, Response } from "express";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";
import { z } from "zod";

// Validation schemas
const GetClubMessagesSchema = z.object({
  club_id: z.string(),
  limit: z
    .string()
    .optional()
    .transform((val) => (val ? parseInt(val) : 50)),
  offset: z
    .string()
    .optional()
    .transform((val) => (val ? parseInt(val) : 0)),
});

const SendClubMessageSchema = z.object({
  club_id: z.string(),
  message: z.string().min(1).max(1000),
});

const GetDirectMessagesSchema = z.object({
  other_user_id: z.string(),
  limit: z
    .string()
    .optional()
    .transform((val) => (val ? parseInt(val) : 50)),
  offset: z
    .string()
    .optional()
    .transform((val) => (val ? parseInt(val) : 0)),
});

const SendDirectMessageSchema = z.object({
  receiver_id: z.string(),
  message: z.string().min(1).max(1000),
});

const MarkMessagesReadSchema = z.object({
  sender_id: z.string(),
});

// Helper function to get authenticated user
async function getAuthenticatedUser(req: Request) {
  const authHeader = req.headers.authorization;
  if (!authHeader) {
    return null;
  }

  return await getUserFromToken(authHeader);
}

// Get club chat messages
export async function handleGetClubMessages(req: Request, res: Response) {
  try {
    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { club_id, limit, offset } = GetClubMessagesSchema.parse({
      club_id: req.params.club_id,
      ...req.query,
    });

    // Verify user is member of the club
    const { data: membership } = await from("club_memberships")
      .select("*")
      .eq("club_id", club_id)
      .eq("user_id", user.id)
      .eq("status", "approved")
      .execute();

    if (!membership || membership.length === 0) {
      return res
        .status(403)
        .json({ error: "Access denied: Not a member of this club" });
    }

    // Get messages with user info using native SQL
    const result = await db.query(
      `SELECT 
        cm.id,
        cm.message,
        cm.created_at,
        cm.user_id,
        json_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'profile_image', p.profile_image
        ) as profiles
      FROM chat_messages cm
      LEFT JOIN profiles p ON cm.user_id = p.id
      WHERE cm.club_id = $1
      ORDER BY cm.created_at ASC
      LIMIT $2 OFFSET $3`,
      [club_id, limit, offset]
    );

    res.json({
      success: true,
      data: result.rows.map((msg) => ({
        id: msg.id,
        user_id: msg.user_id,
        user_name: msg.profiles?.full_name || "Unknown User",
        user_avatar: msg.profiles?.profile_image,
        message: msg.message,
        created_at: msg.created_at,
        is_system: false,
      })),
    });
  } catch (error) {
    console.error("Error in handleGetClubMessages:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}

// Get direct messages between two users
export async function handleGetDirectMessages(req: Request, res: Response) {
  try {
    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { other_user_id, limit, offset } = GetDirectMessagesSchema.parse({
      other_user_id: req.params.other_user_id,
      ...req.query,
    });

    // Get messages between the two users using native SQL
    const result = await db.query(
      `SELECT 
        dm.id,
        dm.message,
        dm.created_at,
        dm.read_at,
        dm.sender_id,
        dm.receiver_id,
        json_build_object(
          'id', sender.id,
          'full_name', sender.full_name,
          'profile_image', sender.profile_image
        ) as sender,
        json_build_object(
          'id', receiver.id,
          'full_name', receiver.full_name,
          'profile_image', receiver.profile_image
        ) as receiver
      FROM direct_messages dm
      LEFT JOIN profiles sender ON dm.sender_id = sender.id
      LEFT JOIN profiles receiver ON dm.receiver_id = receiver.id
      WHERE (dm.sender_id = $1 AND dm.receiver_id = $2)
         OR (dm.sender_id = $2 AND dm.receiver_id = $1)
      ORDER BY dm.created_at ASC
      LIMIT $3 OFFSET $4`,
      [user.id, other_user_id, limit, offset]
    );

    res.json({
      success: true,
      data: result.rows.map((msg) => ({
        id: msg.id,
        sender_id: msg.sender_id,
        receiver_id: msg.receiver_id,
        sender_name: msg.sender?.full_name || "Unknown User",
        sender_avatar: msg.sender?.profile_image,
        receiver_name: msg.receiver?.full_name || "Unknown User",
        receiver_avatar: msg.receiver?.profile_image,
        message: msg.message,
        created_at: msg.created_at,
        read_at: msg.read_at,
        is_sent_by_me: msg.sender_id === user.id,
      })),
    });
  } catch (error) {
    console.error("Error in handleGetDirectMessages:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}

// Send club message (HTTP endpoint, real-time handled by Socket.IO)
export async function handleSendClubMessage(req: Request, res: Response) {
  try {
    console.log("=== SEND CLUB MESSAGE REQUEST ===");
    console.log("Club ID:", req.params.club_id);
    console.log("Message:", req.body.message);

    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { club_id, message } = SendClubMessageSchema.parse({
      club_id: req.params.club_id,
      ...req.body,
    });

    // Verify user is member of the club
    const { data: membership } = await from("club_memberships")
      .select("*")
      .eq("club_id", club_id)
      .eq("user_id", user.id)
      .eq("status", "approved")
      .execute();

    if (!membership || membership.length === 0) {
      return res
        .status(403)
        .json({ error: "Access denied: Not a member of this club" });
    }

    // Save message to database
    const result = await db.query(
      `INSERT INTO chat_messages (club_id, user_id, message, created_at)
       VALUES ($1, $2, $3, $4)
       RETURNING id, message, created_at, user_id`,
      [club_id, user.id, message, new Date().toISOString()]
    );

    const newMessage = result.rows[0];

    // Get user profile info
    const profileResult = await db.query(
      `SELECT id, full_name, profile_image FROM profiles WHERE id = $1`,
      [user.id]
    );

    const profile = profileResult.rows[0];

    res.json({
      success: true,
      data: {
        id: newMessage.id,
        user_id: newMessage.user_id,
        user_name: profile?.full_name || "Unknown User",
        user_avatar: profile?.profile_image,
        message: newMessage.message,
        created_at: newMessage.created_at,
        is_system: false,
      },
    });
  } catch (error) {
    console.error("Error in handleSendClubMessage:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}

// Send direct message (HTTP endpoint, real-time handled by Socket.IO)
export async function handleSendDirectMessage(req: Request, res: Response) {
  try {
    console.log("=== SEND DIRECT MESSAGE REQUEST ===");
    console.log("Receiver ID:", req.body.receiver_id);
    console.log("Message:", req.body.message);

    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { receiver_id, message } = SendDirectMessageSchema.parse(req.body);

    // Verify receiver exists
    const { data: receiver } = await from("profiles")
      .select("id, full_name")
      .eq("id", receiver_id)
      .execute();

    if (!receiver || receiver.length === 0) {
      return res.status(404).json({ error: "Receiver not found" });
    }

    // Save message to database
    const result = await db.query(
      `INSERT INTO direct_messages (sender_id, receiver_id, message, created_at)
       VALUES ($1, $2, $3, $4)
       RETURNING id, message, created_at, sender_id, receiver_id`,
      [user.id, receiver_id, message, new Date().toISOString()]
    );

    const newMessage = result.rows[0];

    // Get sender and receiver profile info
    const profilesResult = await db.query(
      `SELECT id, full_name, profile_image FROM profiles WHERE id = ANY($1)`,
      [[user.id, receiver_id]]
    );

    const sender = profilesResult.rows.find((p) => p.id === user.id);
    const receiverProfile = profilesResult.rows.find((p) => p.id === receiver_id);

    res.json({
      success: true,
      data: {
        id: newMessage.id,
        sender_id: newMessage.sender_id,
        receiver_id: newMessage.receiver_id,
        sender_name: sender?.full_name || "Unknown User",
        sender_avatar: sender?.profile_image,
        receiver_name: receiverProfile?.full_name || "Unknown User",
        receiver_avatar: receiverProfile?.profile_image,
        message: newMessage.message,
        created_at: newMessage.created_at,
        read_at: null,
        is_sent_by_me: true,
      },
    });
  } catch (error) {
    console.error("Error in handleSendDirectMessage:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}

// Mark direct messages as read
export async function handleMarkMessagesRead(req: Request, res: Response) {
  try {
    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { sender_id } = MarkMessagesReadSchema.parse(req.body);

    // Mark messages as read using native SQL
    await db.query(
      `UPDATE direct_messages 
       SET read_at = $1 
       WHERE sender_id = $2 
         AND receiver_id = $3 
         AND read_at IS NULL`,
      [new Date().toISOString(), sender_id, user.id]
    );

    res.json({ success: true });
  } catch (error) {
    console.error("Error in handleMarkMessagesRead:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}

// Get online users for a club (this would be enhanced with Socket.IO for real-time)
export async function handleGetClubOnlineUsers(req: Request, res: Response) {
  try {
    // Get user from Authorization header
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const club_id = req.params.club_id;

    // Get club members using native SQL
    const result = await db.query(
      `SELECT 
        p.id,
        p.full_name,
        p.profile_image
      FROM club_memberships cm
      JOIN profiles p ON cm.user_id = p.id
      WHERE cm.club_id = $1 
        AND cm.status = 'approved'`,
      [club_id]
    );

    // For now, simulate online status (in production, use Socket.IO connection tracking)
    const onlineUsers = result.rows.map((member) => ({
      id: member.id,
      name: member.full_name || "Unknown User",
      avatar: member.profile_image,
      is_online: Math.random() > 0.5, // Simulate online status
      last_seen: new Date().toISOString(),
    }));

    res.json({
      success: true,
      data: onlineUsers,
    });
  } catch (error) {
    console.error("Error in handleGetClubOnlineUsers:", error);
    res.status(400).json({ error: "Invalid request parameters" });
  }
}
