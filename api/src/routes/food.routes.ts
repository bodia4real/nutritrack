import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const searchQuerySchema = z.object({
  q: z.string().min(1),
  limit: z.coerce.number().int().min(1).max(50).default(20),
  offset: z.coerce.number().int().min(0).default(0),
});

const communityFoodSchema = z.object({
  name: z.string().min(1).max(500),
  brand: z.string().max(500).optional(),
  barcode: z.string().max(50).optional(),
  calories_per_100g: z.number().min(0),
  protein_per_100g: z.number().min(0),
  carbs_per_100g: z.number().min(0),
  fat_per_100g: z.number().min(0),
  serving_sizes: z
    .array(z.object({ label: z.string(), grams: z.number().positive() }))
    .default([]),
});

const correctionSchema = z.object({
  corrected_calories_per_100g: z.number().min(0),
  corrected_protein_per_100g: z.number().min(0),
  corrected_carbs_per_100g: z.number().min(0),
  corrected_fat_per_100g: z.number().min(0),
});

router.get(
  '/search',
  authMiddleware,
  validate({ query: searchQuerySchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const { q, limit, offset } = req.query as unknown as {
        q: string;
        limit: number;
        offset: number;
      };

      const foods = await prisma.food.findMany({
        where: {
          name: { contains: q, mode: 'insensitive' },
        },
        take: limit,
        skip: offset,
        orderBy: { name: 'asc' },
      });

      res.json({ foods, limit, offset });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/barcode/:barcode',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const barcode = req.params.barcode as string;

      let food = await prisma.food.findFirst({ where: { barcode } });

      if (!food) {
        // Try Open Food Facts API
        const offResponse = await fetch(
          `https://world.openfoodfacts.org/api/v0/product/${barcode}.json`,
        );
        const offData = await offResponse.json() as any;

        if (offData.status === 1 && offData.product) {
          const p = offData.product;
          food = await prisma.food.create({
            data: {
              name: p.product_name || `Product ${barcode}`,
              brand: p.brands || null,
              barcode,
              source: 'open_food_facts',
              calories_per_100g: p.nutriments?.['energy-kcal_100g'] ?? 0,
              protein_per_100g: p.nutriments?.proteins_100g ?? 0,
              carbs_per_100g: p.nutriments?.carbohydrates_100g ?? 0,
              fat_per_100g: p.nutriments?.fat_100g ?? 0,
              serving_sizes: [],
              is_verified: true,
            },
          });
        }
      }

      if (!food) {
        throw new AppError(404, 'Food not found');
      }

      res.json(food);
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = req.params.id as string;
      const food = await prisma.food.findUnique({
        where: { id },
      });

      if (!food) {
        throw new AppError(404, 'Food not found');
      }

      res.json(food);
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/community',
  authMiddleware,
  validate({ body: communityFoodSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      if (req.body.barcode) {
        const existing = await prisma.food.findFirst({
          where: { barcode: req.body.barcode },
        });
        if (existing) {
          throw new AppError(409, 'A food with this barcode already exists');
        }
      }

      const food = await prisma.food.create({
        data: {
          ...req.body,
          source: 'community',
          is_verified: false,
        },
      });

      res.status(201).json(food);
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/:id/corrections',
  authMiddleware,
  validate({ body: correctionSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = req.params.id as string;
      const food = await prisma.food.findUnique({
        where: { id },
      });
      if (!food) {
        throw new AppError(404, 'Food not found');
      }

      const existing = await prisma.foodCorrection.findUnique({
        where: {
          food_id_user_id: {
            food_id: id,
            user_id: req.user!.id,
          },
        },
      });
      if (existing) {
        throw new AppError(409, 'You already submitted a correction for this food');
      }

      const correction = await prisma.foodCorrection.create({
        data: {
          food_id: id,
          user_id: req.user!.id,
          ...req.body,
        },
      });

      // Auto-correction engine: check threshold
      await checkAndApplyCorrections(id);

      res.status(201).json(correction);
    } catch (err) {
      next(err);
    }
  },
);

async function checkAndApplyCorrections(foodId: string) {
  const THRESHOLD = 0.7;

  const totalScanners = await prisma.mealLog.groupBy({
    by: ['user_id'],
    where: { food_id: foodId },
  });

  const corrections = await prisma.foodCorrection.findMany({
    where: { food_id: foodId },
  });

  if (totalScanners.length === 0 || corrections.length === 0) return;

  const ratio = corrections.length / totalScanners.length;
  if (ratio < THRESHOLD) return;

  const median = (values: number[]) => {
    const sorted = [...values].sort((a, b) => a - b);
    const mid = Math.floor(sorted.length / 2);
    return sorted.length % 2 !== 0
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
  };

  await prisma.food.update({
    where: { id: foodId },
    data: {
      calories_per_100g: median(corrections.map((c) => Number(c.corrected_calories_per_100g))),
      protein_per_100g: median(corrections.map((c) => Number(c.corrected_protein_per_100g))),
      carbs_per_100g: median(corrections.map((c) => Number(c.corrected_carbs_per_100g))),
      fat_per_100g: median(corrections.map((c) => Number(c.corrected_fat_per_100g))),
      is_verified: true,
    },
  });
}

export default router;
