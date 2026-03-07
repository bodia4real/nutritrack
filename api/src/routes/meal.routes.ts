import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

function formatMealLog(log: any) {
  const food = log.food ? {
    id: log.food.id,
    name: log.food.name,
    brand: log.food.brand || null,
    barcode: log.food.barcode || null,
    servingSize: Number(log.food.serving_size) || 100,
    servingUnit: log.food.serving_unit || 'g',
    caloriesPer100g: Number(log.food.calories_per_100g) || 0,
    proteinPer100g: Number(log.food.protein_per_100g) || 0,
    carbsPer100g: Number(log.food.carbs_per_100g) || 0,
    fatPer100g: Number(log.food.fat_per_100g) || 0,
    fiberPer100g: log.food.fiber_per_100g != null ? Number(log.food.fiber_per_100g) : null,
    sugarPer100g: log.food.sugar_per_100g != null ? Number(log.food.sugar_per_100g) : null,
  } : null;

  return {
    id: log.id,
    userId: log.user_id,
    date: log.logged_at instanceof Date ? log.logged_at.toISOString().split('T')[0] : String(log.logged_at).split('T')[0],
    mealSlot: log.meal_slot,
    food,
    servingSize: Number(log.serving_size_grams) || 100,
    servingUnit: 'g',
    nutrition: {
      calories: Math.round(Number(log.calories)),
      protein: Number(log.protein_g) || 0,
      carbs: Number(log.carbs_g) || 0,
      fat: Number(log.fat_g) || 0,
    },
  };
}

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

      res.status(201).json({
        success: true,
        data: formatMealLog(mealLog),
      });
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
        success: true,
        data: logs.map(formatMealLog),
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/daily',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const dateStr = req.query.date as string;
      if (!dateStr) throw new AppError(400, 'date query param required');

      const date = new Date(dateStr);
      const nextDay = new Date(dateStr);
      nextDay.setDate(nextDay.getDate() + 1);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: { gte: date, lt: nextDay },
        },
      });

      let calories = 0, protein = 0, carbs = 0, fat = 0;
      const slotTotals: Record<string, { calories: number; protein: number; carbs: number; fat: number; items: number }> = {};

      for (const log of logs) {
        calories += Number(log.calories);
        protein += Number(log.protein_g);
        carbs += Number(log.carbs_g);
        fat += Number(log.fat_g);

        if (!slotTotals[log.meal_slot]) {
          slotTotals[log.meal_slot] = { calories: 0, protein: 0, carbs: 0, fat: 0, items: 0 };
        }
        slotTotals[log.meal_slot].calories += Number(log.calories);
        slotTotals[log.meal_slot].protein += Number(log.protein_g);
        slotTotals[log.meal_slot].carbs += Number(log.carbs_g);
        slotTotals[log.meal_slot].fat += Number(log.fat_g);
        slotTotals[log.meal_slot].items += 1;
      }

      const mealBreakdown: Record<string, any> = {};
      for (const [slot, totals] of Object.entries(slotTotals)) {
        mealBreakdown[slot] = {
          calories: Math.round(totals.calories),
          protein: Math.round(totals.protein * 10) / 10,
          carbs: Math.round(totals.carbs * 10) / 10,
          fat: Math.round(totals.fat * 10) / 10,
          items: totals.items,
        };
      }

      res.json({
        success: true,
        data: {
          date: dateStr,
          calories: Math.round(calories),
          protein: Math.round(protein * 10) / 10,
          carbs: Math.round(carbs * 10) / 10,
          fat: Math.round(fat * 10) / 10,
          mealBreakdown,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/weekly',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const now = new Date();
      const startOfWeek = new Date(now);
      startOfWeek.setDate(now.getDate() - 6);
      startOfWeek.setHours(0, 0, 0, 0);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: { gte: startOfWeek, lte: now },
        },
        orderBy: { logged_at: 'asc' },
      });

      const dailyMap = new Map<string, { calories: number; protein: number; carbs: number; fat: number }>();
      for (const log of logs) {
        const d = log.logged_at.toISOString().split('T')[0];
        const day = dailyMap.get(d) || { calories: 0, protein: 0, carbs: 0, fat: 0 };
        day.calories += Number(log.calories);
        day.protein += Number(log.protein_g);
        day.carbs += Number(log.carbs_g);
        day.fat += Number(log.fat_g);
        dailyMap.set(d, day);
      }

      const dailyBreakdown = Array.from(dailyMap.entries()).map(([date, t]) => ({
        date,
        calories: Math.round(t.calories),
        protein: Math.round(t.protein * 10) / 10,
        carbs: Math.round(t.carbs * 10) / 10,
        fat: Math.round(t.fat * 10) / 10,
      }));

      const daysLogged = dailyMap.size || 1;
      const totals = Array.from(dailyMap.values()).reduce(
        (acc, d) => ({ cal: acc.cal + d.calories, pro: acc.pro + d.protein, carb: acc.carb + d.carbs, fat: acc.fat + d.fat }),
        { cal: 0, pro: 0, carb: 0, fat: 0 },
      );

      res.json({
        success: true,
        data: {
          startDate: startOfWeek.toISOString().split('T')[0],
          endDate: now.toISOString().split('T')[0],
          averageCalories: Math.round(totals.cal / daysLogged),
          averageProtein: Math.round(totals.pro / daysLogged * 10) / 10,
          averageCarbs: Math.round(totals.carb / daysLogged * 10) / 10,
          averageFat: Math.round(totals.fat / daysLogged * 10) / 10,
          daysLogged,
          dailyBreakdown,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/monthly',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const now = new Date();
      const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);

      const logs = await prisma.mealLog.findMany({
        where: {
          user_id: req.user!.id,
          logged_at: { gte: startOfMonth, lte: now },
        },
        orderBy: { logged_at: 'asc' },
      });

      const dailyMap = new Map<string, { calories: number; protein: number; carbs: number; fat: number }>();
      for (const log of logs) {
        const d = log.logged_at.toISOString().split('T')[0];
        const day = dailyMap.get(d) || { calories: 0, protein: 0, carbs: 0, fat: 0 };
        day.calories += Number(log.calories);
        day.protein += Number(log.protein_g);
        day.carbs += Number(log.carbs_g);
        day.fat += Number(log.fat_g);
        dailyMap.set(d, day);
      }

      const daysLogged = dailyMap.size || 1;
      const totals = Array.from(dailyMap.values()).reduce(
        (acc, d) => ({ cal: acc.cal + d.calories, pro: acc.pro + d.protein, carb: acc.carb + d.carbs, fat: acc.fat + d.fat }),
        { cal: 0, pro: 0, carb: 0, fat: 0 },
      );

      res.json({
        success: true,
        data: {
          month: `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}`,
          averageCalories: Math.round(totals.cal / daysLogged),
          averageProtein: Math.round(totals.pro / daysLogged * 10) / 10,
          averageCarbs: Math.round(totals.carb / daysLogged * 10) / 10,
          averageFat: Math.round(totals.fat / daysLogged * 10) / 10,
          daysLogged,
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

      res.json({
        success: true,
        data: formatMealLog(updated),
      });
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
