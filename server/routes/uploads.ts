import express from "express";
import multer from "multer";
import path from "path";
import crypto from "crypto";
import fs from "fs";
import { z } from "zod";
import { getUserFromToken } from "../lib/auth";
import { from } from "../lib/db-helpers";
import { db } from "../lib/postgres";

const router = express.Router();

// Create uploads directory if it doesn't exist
const UPLOADS_DIR = path.join(process.cwd(), 'uploads');
const PROFILE_IMAGES_DIR = path.join(UPLOADS_DIR, 'profile-images');
const CLUB_IMAGES_DIR = path.join(UPLOADS_DIR, 'club-images');
const ACTIVITY_IMAGES_DIR = path.join(UPLOADS_DIR, 'activity-images');

// Ensure directories exist
[UPLOADS_DIR, PROFILE_IMAGES_DIR, CLUB_IMAGES_DIR, ACTIVITY_IMAGES_DIR].forEach(dir => {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
});

// Configure multer for file uploads
const storage = multer.memoryStorage();
const upload = multer({
  storage,
  limits: {
    fileSize: 10 * 1024 * 1024, // 10MB limit
  },
  fileFilter: (req, file, cb) => {
    // Allow only image files
    const allowedMimes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'];
    if (allowedMimes.includes(file.mimetype)) {
      cb(null, true);
    } else {
      cb(new Error('Only image files are allowed'));
    }
  },
});

// Helper function to get authenticated user
async function getAuthenticatedUser(req: express.Request) {
  const authHeader = req.headers.authorization;
  if (!authHeader) {
    return null;
  }
  return await getUserFromToken(authHeader);
}

// Validation schemas
const uploadProfileImageSchema = z.object({
  userId: z.string().optional(),
});

const uploadClubImageSchema = z.object({
  clubId: z.string(),
});

const uploadActivityImageSchema = z.object({
  activityId: z.string(),
});

// POST /api/uploads/profile-image - Upload profile image
router.post('/profile-image', upload.single('image'), async (req, res) => {
  try {
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ success: false, message: 'Unauthorized' });
    }

    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No image file provided' });
    }

    const { userId } = uploadProfileImageSchema.parse(req.body);
    const targetUserId = userId || user.id;

    // Only allow users to upload their own profile image
    if (user.id !== targetUserId) {
      return res.status(403).json({ success: false, message: 'Cannot upload image for another user' });
    }

    // Generate unique filename
    const fileExtension = path.extname(req.file.originalname);
    const fileName = `${targetUserId}-${crypto.randomUUID()}${fileExtension}`;
    const filePath = path.join(PROFILE_IMAGES_DIR, fileName);

    // Save file to disk
    fs.writeFileSync(filePath, req.file.buffer);

    // Generate public URL (relative to server)
    const publicUrl = `/uploads/profile-images/${fileName}`;

    // Update user profile with new image URL
    await db.query(
      `UPDATE profiles SET profile_image = $1 WHERE id = $2`,
      [publicUrl, targetUserId]
    );

    res.json({ 
      success: true, 
      data: { url: publicUrl },
      message: 'Profile image uploaded successfully'
    });

  } catch (error) {
    console.error('Upload profile image error:', error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({ success: false, message: 'Invalid request data', errors: error.errors });
    }
    res.status(500).json({ success: false, message: 'Internal server error' });
  }
});

