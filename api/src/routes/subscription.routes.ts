import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const verifySchema = z.object({
  receipt_data: z.string().min(1),
});

router.post(
  '/verify',
  authMiddleware,
  validate({ body: verifySchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      // TODO: Implement Apple App Store receipt verification
      // For now, this is a placeholder that accepts the receipt
      // In production, verify against Apple's /verifyReceipt endpoint

      await prisma.user.update({
        where: { id: req.user!.id },
        data: { subscription_status: 'pro' },
      });

      res.json({
        status: 'pro',
        expiry_date: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString(),
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/status',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const user = await prisma.user.findUnique({
        where: { id: req.user!.id },
      });

      res.json({
        status: user?.subscription_status ?? 'free',
      });
    } catch (err) {
      next(err);
    }
  },
);

export default router;
