import { Request, Response } from "express";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

const MarkReadSchema = z.object({
  notification_id: z.string().uuid(),
});

const CreateNotificationSchema = z.object({
  user_id: z.string().uuid(),
  type: z.string(),
  title: z.string(),
  message: z.string(),
  data: z.any().optional(),
});

export const handleGetNotifications = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { data: notifications } = await from("notifications")
      .select("*")
      .eq("user_id", user.id)
      .order("created_at", "desc")
      .limit(50)
      .execute();

    res.json({ success: true, data: notifications || [] });

  } catch (error) {
    console.error("Error in handleGetNotifications:", error);
    res.status(500).json({ error: "Failed to fetch notifications" });
  }
};

export const handleMarkNotificationRead = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { notification_id } = MarkReadSchema.parse(req.body);

    await db.query(
      `UPDATE notifications 
       SET read_at = $1 
       WHERE id = $2 AND user_id = $3`,
      [new Date().toISOString(), notification_id, user.id]
    );

    res.json({ success: true });

  } catch (error) {
    console.error("Error in handleMarkNotificationRead:", error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({ error: "Invalid request data", details: error.errors });
    }
    res.status(500).json({ error: "Failed to mark notification as read" });
  }
};

export const handleMarkAllNotificationsRead = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    await db.query(
      `UPDATE notifications 
       SET read_at = $1 
       WHERE user_id = $2 AND read_at IS NULL`,
      [new Date().toISOString(), user.id]
    );

    res.json({ success: true });

  } catch (error) {
    console.error("Error in handleMarkAllNotificationsRead:", error);
    res.status(500).json({ error: "Failed to mark all notifications as read" });
  }
};

export const handleGetUnreadCount = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const result = await db.query(
      `SELECT COUNT(*) as count 
       FROM notifications 
       WHERE user_id = $1 AND read_at IS NULL`,
      [user.id]
    );

    const count = parseInt(result.rows[0]?.count || "0");

    res.json({ success: true, data: { count } });

  } catch (error) {
    console.error("Error in handleGetUnreadCount:", error);
    res.status(500).json({ error: "Failed to fetch unread count" });
  }
};

export const handleDeleteNotification = async (req: Request, res: Response) => {
  try {
    const user = await getUserFromToken(req.headers.authorization || "");
    if (!user) {
      return res.status(401).json({ error: "Authentication required" });
    }

    const { notification_id } = req.params;

    await db.query(
      `DELETE FROM notifications 
       WHERE id = $1 AND user_id = $2`,
      [notification_id, user.id]
    );

    res.json({ success: true });

  } catch (error) {
    console.error("Error in handleDeleteNotification:", error);
    res.status(500).json({ error: "Failed to delete notification" });
  }
};

export const handleCreateNotification = async (req: Request, res: Response) => {
  try {
    const { user_id, type, title, message, data } = CreateNotificationSchema.parse(req.body);

    await db.query(
      `INSERT INTO notifications (user_id, type, title, message, data, created_at)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [user_id, type, title, message, JSON.stringify(data), new Date().toISOString()]
    );

    res.json({ success: true });

  } catch (error) {
    console.error("Error in handleCreateNotification:", error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({ error: "Invalid request data", details: error.errors });
    }
    res.status(500).json({ error: "Failed to create notification" });
  }
};

// Helper function to create notifications (used by other routes)
export const createNotification = async (
  userId: string, 
  type: string, 
  title: string, 
  message: string, 
  data?: any
) => {
  try {
    await db.query(
      `INSERT INTO notifications (user_id, type, title, message, data, created_at)
       VALUES ($1, $2, $3, $4, $5, $6)`,
      [userId, type, title, message, JSON.stringify(data), new Date().toISOString()]
    );
  } catch (error) {
    console.error("Error creating notification:", error);
  }
};
