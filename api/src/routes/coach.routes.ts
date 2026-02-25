import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const sessionsQuerySchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
});

router.get(
  '/sessions',
  authMiddleware,
  validate({ query: sessionsQuerySchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const date = new Date(req.query.date as string);

      const session = await prisma.coachSession.findUnique({
        where: {
          user_id_session_date: {
            user_id: req.user!.id,
            session_date: date,
          },
        },
      });

      if (!session) {
        throw new AppError(404, 'No debrief for this date');
      }

      res.json(session);
    } catch (err) {
      next(err);
    }
  },
);

export default router;
