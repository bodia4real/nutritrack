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
      const profile = await prisma.userProfile.findUnique({
        where: { user_id: req.user!.id },
      });
      if (!profile) {
        throw new AppError(404, 'Profile not found');
      }

      const targets = await prisma.userTargets.findUnique({
        where: { user_id: req.user!.id },
      });

      res.json({ profile, targets });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/profile',
  authMiddleware,
  validate({ body: profileSchema.partial() }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const profile = await prisma.userProfile.update({
        where: { user_id: req.user!.id },
        data: req.body,
      });

      const existingTargets = await prisma.userTargets.findUnique({
        where: { user_id: req.user!.id },
      });

      let targets = existingTargets;
      if (existingTargets?.is_auto_calculated) {
        const computed = calculateTargets({
          age: profile.age,
          weight_kg: Number(profile.weight_kg),
          height_cm: Number(profile.height_cm),
          activity_level: profile.activity_level as 'sedentary' | 'lightly_active' | 'moderately_active' | 'very_active',
          goal: profile.goal as 'lose_weight' | 'build_muscle',
          gender: (profile.gender as 'male' | 'female') ?? undefined,
        });

        targets = await prisma.userTargets.update({
          where: { user_id: req.user!.id },
          data: computed,
        });
      }

      res.json({ profile, targets });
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

      res.json(targets);
    } catch (err) {
      next(err);
    }
  },
);

export default router;
