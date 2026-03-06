import { Router, Response, NextFunction } from 'express';
import { z } from 'zod';
import { validate } from '../middleware/validate.middleware';
import { authMiddleware } from '../middleware/auth.middleware';
import { AppError } from '../middleware/error.middleware';
import { AuthenticatedRequest } from '../types';
import prisma from '../utils/prisma';

const router = Router();

const muscleGroupSchema = z.enum([
  'chest',
  'back',
  'shoulders',
  'biceps',
  'triceps',
  'legs',
  'glutes',
  'core',
  'cardio',
  'full_body',
]);

const exerciseTypeSchema = z.enum(['barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'cardio']);

const createExerciseSchema = z.object({
  name: z.string().min(2).max(100),
  muscle_group: muscleGroupSchema,
  secondary_muscles: z.array(muscleGroupSchema).default([]),
  exercise_type: exerciseTypeSchema,
});

const createWorkoutSchema = z
  .object({
    name: z.string().min(1).max(100).optional(),
    started_at: z.string().datetime().optional(),
    startedAt: z.string().datetime().optional(),
  })
  .transform((b) => ({
    name: b.name,
    started_at: b.started_at ?? b.startedAt,
  }));

const updateWorkoutSchema = z.object({
  name: z.string().min(1).max(100).optional(),
  finished_at: z.string().datetime().optional(),
  duration_seconds: z.number().int().positive().optional(),
  calories_burned: z.number().int().positive().optional(),
  notes: z.string().max(1000).optional(),
});

const createWorkoutSetSchema = z.object({
  exercise_id: z.string().uuid(),
  set_number: z.number().int().positive(),
  reps: z.number().int().positive().optional(),
  weight_kg: z.number().positive().optional(),
  duration_seconds: z.number().int().positive().optional(),
  distance_km: z.number().positive().optional(),
  is_warmup: z.boolean().optional(),
});

const createTemplateSchema = z.object({
  name: z.string().min(1).max(100),
  exercises: z
    .array(
      z
        .object({
          exercise_id: z.string().uuid().optional(),
          exerciseId: z.string().uuid().optional(),
          sets: z.number().int().positive(),
          reps: z.number().int().positive().optional(),
          weight_kg: z.number().positive().optional(),
          weightKg: z.number().positive().optional(),
          rest_seconds: z.number().int().min(0).max(300).optional(),
          restSeconds: z.number().int().min(0).max(300).optional(),
        })
        .transform((ex) => ({
          exercise_id: ex.exercise_id ?? ex.exerciseId!,
          sets: ex.sets,
          reps: ex.reps,
          weight_kg: ex.weight_kg ?? ex.weightKg,
          rest_seconds: ex.rest_seconds ?? ex.restSeconds ?? null,
        })),
    )
    .min(1),
});

function formatExercise(exercise: any) {
  return {
    id: exercise.id,
    name: exercise.name,
    muscleGroup: exercise.muscle_group,
    secondaryMuscles: exercise.secondary_muscles || [],
    exerciseType: exercise.exercise_type,
    isCustom: exercise.is_custom,
  };
}

function formatWorkout(workout: any) {
  return {
    id: workout.id,
    name: workout.name,
    startedAt: workout.started_at,
    finishedAt: workout.finished_at,
    durationSeconds: workout.duration_seconds,
    caloriesBurned: workout.calories_burned,
    notes: workout.notes,
    createdAt: workout.created_at,
  };
}

function formatWorkoutSet(set: any) {
  return {
    id: set.id,
    workoutId: set.workout_id,
    exerciseId: set.exercise_id,
    setNumber: set.set_number,
    reps: set.reps,
    weightKg: set.weight_kg != null ? Number(set.weight_kg) : null,
    durationSeconds: set.duration_seconds,
    distanceKm: set.distance_km != null ? Number(set.distance_km) : null,
    isWarmup: set.is_warmup,
    isPersonalRecord: set.is_personal_record,
    createdAt: set.created_at,
    exercise: set.exercise ? formatExercise(set.exercise) : undefined,
  };
}

async function formatTemplate(template: any) {
  const raw = (template.exercises || []) as Array<{ exercise_id: string; sets: number; reps?: number; weight_kg?: number; rest_seconds?: number }>;
  const exercises = await Promise.all(
    raw.map(async (ex: any) => {
      const exercise = await prisma.exercise.findUnique({
        where: { id: ex.exercise_id || ex.exerciseId },
        select: { name: true },
      });
      return {
        exerciseId: ex.exercise_id || ex.exerciseId,
        exerciseName: exercise?.name ?? 'Exercise',
        sets: ex.sets,
        reps: ex.reps ?? null,
        weightKg: ex.weight_kg != null ? Number(ex.weight_kg) : null,
        restSeconds: ex.rest_seconds ?? null,
      };
    }),
  );
  return {
    id: template.id,
    name: template.name,
    exercises,
    createdAt: template.created_at,
  };
}

async function computePersonalRecord(userId: string, exerciseId: string, payload: any) {
  const previousSets = await prisma.workoutSet.findMany({
    where: {
      exercise_id: exerciseId,
      workout: { user_id: userId },
    },
    select: {
      reps: true,
      weight_kg: true,
      duration_seconds: true,
      distance_km: true,
    },
  });

  const maxVolume = previousSets.reduce((max, s) => {
    if (s.weight_kg == null || s.reps == null) return max;
    return Math.max(max, Number(s.weight_kg) * s.reps);
  }, 0);

  const maxDistance = previousSets.reduce((max, s) => {
    if (s.distance_km == null) return max;
    return Math.max(max, Number(s.distance_km));
  }, 0);

  const maxDuration = previousSets.reduce((max, s) => {
    if (s.duration_seconds == null) return max;
    return Math.max(max, s.duration_seconds);
  }, 0);

  if (payload.weight_kg && payload.reps) {
    return payload.weight_kg * payload.reps > maxVolume;
  }
  if (payload.distance_km) {
    return payload.distance_km > maxDistance;
  }
  if (payload.duration_seconds) {
    return payload.duration_seconds > maxDuration;
  }
  return false;
}

// Exercises
router.get(
  '/exercises',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const q = (req.query.q as string | undefined)?.trim();
      const muscle = (req.query.muscle as string | undefined)?.trim();

      const where: any = {};
      if (q) {
        where.name = { contains: q, mode: 'insensitive' };
      }
      if (muscle) {
        where.OR = [
          { muscle_group: muscle },
          { secondary_muscles: { has: muscle } },
        ];
      }

      const exercises = await prisma.exercise.findMany({
        where,
        orderBy: { name: 'asc' },
      });

      res.json({ success: true, data: exercises.map(formatExercise) });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/exercises',
  authMiddleware,
  validate({ body: createExerciseSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const existing = await prisma.exercise.findFirst({
        where: {
          name: req.body.name,
          created_by_user_id: req.user!.id,
        },
      });
      if (existing) {
        return res.json({ success: true, data: formatExercise(existing) });
      }

      const exercise = await prisma.exercise.create({
        data: {
          ...req.body,
          is_custom: true,
          created_by_user_id: req.user!.id,
        },
      });

      res.status(201).json({ success: true, data: formatExercise(exercise) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/exercises/:id/history',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const exerciseId = String(req.params.id ?? '');
      const sets = await prisma.workoutSet.findMany({
        where: {
          exercise_id: exerciseId,
          workout: { user_id: req.user!.id },
        },
        include: { workout: true },
        orderBy: { workout: { started_at: 'asc' } },
      });

      const historyByDate = new Map<string, { date: string; bestWeight: number; bestVolume: number }>();

      for (const set of sets) {
        const dateKey = set.workout.started_at.toISOString().slice(0, 10);
        const weight = set.weight_kg ? Number(set.weight_kg) : 0;
        const reps = set.reps ?? 0;
        const volume = weight && reps ? weight * reps : 0;

        const current = historyByDate.get(dateKey) || { date: dateKey, bestWeight: 0, bestVolume: 0 };
        historyByDate.set(dateKey, {
          date: dateKey,
          bestWeight: Math.max(current.bestWeight, weight),
          bestVolume: Math.max(current.bestVolume, volume),
        });
      }

      res.json({ success: true, data: Array.from(historyByDate.values()) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/exercises/:id/pr',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const exerciseId = String(req.params.id ?? '');
      const sets = await prisma.workoutSet.findMany({
        where: {
          exercise_id: exerciseId,
          workout: { user_id: req.user!.id },
        },
        select: { weight_kg: true, reps: true, duration_seconds: true, distance_km: true },
      });

      const bestVolume = sets.reduce((max, s) => {
        if (s.weight_kg == null || s.reps == null) return max;
        return Math.max(max, Number(s.weight_kg) * s.reps);
      }, 0);

      const bestWeight = sets.reduce((max, s) => {
        if (s.weight_kg == null) return max;
        return Math.max(max, Number(s.weight_kg));
      }, 0);

      const bestDistance = sets.reduce((max, s) => {
        if (s.distance_km == null) return max;
        return Math.max(max, Number(s.distance_km));
      }, 0);

      const bestDuration = sets.reduce((max, s) => {
        if (s.duration_seconds == null) return max;
        return Math.max(max, s.duration_seconds);
      }, 0);

      res.json({
        success: true,
        data: { bestVolume, bestWeight, bestDistance, bestDuration },
      });
    } catch (err) {
      next(err);
    }
  },
);

// Workouts
router.post(
  '/workouts',
  authMiddleware,
  validate({ body: createWorkoutSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const workout = await prisma.workout.create({
        data: {
          user_id: req.user!.id,
          name: req.body.name,
          started_at: req.body.started_at ? new Date(req.body.started_at) : new Date(),
        },
      });
      res.status(201).json({ success: true, data: formatWorkout(workout) });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/workouts/:id',
  authMiddleware,
  validate({ body: updateWorkoutSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const workout = await prisma.workout.findUnique({ where: { id } });
      if (!workout) throw new AppError(404, 'Workout not found');
      if (workout.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      const updated = await prisma.workout.update({
        where: { id },
        data: {
          name: req.body.name ?? workout.name,
          finished_at: req.body.finished_at ? new Date(req.body.finished_at) : new Date(),
          duration_seconds: req.body.duration_seconds ?? workout.duration_seconds,
          calories_burned: req.body.calories_burned ?? workout.calories_burned,
          notes: req.body.notes ?? workout.notes,
        },
      });
      res.json({ success: true, data: formatWorkout(updated) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/workouts',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const limit = Math.min(Number(req.query.limit) || 20, 100);
      const offset = Number(req.query.offset) || 0;
      const workouts = await prisma.workout.findMany({
        where: { user_id: req.user!.id },
        orderBy: { started_at: 'desc' },
        take: limit,
        skip: offset,
      });

      res.json({ success: true, data: workouts.map(formatWorkout) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/workouts/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const workout = await prisma.workout.findUnique({
        where: { id },
        include: { sets: { include: { exercise: true } } },
      });
      if (!workout) throw new AppError(404, 'Workout not found');
      if (workout.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      const sets = (workout as { sets: unknown[] }).sets;
      res.json({
        success: true,
        data: {
          ...formatWorkout(workout),
          sets: sets.map(formatWorkoutSet),
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.delete(
  '/workouts/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const workout = await prisma.workout.findUnique({ where: { id } });
      if (!workout) throw new AppError(404, 'Workout not found');
      if (workout.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      await prisma.workout.delete({ where: { id } });
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/workouts/:id/sets',
  authMiddleware,
  validate({ body: createWorkoutSetSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const workoutId = String(req.params.id ?? '');
      const workout = await prisma.workout.findUnique({ where: { id: workoutId } });
      if (!workout) throw new AppError(404, 'Workout not found');
      if (workout.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      const isPersonalRecord = await computePersonalRecord(req.user!.id, req.body.exercise_id, req.body);

      const set = await prisma.workoutSet.create({
        data: {
          workout_id: workout.id,
          exercise_id: req.body.exercise_id,
          set_number: req.body.set_number,
          reps: req.body.reps,
          weight_kg: req.body.weight_kg,
          duration_seconds: req.body.duration_seconds,
          distance_km: req.body.distance_km,
          is_warmup: req.body.is_warmup ?? false,
          is_personal_record: isPersonalRecord,
        },
        include: { exercise: true },
      });

      res.status(201).json({ success: true, data: formatWorkoutSet(set) });
    } catch (err) {
      next(err);
    }
  },
);

router.delete(
  '/workouts/:id/sets/:setId',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const setId = String(req.params.setId ?? '');
      const workout = await prisma.workout.findUnique({ where: { id } });
      if (!workout) throw new AppError(404, 'Workout not found');
      if (workout.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      await prisma.workoutSet.delete({ where: { id: setId } });
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/workouts/stats/weekly',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const now = new Date();
      const start = new Date(now);
      start.setDate(now.getDate() - 7);

      const sets = await prisma.workoutSet.findMany({
        where: {
          workout: { user_id: req.user!.id, started_at: { gte: start } },
        },
        include: { exercise: true },
      });

      const totals: Record<string, number> = {};
      for (const set of sets) {
        const key = set.exercise.muscle_group;
        totals[key] = (totals[key] || 0) + 1;
      }

      const data = Object.entries(totals).map(([muscleGroup, setCount]) => ({
        muscleGroup,
        setCount,
      }));

      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },
);

// Workout Templates
router.get(
  '/workout-templates',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const templates = await prisma.workoutTemplate.findMany({
        where: { user_id: req.user!.id },
        orderBy: { created_at: 'desc' },
      });
      const data = await Promise.all(templates.map(formatTemplate));
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },
);

router.post(
  '/workout-templates',
  authMiddleware,
  validate({ body: createTemplateSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const template = await prisma.workoutTemplate.create({
        data: {
          user_id: req.user!.id,
          name: req.body.name,
          exercises: req.body.exercises,
        },
      });
      res.status(201).json({ success: true, data: await formatTemplate(template) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/workout-templates/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const template = await prisma.workoutTemplate.findUnique({ where: { id } });
      if (!template) throw new AppError(404, 'Template not found');
      if (template.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');
      res.json({ success: true, data: await formatTemplate(template) });
    } catch (err) {
      next(err);
    }
  },
);

router.get(
  '/workout-templates/:id/last-workout',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const template = await prisma.workoutTemplate.findUnique({ where: { id } });
      if (!template) throw new AppError(404, 'Template not found');
      if (template.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      const lastWorkout = await prisma.workout.findFirst({
        where: {
          user_id: req.user!.id,
          name: template.name,
          finished_at: { not: null },
        },
        orderBy: { finished_at: 'desc' },
        include: {
          sets: { include: { exercise: true }, orderBy: { set_number: 'asc' } },
        },
      });

      if (!lastWorkout) {
        return res.json({ success: true, data: null });
      }

      res.json({
        success: true,
        data: {
          ...formatWorkout(lastWorkout),
          sets: lastWorkout.sets.map(formatWorkoutSet),
        },
      });
    } catch (err) {
      next(err);
    }
  },
);

router.put(
  '/workout-templates/:id',
  authMiddleware,
  validate({ body: createTemplateSchema }),
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const template = await prisma.workoutTemplate.findUnique({ where: { id } });
      if (!template) throw new AppError(404, 'Template not found');
      if (template.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      const updated = await prisma.workoutTemplate.update({
        where: { id },
        data: {
          name: req.body.name,
          exercises: req.body.exercises,
        },
      });
      res.json({ success: true, data: await formatTemplate(updated) });
    } catch (err) {
      next(err);
    }
  },
);

router.delete(
  '/workout-templates/:id',
  authMiddleware,
  async (req: AuthenticatedRequest, res: Response, next: NextFunction) => {
    try {
      const id = String(req.params.id ?? '');
      const template = await prisma.workoutTemplate.findUnique({ where: { id } });
      if (!template) throw new AppError(404, 'Template not found');
      if (template.user_id !== req.user!.id) throw new AppError(403, 'Not authorized');

      await prisma.workoutTemplate.delete({ where: { id } });
      res.status(204).send();
    } catch (err) {
      next(err);
    }
  },
);

export default router;
