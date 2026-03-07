import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

function formatFood(food: any) {
  return {
    id: food.id,
    name: food.name,
    brand: food.brand || null,
    barcode: food.barcode || null,
    servingSize: Number(food.serving_size) || 100,
    servingUnit: food.serving_unit || 'g',
    caloriesPer100g: Number(food.calories_per_100g) || 0,
    proteinPer100g: Number(food.protein_per_100g) || 0,
    carbsPer100g: Number(food.carbs_per_100g) || 0,
    fatPer100g: Number(food.fat_per_100g) || 0,
    fiberPer100g: food.fiber_per_100g != null ? Number(food.fiber_per_100g) : null,
    sugarPer100g: food.sugar_per_100g != null ? Number(food.sugar_per_100g) : null,
  };
}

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

async function searchUSDA(query: string, limit: number): Promise<any[]> {
  try {
    const { env } = await import('../utils/env');
    const apiKey = env.USDA_API_KEY;
    const url = `https://api.nal.usda.gov/fdc/v1/foods/search?api_key=${apiKey}&query=${encodeURIComponent(query)}&pageSize=${limit}&dataType=Foundation,SR%20Legacy,Branded`;
    const resp = await fetch(url);
    if (!resp.ok) return [];
    const data = await resp.json() as any;
    return (data.foods || []).map((f: any) => {
      const get = (id: number) => {
        const n = f.foodNutrients?.find((n: any) => n.nutrientId === id || n.nutrientNumber === String(id));
        return n?.value ?? 0;
      };
      return {
        name: f.description || f.lowercaseDescription || 'Unknown',
        brand: f.brandName || f.brandOwner || null,
        barcode: f.gtinUpc || null,
        source: 'usda',
        sourceId: String(f.fdcId),
        caloriesPer100g: get(1008),
        proteinPer100g: get(1003),
        carbsPer100g: get(1005),
        fatPer100g: get(1004),
        fiberPer100g: get(1079) || null,
        sugarPer100g: get(2000) || null,
      };
    });
  } catch {
    return [];
  }
}

async function searchOpenFoodFacts(query: string, limit: number): Promise<any[]> {
  try {
    const url = `https://world.openfoodfacts.org/cgi/search.pl?search_terms=${encodeURIComponent(query)}&json=1&page_size=${limit}&fields=product_name,brands,code,nutriments`;
    const resp = await fetch(url);
    if (!resp.ok) return [];
    const data = await resp.json() as any;
    return (data.products || [])
      .filter((p: any) => p.product_name)
      .map((p: any) => ({
        name: p.product_name,
        brand: p.brands || null,
        barcode: p.code || null,
        source: 'open_food_facts',
        sourceId: p.code || null,
        caloriesPer100g: p.nutriments?.['energy-kcal_100g'] ?? 0,
        proteinPer100g: p.nutriments?.proteins_100g ?? 0,
        carbsPer100g: p.nutriments?.carbohydrates_100g ?? 0,
        fatPer100g: p.nutriments?.fat_100g ?? 0,
        fiberPer100g: p.nutriments?.fiber_100g ?? null,
        sugarPer100g: p.nutriments?.sugars_100g ?? null,
      }));
  } catch {
    return [];
  }
}

async function cacheAndFormat(items: any[]): Promise<any[]> {
  const results: any[] = [];
  for (const item of items) {
    if (!item.name || item.caloriesPer100g === 0) continue;

    let existing = item.barcode
      ? await prisma.food.findFirst({ where: { barcode: item.barcode } })
      : await prisma.food.findFirst({ where: { name: item.name, source: item.source } });

    if (!existing) {
      try {
        existing = await prisma.food.create({
          data: {
            name: item.name,
            brand: item.brand,
            barcode: item.barcode,
            source: item.source,
            calories_per_100g: item.caloriesPer100g,
            protein_per_100g: item.proteinPer100g,
            carbs_per_100g: item.carbsPer100g,
            fat_per_100g: item.fatPer100g,
            fiber_per_100g: item.fiberPer100g,
            sugar_per_100g: item.sugarPer100g,
            is_verified: true,
          },
        });
      } catch {
        continue;
      }
    }
    results.push(formatFood(existing));
  }
  return results;
}

router.get(
  '/search',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      if (req.query.recent === 'true') {
        const recentLogs = await prisma.mealLog.findMany({
          where: { user_id: req.user!.id },
          orderBy: { created_at: 'desc' },
          distinct: ['food_id'],
          take: 20,
          include: { food: true },
        });
        return res.json({ success: true, data: recentLogs.map((l) => formatFood(l.food)) });
      }

      const q = (req.query.q as string || '').trim();
      if (!q) return res.json({ success: true, data: [] });

      const limit = Math.min(parseInt(req.query.limit as string) || 25, 30);

      const localFoods = await prisma.food.findMany({
        where: {
          name: { contains: q, mode: 'insensitive' },
          calories_per_100g: { gt: 0 },
        },
        take: limit,
        orderBy: [
          { meal_logs: { _count: 'desc' } },
          { name: 'asc' },
        ],
      });

      const localResults = localFoods.map(formatFood);

      res.json({ success: true, data: localResults });

      if (localResults.length < limit) {
        const remaining = Math.min(limit - localResults.length, 10);
        Promise.all([
          searchUSDA(q, remaining),
          searchOpenFoodFacts(q, remaining),
        ])
          .then(([usdaItems, offItems]) => cacheAndFormat([...usdaItems, ...offItems]))
          .catch(() => {});
      }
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

      res.json({ success: true, data: formatFood(food) });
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

const customFoodSchema = z.object({
  name: z.string().min(1).max(500),
  brand: z.string().max(500).optional(),
  calories_per_100g: z.number().min(0),
  protein_per_100g: z.number().min(0),
  carbs_per_100g: z.number().min(0),
  fat_per_100g: z.number().min(0),
  fiber_per_100g: z.number().min(0).optional(),
  sugar_per_100g: z.number().min(0).optional(),
  serving_size: z.number().positive().optional(),
  serving_unit: z.string().optional(),
});

router.post(
  '/custom',
  authMiddleware,
  validate({ body: customFoodSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const food = await prisma.food.create({
        data: {
          name: req.body.name,
          brand: req.body.brand || null,
          calories_per_100g: req.body.calories_per_100g,
          protein_per_100g: req.body.protein_per_100g,
          carbs_per_100g: req.body.carbs_per_100g,
          fat_per_100g: req.body.fat_per_100g,
          fiber_per_100g: req.body.fiber_per_100g ?? null,
          sugar_per_100g: req.body.sugar_per_100g ?? null,
          serving_size: req.body.serving_size ?? 100,
          serving_unit: req.body.serving_unit ?? 'g',
          source: 'user',
          created_by_user_id: req.user!.id,
          is_verified: false,
        },
      });

      res.status(201).json({ success: true, data: formatFood(food) });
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

      res.status(201).json({ success: true, data: formatFood(food) });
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