// POST /api/uploads/club-image - Upload club image
router.post('/club-image', upload.single('image'), async (req, res) => {
  try {
    console.log('Club image upload request received');
    console.log('Auth header present:', !!req.headers.authorization);
    console.log('Request body:', req.body);

    const user = await getAuthenticatedUser(req);
    console.log('Authenticated user:', user?.id);

    if (!user) {
      console.log('No authenticated user found');
      return res.status(401).json({ success: false, message: 'Unauthorized' });
    }

    if (!req.file) {
      console.log('No file in request');
      return res.status(400).json({ success: false, message: 'No image file provided' });
    }

    console.log('File received:', {
      name: req.file.originalname,
      size: req.file.size,
      type: req.file.mimetype
    });

    const { clubId } = uploadClubImageSchema.parse(req.body);

    // Check if user is club manager
    const membershipResult = await db.query(
      `SELECT role, status FROM club_memberships 
       WHERE club_id = $1 AND user_id = $2`,
      [clubId, user.id]
    );

    const membership = membershipResult.rows[0];
    if (!membership || membership.role !== 'manager' || membership.status !== 'approved') {
      return res.status(403).json({ success: false, message: 'Only club managers can upload club images' });
    }

    // Generate unique filename
    const fileExtension = path.extname(req.file.originalname);
    const fileName = `${clubId}-${crypto.randomUUID()}${fileExtension}`;
    const filePath = path.join(CLUB_IMAGES_DIR, fileName);

    // Save file to disk
    fs.writeFileSync(filePath, req.file.buffer);

    // Generate public URL (relative to server)
    const publicUrl = `/uploads/club-images/${fileName}`;

    // Update club with new image URL
    await db.query(
      `UPDATE clubs SET profile_image = $1 WHERE id = $2`,
      [publicUrl, clubId]
    );

    res.json({ 
      success: true, 
      data: { url: publicUrl },
      message: 'Club image uploaded successfully'
    });

  } catch (error) {
    console.error('Upload club image error:', error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({ success: false, message: 'Invalid request data', errors: error.errors });
    }
    res.status(500).json({ success: false, message: 'Internal server error' });
  }
});

// POST /api/uploads/activity-image - Upload activity image
router.post('/activity-image', upload.single('image'), async (req, res) => {
  try {
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ success: false, message: 'Unauthorized' });
    }

    if (!req.file) {
      return res.status(400).json({ success: false, message: 'No image file provided' });
    }

    const { activityId } = uploadActivityImageSchema.parse(req.body);

    // Check if user is activity organizer
    const activityResult = await db.query(
      `SELECT organizer_id FROM activities WHERE id = $1`,
      [activityId]
    );

    const activity = activityResult.rows[0];
    if (!activity || activity.organizer_id !== user.id) {
      return res.status(403).json({ success: false, message: 'Only activity organizers can upload activity images' });
    }

    // Generate unique filename
    const fileExtension = path.extname(req.file.originalname);
    const fileName = `${activityId}-${crypto.randomUUID()}${fileExtension}`;
    const filePath = path.join(ACTIVITY_IMAGES_DIR, fileName);

    // Save file to disk
    fs.writeFileSync(filePath, req.file.buffer);

    // Generate public URL (relative to server)
    const publicUrl = `/uploads/activity-images/${fileName}`;

    res.json({ 
      success: true, 
      data: { url: publicUrl },
      message: 'Activity image uploaded successfully'
    });

  } catch (error) {
    console.error('Upload activity image error:', error);
    if (error instanceof z.ZodError) {
      return res.status(400).json({ success: false, message: 'Invalid request data', errors: error.errors });
    }
    res.status(500).json({ success: false, message: 'Internal server error' });
  }
});

// DELETE /api/uploads/profile-image - Delete profile image
router.delete('/profile-image', async (req, res) => {
  try {
    const user = await getAuthenticatedUser(req);
    if (!user) {
      return res.status(401).json({ success: false, message: 'Unauthorized' });
    }

    // Get current profile image
    const profileResult = await db.query(
      `SELECT profile_image FROM profiles WHERE id = $1`,
      [user.id]
    );

    const profile = profileResult.rows[0];
    if (!profile?.profile_image) {
      return res.status(404).json({ success: false, message: 'No profile image to delete' });
    }

    // Extract filename from URL and delete file if it's a local file
    if (profile.profile_image.startsWith('/uploads/')) {
      const filePath = path.join(process.cwd(), profile.profile_image);
      if (fs.existsSync(filePath)) {
        fs.unlinkSync(filePath);
      }
    }

    // Update profile to remove image URL
    await db.query(
      `UPDATE profiles SET profile_image = NULL WHERE id = $1`,
      [user.id]
    );

    res.json({ 
      success: true,
      message: 'Profile image deleted successfully'
    });

  } catch (error) {
    console.error('Delete profile image error:', error);
    res.status(500).json({ success: false, message: 'Internal server error' });
  }
});

export default router;
