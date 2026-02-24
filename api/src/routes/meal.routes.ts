import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const logMealSchema = z.object({
  food_id: z.string().uuid(),
  meal_slot: z.enum(['breakfast', 'lunch', 'dinner', 'snack']),
  serving_size_label: z.string(),
  serving_size_grams: z.number().positive(),
  logged_at: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

const updateMealSchema = z.object({
  meal_slot: z.enum(['breakfast', 'lunch', 'dinner', 'snack']).optional(),
  serving_size_label: z.string().optional(),
  serving_size_grams: z.number().positive().optional(),
});

const dateQuerySchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

const summaryQuerySchema = z.object({
  from: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  to: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

router.post(
  '/',
  authMiddleware,
  validate({ body: logMealSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { food_id, meal_slot, serving_size_label, serving_size_grams, logged_at } = req.body;

      const food = await prisma.food.findUnique({ where: { id: food_id } });
      if (!food) {
        throw new AppError(404, 'Food not found');
      }

      const factor = serving_size_grams / 100;
      const calories = Number(food.calories_per_100g) * factor;
      const protein_g = Number(food.protein_per_100g) * factor;
      const carbs_g = Number(food.carbs_per_100g) * factor;
      const fat_g = Number(food.fat_per_100g) * factor;

      const mealLog = await prisma.mealLog.create({
        data: {
          user_id: req.user!.id,
          food_id,
          meal_slot,
          serving_size_label,
          serving_size_grams,
          calories,
          protein_g,
          carbs_g,
          fat_g,
          logged_at: new Date(logged_at),
        },
        include: { food: true },
      });

      // Update coach trigger timestamp
      await prisma.user.update({
        where: { id: req.user!.id },
        data: { last_meal_logged_at: new Date() },
      });

      res.status(201).json(mealLog);
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/',
  authMiddleware,
  validate({ query: dateQuerySchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const date = new Date(req.query.date as string);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: date,
        },
        include: { food: true },
        orderBy: { created_at: 'asc' },
      });

      const grouped: Record<string, typeof logs> = {
        breakfast: [],
        lunch: [],
        dinner: [],
        snack: [],
      };

      let total_calories = 0,
        total_protein = 0,
        total_carbs = 0,
        total_fat = 0;

      for (const log of logs) {
        grouped[log.meal_slot].push(log);
        total_calories += Number(log.calories);
        total_protein += Number(log.protein_g);
        total_carbs += Number(log.carbs_g);
        total_fat += Number(log.fat_g);
      }

      const slot_totals = Object.fromEntries(
        Object.entries(grouped).map(([slot, entries]) => [
          slot,
          {
            calories: entries.reduce((s, e) => s + Number(e.calories), 0),
            protein_g: entries.reduce((s, e) => s + Number(e.protein_g), 0),
            carbs_g: entries.reduce((s, e) => s + Number(e.carbs_g), 0),
            fat_g: entries.reduce((s, e) => s + Number(e.fat_g), 0),
          },
        ]),
      );

      res.json({
        date: req.query.date,
        meals: grouped,
        slot_totals,
        totals: {
          total_calories: Math.round(total_calories),
          total_protein: Math.round(total_protein),
          total_carbs: Math.round(total_carbs),
          total_fat: Math.round(total_fat),
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/recent',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const recentLogs = await prisma.mealLog.findMany({
        where: { user_id: req.user!.id },
        orderBy: { created_at: 'desc' },
        distinct: ['food_id'],
        take: 20,
        include: { food: true },
      });

      res.json(recentLogs.map((log) => log.food));
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/summary',
  authMiddleware,
  validate({ query: summaryQuerySchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const from = new Date(req.query.from as string);
      const to = new Date(req.query.to as string);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: { gte: from, lte: to },
        },
        orderBy: { logged_at: 'asc' },
      });

      const dailyMap = new Map<
        string,
        { total_calories: number; total_protein: number; total_carbs: number; total_fat: number; meal_count: number }
      >();

      for (const log of logs) {
        const dateStr = log.logged_at.toISOString().split('T')[0];
        const day = dailyMap.get(dateStr) || {
          total_calories: 0,
          total_protein: 0,
          total_carbs: 0,
          total_fat: 0,
          meal_count: 0,
        };
        day.total_calories += Number(log.calories);
        day.total_protein += Number(log.protein_g);
        day.total_carbs += Number(log.carbs_g);
        day.total_fat += Number(log.fat_g);
        day.meal_count += 1;
        dailyMap.set(dateStr, day);
      }

      const summary = Array.from(dailyMap.entries()).map(([date, totals]) => ({
        date,
        ...totals,
        total_calories: Math.round(totals.total_calories),
        total_protein: Math.round(totals.total_protein),
        total_carbs: Math.round(totals.total_carbs),
        total_fat: Math.round(totals.total_fat),
      }));

      res.json(summary);
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/weekly-average',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const now = new Date();
      const dayOfWeek = now.getDay();
      const monday = new Date(now);
      monday.setDate(now.getDate() - ((dayOfWeek + 6) % 7));
      monday.setHours(0, 0, 0, 0);

      const sunday = new Date(monday);
      sunday.setDate(monday.getDate() + 6);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: { gte: monday, lte: sunday },
        },
      });

      const dailyMap = new Map<string, { cal: number; pro: number; carb: number; fat: number }>();
      for (const log of logs) {
        const d = log.logged_at.toISOString().split('T')[0];
        const day = dailyMap.get(d) || { cal: 0, pro: 0, carb: 0, fat: 0 };
        day.cal += Number(log.calories);
        day.pro += Number(log.protein_g);
        day.carb += Number(log.carbs_g);
        day.fat += Number(log.fat_g);
        dailyMap.set(d, day);
      }

      const daysLogged = dailyMap.size;
      if (daysLogged === 0) {
        return res.json({
          avg_calories: 0,
          avg_protein: 0,
          avg_carbs: 0,
          avg_fat: 0,
          days_logged: 0,
        });
      }

      const totals = Array.from(dailyMap.values()).reduce(
        (acc, d) => ({
          cal: acc.cal + d.cal,
          pro: acc.pro + d.pro,
          carb: acc.carb + d.carb,
          fat: acc.fat + d.fat,
        }),
        { cal: 0, pro: 0, carb: 0, fat: 0 },
      );

      res.json({
        avg_calories: Math.round(totals.cal / daysLogged),
        avg_protein: Math.round(totals.pro / daysLogged),
        avg_carbs: Math.round(totals.carb / daysLogged),
        avg_fat: Math.round(totals.fat / daysLogged),
        days_logged: daysLogged,
      });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/:id',
  authMiddleware,
  validate({ body: updateMealSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = req.params.id as string;
      const existing = await prisma.mealLog.findUnique({
        where: { id },
        include: { food: true },
      });

      if (!existing) {
        throw new AppError(404, 'Meal log not found');
      }
      if (existing.user_id !== req.user!.id) {
        throw new AppError(403, 'Not authorized');
      }

      const food = existing.food;
      const servingGrams = req.body.serving_size_grams ?? Number(existing.serving_size_grams);
      const factor = servingGrams / 100;

      const updated = await prisma.mealLog.update({
        where: { id },
        data: {
          meal_slot: req.body.meal_slot ?? existing.meal_slot,
          serving_size_label: req.body.serving_size_label ?? existing.serving_size_label,
          serving_size_grams: servingGrams,
          calories: Number(food.calories_per_100g) * factor,
          protein_g: Number(food.protein_per_100g) * factor,
          carbs_g: Number(food.carbs_per_100g) * factor,
          fat_g: Number(food.fat_per_100g) * factor,
        },
        include: { food: true },
      });

      res.json(updated);
    } catch (err) {
      next(err);
    }
  },
);

router.delete(
  '/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = req.params.id as string;
      const existing = await prisma.mealLog.findUnique({
        where: { id },
      });

      if (!existing) {
        throw new AppError(404, 'Meal log not found');
      }
      if (existing.user_id !== req.user!.id) {
        throw new AppError(403, 'Not authorized');
      }

      await prisma.mealLog.delete({ where: { id } });
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

export default router;
