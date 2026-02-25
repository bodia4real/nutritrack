import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const addFavoriteSchema = z.object({
  food_id: z.string().uuid(),
});

router.post(
  '/',
  authMiddleware,
  validate({ body: addFavoriteSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const existing = await prisma.favoriteFood.findUnique({
        where: {
          user_id_food_id: {
            user_id: req.user!.id,
            food_id: req.body.food_id,
          },
        },
      });
      if (existing) {
        throw new AppError(409, 'Already favorited');
      }

      const fav = await prisma.favoriteFood.create({
        data: {
          user_id: req.user!.id,
          food_id: req.body.food_id,
        },
        include: { food: true },
      });

      res.status(201).json(fav);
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
      const favorites = await prisma.favoriteFood.findMany({
        where: { user_id: req.user!.id },
        include: { food: true },
        orderBy: { created_at: 'desc' },
      });

      res.json(favorites.map((f) => f.food));
    } catch (err) {
      next(err);
    }
  },
);

router.delete(
  '/:foodId',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      await prisma.favoriteFood.delete({
        where: {
          user_id_food_id: {
            user_id: req.user!.id,
            food_id: req.params.foodId as string,
          },
        },
      });

      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

export default router;
