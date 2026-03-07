import { Router, Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import {
  hashPassword,
  comparePassword,
  generateToken,
} from '../services/auth.service';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';
import { env } from '../utils/env';

const router = Router();

const registerSchema = z.object({
  email: z.string().email(),
  password: z.string().min(8, 'Password must be at least 8 characters'),
  name: z.string().min(1).optional(),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

router.post(
  '/register',
  validate({ body: registerSchema }),
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      const { email, password, name } = req.body;

      const existing = await prisma.user.findUnique({ where: { email } });
      if (existing) {
        throw new AppError(409, 'Email already registered');
      }

      const password_hash = await hashPassword(password);
      const user = await prisma.user.create({
        data: {
          email,
          password_hash,
          name: name || null,
          auth_provider: 'email',
        },
      });

      const token = generateToken(user.id);

      res.status(201).json({
        success: true,
        data: {
          token,
          user: {
            id: user.id,
            email: user.email,
            name: user.name || '',
            onboardingComplete: !!user.onboarding_complete,
          },
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/login',
  validate({ body: loginSchema }),
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      const { email, password } = req.body;

      const user = await prisma.user.findUnique({ where: { email } });
      if (!user || !user.password_hash) {
        throw new AppError(401, 'Invalid credentials');
      }

      const valid = await comparePassword(password, user.password_hash);
      if (!valid) {
        throw new AppError(401, 'Invalid credentials');
      }

      const token = generateToken(user.id);

      res.json({
        success: true,
        data: {
          token,
          user: {
            id: user.id,
            email: user.email,
            name: user.name || '',
            onboardingComplete: !!user.onboarding_complete,
          },
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/google',
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      const { idToken } = req.body;
      if (!idToken) throw new AppError(400, 'idToken is required');

      const { OAuth2Client } = await import('google-auth-library');
      const client = new OAuth2Client();
      const ticket = await client.verifyIdToken({
        idToken,
        audience: env.GOOGLE_CLIENT_ID,
      });
      const payload = ticket.getPayload();
      if (!payload || !payload.email) {
        throw new AppError(401, 'Invalid Google token');
      }

      let user = await prisma.user.findUnique({ where: { email: payload.email } });

      if (!user) {
        user = await prisma.user.create({
          data: {
            email: payload.email,
            name: payload.name || null,
            auth_provider: 'google',
            provider_id: payload.sub,
          },
        });
      }

      const token = generateToken(user.id);

      res.json({
        success: true,
        data: {
          token,
          user: {
            id: user.id,
            email: user.email,
            name: user.name || '',
            onboardingComplete: !!user.onboarding_complete,
          },
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/me',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const user = await prisma.user.findUnique({
        where: { id: req.user!.id },
        include: { profile: true },
      });

      if (!user) {
        throw new AppError(404, 'User not found');
      }

      res.json({
        success: true,
        data: {
          id: user.id,
          email: user.email,
          name: user.name || '',
          onboardingComplete: !!user.onboarding_complete,
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

export default router;
