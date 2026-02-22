export interface UserProfile {
  age: number;
  weight_kg: number;
  height_cm: number;
  activity_level: 'sedentary' | 'lightly_active' | 'moderately_active' | 'very_active';
  goal: 'lose_weight' | 'build_muscle';
  gender?: 'male' | 'female';
}

export interface Targets {
  daily_calories: number;
  protein_g: number;
  carbs_g: number;
  fat_g: number;
}

const ACTIVITY_MULTIPLIERS: Record<string, number> = {
  sedentary: 1.2,
  lightly_active: 1.375,
  moderately_active: 1.55,
  very_active: 1.725,
};

export function calculateTargets(profile: UserProfile): Targets {
  // Mifflin-St Jeor equation
  // Uses a unisex average offset (-78) when gender is not specified
  const genderOffset =
    profile.gender === 'male' ? 5 : profile.gender === 'female' ? -161 : -78;

  const bmr =
    10 * profile.weight_kg +
    6.25 * profile.height_cm -
    5 * profile.age +
    genderOffset;

  const activityMultiplier = ACTIVITY_MULTIPLIERS[profile.activity_level] ?? 1.2;
  let tdee = bmr * activityMultiplier;

  if (profile.goal === 'lose_weight') {
    tdee -= 500;
  } else if (profile.goal === 'build_muscle') {
    tdee += 300;
  }

  const daily_calories = Math.round(tdee);

  // Protein: 2g per kg bodyweight
  const protein_g = Math.round(profile.weight_kg * 2);
  const protein_calories = protein_g * 4;

  // Fat: 25% of total calories
  const fat_calories = daily_calories * 0.25;
  const fat_g = Math.round(fat_calories / 9);

  // Carbs: remainder
  const carbs_calories = daily_calories - protein_calories - fat_calories;
  const carbs_g = Math.round(Math.max(0, carbs_calories) / 4);

  return { daily_calories, protein_g, carbs_g, fat_g };
}
