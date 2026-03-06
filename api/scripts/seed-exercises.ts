import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../src/generated/prisma/client';

type ExerciseSeed = {
  name: string;
  muscle_group: 'chest' | 'back' | 'shoulders' | 'biceps' | 'triceps' | 'legs' | 'glutes' | 'core' | 'cardio' | 'full_body';
  secondary_muscles: Array<'chest' | 'back' | 'shoulders' | 'biceps' | 'triceps' | 'legs' | 'glutes' | 'core' | 'cardio' | 'full_body'>;
  exercise_type: 'barbell' | 'dumbbell' | 'machine' | 'cable' | 'bodyweight' | 'cardio';
};

const EXERCISES: ExerciseSeed[] = [
  // Chest
  { name: 'Barbell Bench Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'barbell' },
  { name: 'Incline Barbell Bench Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'barbell' },
  { name: 'Dumbbell Bench Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'dumbbell' },
  { name: 'Incline Dumbbell Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'dumbbell' },
  { name: 'Chest Fly (Dumbbell)', muscle_group: 'chest', secondary_muscles: ['shoulders'], exercise_type: 'dumbbell' },
  { name: 'Cable Chest Fly', muscle_group: 'chest', secondary_muscles: ['shoulders'], exercise_type: 'cable' },
  { name: 'Machine Chest Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'machine' },
  { name: 'Push-Up', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders', 'core'], exercise_type: 'bodyweight' },
  { name: 'Pec Deck Fly', muscle_group: 'chest', secondary_muscles: ['shoulders'], exercise_type: 'machine' },
  { name: 'Decline Bench Press', muscle_group: 'chest', secondary_muscles: ['triceps', 'shoulders'], exercise_type: 'barbell' },

  // Back
  { name: 'Barbell Deadlift', muscle_group: 'back', secondary_muscles: ['glutes', 'legs', 'core'], exercise_type: 'barbell' },
  { name: 'Barbell Row', muscle_group: 'back', secondary_muscles: ['biceps', 'shoulders'], exercise_type: 'barbell' },
  { name: 'One-Arm Dumbbell Row', muscle_group: 'back', secondary_muscles: ['biceps', 'shoulders'], exercise_type: 'dumbbell' },
  { name: 'Seated Cable Row', muscle_group: 'back', secondary_muscles: ['biceps'], exercise_type: 'cable' },
  { name: 'Lat Pulldown', muscle_group: 'back', secondary_muscles: ['biceps'], exercise_type: 'machine' },
  { name: 'Pull-Up', muscle_group: 'back', secondary_muscles: ['biceps', 'core'], exercise_type: 'bodyweight' },
  { name: 'Chin-Up', muscle_group: 'back', secondary_muscles: ['biceps', 'core'], exercise_type: 'bodyweight' },
  { name: 'Face Pull', muscle_group: 'back', secondary_muscles: ['shoulders'], exercise_type: 'cable' },
  { name: 'T-Bar Row', muscle_group: 'back', secondary_muscles: ['biceps'], exercise_type: 'barbell' },
  { name: 'Back Extension', muscle_group: 'back', secondary_muscles: ['glutes', 'core'], exercise_type: 'bodyweight' },

  // Shoulders
  { name: 'Overhead Press (Barbell)', muscle_group: 'shoulders', secondary_muscles: ['triceps', 'core'], exercise_type: 'barbell' },
  { name: 'Seated Dumbbell Shoulder Press', muscle_group: 'shoulders', secondary_muscles: ['triceps'], exercise_type: 'dumbbell' },
  { name: 'Arnold Press', muscle_group: 'shoulders', secondary_muscles: ['triceps'], exercise_type: 'dumbbell' },
  { name: 'Lateral Raise', muscle_group: 'shoulders', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'Front Raise', muscle_group: 'shoulders', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'Reverse Fly', muscle_group: 'shoulders', secondary_muscles: ['back'], exercise_type: 'dumbbell' },
  { name: 'Machine Shoulder Press', muscle_group: 'shoulders', secondary_muscles: ['triceps'], exercise_type: 'machine' },
  { name: 'Upright Row (Cable)', muscle_group: 'shoulders', secondary_muscles: ['biceps'], exercise_type: 'cable' },
  { name: 'Cable Lateral Raise', muscle_group: 'shoulders', secondary_muscles: [], exercise_type: 'cable' },
  { name: 'Landmine Press', muscle_group: 'shoulders', secondary_muscles: ['triceps', 'core'], exercise_type: 'barbell' },

  // Biceps
  { name: 'Barbell Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'barbell' },
  { name: 'Dumbbell Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'Hammer Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'Preacher Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'machine' },
  { name: 'Cable Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'cable' },
  { name: 'Concentration Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'EZ-Bar Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'barbell' },
  { name: 'Incline Dumbbell Curl', muscle_group: 'biceps', secondary_muscles: [], exercise_type: 'dumbbell' },

  // Triceps
  { name: 'Triceps Pushdown', muscle_group: 'triceps', secondary_muscles: [], exercise_type: 'cable' },
  { name: 'Overhead Triceps Extension (Dumbbell)', muscle_group: 'triceps', secondary_muscles: [], exercise_type: 'dumbbell' },
  { name: 'Skull Crushers', muscle_group: 'triceps', secondary_muscles: [], exercise_type: 'barbell' },
  { name: 'Close-Grip Bench Press', muscle_group: 'triceps', secondary_muscles: ['chest', 'shoulders'], exercise_type: 'barbell' },
  { name: 'Dips', muscle_group: 'triceps', secondary_muscles: ['chest', 'shoulders'], exercise_type: 'bodyweight' },
  { name: 'Cable Overhead Triceps Extension', muscle_group: 'triceps', secondary_muscles: [], exercise_type: 'cable' },
  { name: 'Triceps Kickback', muscle_group: 'triceps', secondary_muscles: [], exercise_type: 'dumbbell' },

  // Legs
  { name: 'Back Squat', muscle_group: 'legs', secondary_muscles: ['glutes', 'core'], exercise_type: 'barbell' },
  { name: 'Front Squat', muscle_group: 'legs', secondary_muscles: ['glutes', 'core'], exercise_type: 'barbell' },
  { name: 'Leg Press', muscle_group: 'legs', secondary_muscles: ['glutes'], exercise_type: 'machine' },
  { name: 'Leg Extension', muscle_group: 'legs', secondary_muscles: [], exercise_type: 'machine' },
  { name: 'Leg Curl', muscle_group: 'legs', secondary_muscles: [], exercise_type: 'machine' },
  { name: 'Walking Lunge', muscle_group: 'legs', secondary_muscles: ['glutes', 'core'], exercise_type: 'bodyweight' },
  { name: 'Bulgarian Split Squat', muscle_group: 'legs', secondary_muscles: ['glutes', 'core'], exercise_type: 'dumbbell' },
  { name: 'Calf Raise (Standing)', muscle_group: 'legs', secondary_muscles: [], exercise_type: 'machine' },
  { name: 'Hack Squat', muscle_group: 'legs', secondary_muscles: ['glutes'], exercise_type: 'machine' },
  { name: 'Goblet Squat', muscle_group: 'legs', secondary_muscles: ['glutes', 'core'], exercise_type: 'dumbbell' },

  // Glutes
  { name: 'Hip Thrust', muscle_group: 'glutes', secondary_muscles: ['legs', 'core'], exercise_type: 'barbell' },
  { name: 'Glute Bridge', muscle_group: 'glutes', secondary_muscles: ['legs', 'core'], exercise_type: 'bodyweight' },
  { name: 'Romanian Deadlift', muscle_group: 'glutes', secondary_muscles: ['legs', 'back'], exercise_type: 'barbell' },
  { name: 'Kettlebell Swing', muscle_group: 'glutes', secondary_muscles: ['core', 'back'], exercise_type: 'dumbbell' },
  { name: 'Cable Glute Kickback', muscle_group: 'glutes', secondary_muscles: ['legs'], exercise_type: 'cable' },

  // Core
  { name: 'Plank', muscle_group: 'core', secondary_muscles: ['shoulders'], exercise_type: 'bodyweight' },
  { name: 'Side Plank', muscle_group: 'core', secondary_muscles: ['shoulders'], exercise_type: 'bodyweight' },
  { name: 'Hanging Leg Raise', muscle_group: 'core', secondary_muscles: ['legs'], exercise_type: 'bodyweight' },
  { name: 'Cable Crunch', muscle_group: 'core', secondary_muscles: [], exercise_type: 'cable' },
  { name: 'Russian Twist', muscle_group: 'core', secondary_muscles: [], exercise_type: 'bodyweight' },
  { name: 'Ab Wheel Rollout', muscle_group: 'core', secondary_muscles: ['shoulders'], exercise_type: 'bodyweight' },
  { name: 'Bicycle Crunch', muscle_group: 'core', secondary_muscles: [], exercise_type: 'bodyweight' },
  { name: 'Mountain Climber', muscle_group: 'core', secondary_muscles: ['shoulders'], exercise_type: 'bodyweight' },

  // Cardio
  { name: 'Treadmill Run', muscle_group: 'cardio', secondary_muscles: ['legs'], exercise_type: 'cardio' },
  { name: 'Outdoor Run', muscle_group: 'cardio', secondary_muscles: ['legs'], exercise_type: 'cardio' },
  { name: 'Stationary Bike', muscle_group: 'cardio', secondary_muscles: ['legs'], exercise_type: 'cardio' },
  { name: 'Rowing Machine', muscle_group: 'cardio', secondary_muscles: ['back', 'legs', 'core'], exercise_type: 'cardio' },
  { name: 'Jump Rope', muscle_group: 'cardio', secondary_muscles: ['legs', 'core'], exercise_type: 'cardio' },
  { name: 'Stair Climber', muscle_group: 'cardio', secondary_muscles: ['legs', 'glutes'], exercise_type: 'cardio' },
  { name: 'Elliptical', muscle_group: 'cardio', secondary_muscles: ['legs'], exercise_type: 'cardio' },
  { name: 'Assault Bike', muscle_group: 'cardio', secondary_muscles: ['legs', 'shoulders'], exercise_type: 'cardio' },

  // Full Body
  { name: 'Burpee', muscle_group: 'full_body', secondary_muscles: ['legs', 'core', 'chest'], exercise_type: 'bodyweight' },
  { name: 'Thruster', muscle_group: 'full_body', secondary_muscles: ['legs', 'shoulders', 'core'], exercise_type: 'barbell' },
  { name: 'Clean and Press', muscle_group: 'full_body', secondary_muscles: ['legs', 'shoulders', 'core'], exercise_type: 'barbell' },
  { name: 'Farmer Carry', muscle_group: 'full_body', secondary_muscles: ['core', 'back', 'shoulders'], exercise_type: 'dumbbell' },
  { name: 'Battle Ropes', muscle_group: 'full_body', secondary_muscles: ['shoulders', 'core'], exercise_type: 'cardio' },
  { name: 'Turkish Get-Up', muscle_group: 'full_body', secondary_muscles: ['core', 'shoulders'], exercise_type: 'dumbbell' },
];

async function main() {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    throw new Error('DATABASE_URL environment variable is required');
  }

  const adapter = new PrismaPg({ connectionString: databaseUrl });
  const prisma = new PrismaClient({ adapter });

  try {
    let created = 0;
    for (const exercise of EXERCISES) {
      const existing = await prisma.exercise.findFirst({
        where: { name: exercise.name, is_custom: false },
      });
      if (existing) continue;

      await prisma.exercise.create({
        data: {
          ...exercise,
          is_custom: false,
          created_by_user_id: null,
        },
      });
      created += 1;
    }

    console.log(`Inserted ${created} exercises`);
  } catch (err) {
    console.error('Seed failed:', err);
    throw err;
  } finally {
    await prisma.$disconnect();
  }
}

main();
