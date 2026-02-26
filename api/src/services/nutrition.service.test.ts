import { calculateTargets, UserProfile } from './nutrition.service';

describe('nutrition.service', () => {
  describe('calculateTargets', () => {
    it('should calculate targets for a male wanting to lose weight', () => {
      const profile: UserProfile = {
        age: 30,
        weight_kg: 80,
        height_cm: 180,
        activity_level: 'moderately_active',
        goal: 'lose_weight',
        gender: 'male',
      };

      const targets = calculateTargets(profile);

      // BMR = 10*80 + 6.25*180 - 5*30 + 5 = 800 + 1125 - 150 + 5 = 1780
      // TDEE = 1780 * 1.55 = 2759
      // Goal adjustment: 2759 - 500 = 2259
      expect(targets.daily_calories).toBe(2259);
      expect(targets.protein_g).toBe(160); // 80 * 2
      expect(targets.fat_g).toBe(63); // round(2259 * 0.25 / 9)
      expect(targets.carbs_g).toBeGreaterThan(0);
    });

    it('should calculate targets for a female wanting to build muscle', () => {
      const profile: UserProfile = {
        age: 25,
        weight_kg: 60,
        height_cm: 165,
        activity_level: 'very_active',
        goal: 'build_muscle',
        gender: 'female',
      };

      const targets = calculateTargets(profile);

      // BMR = 10*60 + 6.25*165 - 5*25 - 161 = 600 + 1031.25 - 125 - 161 = 1345.25
      // TDEE = 1345.25 * 1.725 = 2320.56
      // Goal: +300 = 2620.56 → 2621
      expect(targets.daily_calories).toBe(2621);
      expect(targets.protein_g).toBe(120); // 60 * 2
    });

    it('should use unisex offset when gender is not specified', () => {
      const profile: UserProfile = {
        age: 30,
        weight_kg: 70,
        height_cm: 170,
        activity_level: 'sedentary',
        goal: 'lose_weight',
      };

      const targets = calculateTargets(profile);

      // BMR = 10*70 + 6.25*170 - 5*30 + (-78) = 700 + 1062.5 - 150 - 78 = 1534.5
      // TDEE = 1534.5 * 1.2 = 1841.4
      // Goal: -500 = 1341.4 → 1341
      expect(targets.daily_calories).toBe(1341);
    });
  });
});
