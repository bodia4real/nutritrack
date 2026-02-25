import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const deviceTokenSchema = z.object({
  device_token: z.string().min(1),
});

router.post(
  '/device-token',
  authMiddleware,
  validate({ body: deviceTokenSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      await prisma.user.update({
        where: { id: req.user!.id },
        data: { device_token: req.body.device_token },
      });

      res.json({ success: true });
    } catch (err) {
      next(err);
    }
  },
);

export default router;
