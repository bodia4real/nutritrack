import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { calculateTargets } from '../services/nutrition.service';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const profileSchema = z.object({
  age: z.number().int().min(13).max(100),
  weight_kg: z.number().min(30).max(300),
  height_cm: z.number().min(100).max(250),
  activity_level: z.enum([
    'sedentary',
    'lightly_active',
    'moderately_active',
    'very_active',
  ]),
  goal: z.enum(['lose_weight', 'build_muscle']),
  gender: z.enum(['male', 'female']).optional(),
  dietary_preferences: z.array(z.string()).default([]),
});

const targetsSchema = z.object({
  daily_calories: z.number().int().positive().optional(),
  protein_g: z.number().int().positive().optional(),
  carbs_g: z.number().int().positive().optional(),
  fat_g: z.number().int().positive().optional(),
  mode: z.enum(['auto', 'manual']),
});

router.post(
  '/onboarding',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { goal, age, weight, height, activity_level, dietary_preferences, targets } = req.body;

      await prisma.userProfile.upsert({
        where: { user_id: req.user!.id },
        create: {
          user_id: req.user!.id,
          age,
          weight_kg: weight,
          height_cm: height,
          activity_level: activity_level || 'moderately_active',
          goal: goal || 'lose_weight',
          dietary_preferences: dietary_preferences || [],
        },
        update: {
          age,
          weight_kg: weight,
          height_cm: height,
          activity_level: activity_level || 'moderately_active',
          goal: goal || 'lose_weight',
          dietary_preferences: dietary_preferences || [],
        },
      });

      await prisma.userTargets.upsert({
        where: { user_id: req.user!.id },
        create: {
          user_id: req.user!.id,
          daily_calories: targets?.calories || 2000,
          protein_g: targets?.protein || 150,
          carbs_g: targets?.carbs || 200,
          fat_g: targets?.fat || 67,
          is_auto_calculated: false,
        },
        update: {
          daily_calories: targets?.calories || 2000,
          protein_g: targets?.protein || 150,
          carbs_g: targets?.carbs || 200,
          fat_g: targets?.fat || 67,
        },
      });

      const user = await prisma.user.update({
        where: { id: req.user!.id },
        data: { onboarding_complete: true },
      });

      res.json({
        success: true,
        data: {
          id: user.id,
          email: user.email,
          name: user.name || '',
          onboardingComplete: true,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/profile',
  authMiddleware,
  validate({ body: profileSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const existing = await prisma.userProfile.findUnique({
        where: { user_id: req.user!.id },
      });
      if (existing) {
        throw new AppError(409, 'Profile already exists');
      }

      const profile = await prisma.userProfile.create({
        data: {
          user_id: req.user!.id,
          ...req.body,
        },
      });

      res.status(201).json(profile);
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/profile',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const user = await prisma.user.findUnique({ where: { id: req.user!.id } });
      const profile = await prisma.userProfile.findUnique({
        where: { user_id: req.user!.id },
      });

      if (!profile) {
        return res.json({
          success: true,
          data: { name: user?.name || '', age: 0, weight: 0, height: 0, activityLevel: 'moderately_active', goal: 'lose_weight', gender: null, dietaryPreferences: [] },
        });
      }

      res.json({
        success: true,
        data: {
          name: user?.name || '',
          age: profile.age,
          weight: Number(profile.weight_kg),
          height: Number(profile.height_cm),
          activityLevel: profile.activity_level,
          goal: profile.goal,
          gender: profile.gender,
          dietaryPreferences: profile.dietary_preferences || [],
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/profile',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { name, age, weight, height, activityLevel, goal, gender, dietaryPreferences } = req.body;

      if (name !== undefined) {
        await prisma.user.update({ where: { id: req.user!.id }, data: { name } });
      }

      const profileData: any = {};
      if (age !== undefined) profileData.age = age;
      if (weight !== undefined) profileData.weight_kg = weight;
      if (height !== undefined) profileData.height_cm = height;
      if (activityLevel !== undefined) profileData.activity_level = activityLevel;
      if (goal !== undefined) profileData.goal = goal;
      if (gender !== undefined) profileData.gender = gender;
      if (dietaryPreferences !== undefined) profileData.dietary_preferences = dietaryPreferences;

      const profile = await prisma.userProfile.upsert({
        where: { user_id: req.user!.id },
        create: {
          user_id: req.user!.id,
          age: age || 25,
          weight_kg: weight || 70,
          height_cm: height || 170,
          activity_level: activityLevel || 'moderately_active',
          goal: goal || 'lose_weight',
          dietary_preferences: dietaryPreferences || [],
          ...profileData,
        },
        update: profileData,
      });

      const user = await prisma.user.findUnique({ where: { id: req.user!.id } });

      res.json({
        success: true,
        data: {
          name: user?.name || '',
          age: profile.age,
          weight: Number(profile.weight_kg),
          height: Number(profile.height_cm),
          activityLevel: profile.activity_level,
          goal: profile.goal,
          gender: profile.gender,
          dietaryPreferences: profile.dietary_preferences || [],
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/targets',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const targets = await prisma.userTargets.findUnique({
        where: { user_id: req.user!.id },
      });

      if (!targets) {
        return res.json({
          success: true,
          data: { calories: 2000, protein: 150, carbs: 200, fat: 67 },
        });
      }

      res.json({
        success: true,
        data: {
          calories: targets.daily_calories,
          protein: targets.protein_g,
          carbs: targets.carbs_g,
          fat: targets.fat_g,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/targets',
  authMiddleware,
  validate({ body: targetsSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { mode, ...manualTargets } = req.body;
      let data;

      if (mode === 'auto') {
        const profile = await prisma.userProfile.findUnique({
          where: { user_id: req.user!.id },
        });
        if (!profile) {
          throw new AppError(404, 'Profile required for auto calculation');
        }

        const computed = calculateTargets({
          age: profile.age,
          weight_kg: Number(profile.weight_kg),
          height_cm: Number(profile.height_cm),
          activity_level: profile.activity_level as 'sedentary' | 'lightly_active' | 'moderately_active' | 'very_active',
          goal: profile.goal as 'lose_weight' | 'build_muscle',
          gender: (profile.gender as 'male' | 'female') ?? undefined,
        });

        data = { ...computed, is_auto_calculated: true };
      } else {
        data = {
          daily_calories: manualTargets.daily_calories!,
          protein_g: manualTargets.protein_g!,
          carbs_g: manualTargets.carbs_g!,
          fat_g: manualTargets.fat_g!,
          is_auto_calculated: false,
        };
      }

      const targets = await prisma.userTargets.upsert({
        where: { user_id: req.user!.id },
        create: { user_id: req.user!.id, ...data },
        update: data,
      });

      res.json({
        success: true,
        data: {
          calories: targets.daily_calories,
          protein: targets.protein_g,
          carbs: targets.carbs_g,
          fat: targets.fat_g,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/targets',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { calories, protein, carbs, fat } = req.body;

      const targets = await prisma.userTargets.upsert({
        where: { user_id: req.user!.id },
        create: {
          user_id: req.user!.id,
          daily_calories: calories || 2000,
          protein_g: protein || 150,
          carbs_g: carbs || 200,
          fat_g: fat || 67,
          is_auto_calculated: false,
        },
        update: {
          daily_calories: calories,
          protein_g: protein,
          carbs_g: carbs,
          fat_g: fat,
          is_auto_calculated: false,
        },
      });

      res.json({
        success: true,
        data: {
          calories: targets.daily_calories,
          protein: targets.protein_g,
          carbs: targets.carbs_g,
          fat: targets.fat_g,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

export default router;
