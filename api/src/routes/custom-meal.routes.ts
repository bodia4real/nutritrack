import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const createCustomMealSchema = z.object({
  name: z.string().min(1).max(200),
  items: z.array(
    z.object({
      food_id: z.string().uuid(),
      serving_size_label: z.string(),
      serving_size_grams: z.number().positive(),
    }),
  ).min(1),
});

const logCustomMealSchema = z.object({
  meal_slot: z.enum(['breakfast', 'lunch', 'dinner', 'snack']),
  logged_at: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

router.post(
  '/',
  authMiddleware,
  validate({ body: createCustomMealSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { name, items } = req.body;

      const customMeal = await prisma.customMeal.create({
        data: {
          user_id: req.user!.id,
          name,
          items: {
            create: items.map((item: { food_id: string; serving_size_label: string; serving_size_grams: number }) => ({
              food_id: item.food_id,
              serving_size_label: item.serving_size_label,
              serving_size_grams: item.serving_size_grams,
            })),
          },
        },
        include: {
          items: { include: { food: true } },
        },
      });

      const totalNutrition = customMeal.items.reduce(
        (totals, item) => {
          const factor = Number(item.serving_size_grams) / 100;
          return {
            calories: totals.calories + Number(item.food.calories_per_100g) * factor,
            protein_g: totals.protein_g + Number(item.food.protein_per_100g) * factor,
            carbs_g: totals.carbs_g + Number(item.food.carbs_per_100g) * factor,
            fat_g: totals.fat_g + Number(item.food.fat_per_100g) * factor,
          };
        },
        { calories: 0, protein_g: 0, carbs_g: 0, fat_g: 0 },
      );

      res.status(201).json({ ...customMeal, totalNutrition });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const meals = await prisma.customMeal.findMany({
        where: { user_id: req.user!.id },
        include: {
          items: { include: { food: true } },
        },
        orderBy: { created_at: 'desc' },
      });

      const result = meals.map((meal) => {
        const totalNutrition = meal.items.reduce(
          (totals, item) => {
            const factor = Number(item.serving_size_grams) / 100;
            return {
              calories: totals.calories + Number(item.food.calories_per_100g) * factor,
              protein_g: totals.protein_g + Number(item.food.protein_per_100g) * factor,
              carbs_g: totals.carbs_g + Number(item.food.carbs_per_100g) * factor,
              fat_g: totals.fat_g + Number(item.food.fat_per_100g) * factor,
            };
          },
          { calories: 0, protein_g: 0, carbs_g: 0, fat_g: 0 },
        );
        return { ...meal, totalNutrition };
      });

      res.json(result);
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
      const meal = await prisma.customMeal.findUnique({
        where: { id },
      });

      if (!meal) {
        throw new AppError(404, 'Custom meal not found');
      }
      if (meal.user_id !== req.user!.id) {
        throw new AppError(403, 'Not authorized');
      }

      await prisma.customMeal.delete({ where: { id } });
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/:id/log',
  authMiddleware,
  validate({ body: logCustomMealSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { meal_slot, logged_at } = req.body;

      const cmId = req.params.id as string;
      const customMeal = await prisma.customMeal.findUnique({
        where: { id: cmId },
        include: { items: { include: { food: true } } },
      });

      if (!customMeal) {
        throw new AppError(404, 'Custom meal not found');
      }
      if (customMeal.user_id !== req.user!.id) {
        throw new AppError(403, 'Not authorized');
      }

      const entries = await Promise.all(
        customMeal.items.map((item: any) => {
          const factor = Number(item.serving_size_grams) / 100;
          return prisma.mealLog.create({
            data: {
              user_id: req.user!.id,
              food_id: item.food_id,
              meal_slot,
              serving_size_label: item.serving_size_label,
              serving_size_grams: Number(item.serving_size_grams),
              calories: Number(item.food.calories_per_100g) * factor,
              protein_g: Number(item.food.protein_per_100g) * factor,
              carbs_g: Number(item.food.carbs_per_100g) * factor,
              fat_g: Number(item.food.fat_per_100g) * factor,
              logged_at: new Date(logged_at),
            },
            include: { food: true },
          });
        }),
      );

      await prisma.user.update({
        where: { id: req.user!.id },
        data: { last_meal_logged_at: new Date() },
      });

      res.status(201).json(entries);
    } catch (err) {
      next(err);
    }
  },
);

export default router;
