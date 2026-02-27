import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../src/generated/prisma/client';

const USDA_API_URL = 'https://api.nal.usda.gov/fdc/v1/foods/list';
const API_KEY = process.env.USDA_API_KEY || 'DEMO_KEY';
const PAGE_SIZE = 200;

// USDA nutrient IDs
const NUTRIENT_IDS = {
  ENERGY_KCAL: 1008,
  PROTEIN: 1003,
  TOTAL_FAT: 1004,
  CARBOHYDRATES: 1005,
} as const;

interface UsdaFoodNutrient {
  nutrientId?: number;
  nutrientName?: string;
  value?: number;
  unitName?: string;
}

interface UsdaFood {
  fdcId?: number;
  description?: string;
  foodNutrients?: UsdaFoodNutrient[];
  foodPortions?: Array<{
    modifier?: string;
    gramWeight?: number;
    portionDescription?: string;
  }>;
}

function getNutrientValue(nutrients: UsdaFoodNutrient[] | undefined, nutrientId: number): number {
  if (!nutrients?.length) return 0;
  const nutrient = nutrients.find((n) => n.nutrientId === nutrientId);
  return nutrient?.value ?? 0;
}

function mapServingSizes(portions: UsdaFood['foodPortions']): Array<{ label: string; grams: number }> {
  if (!portions?.length) return [];
  return portions
    .filter((p) => p.gramWeight != null && p.gramWeight > 0)
    .map((p) => ({
      label: p.portionDescription || p.modifier || `${p.gramWeight}g`,
      grams: p.gramWeight!,
    }));
}

async function main() {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    throw new Error('DATABASE_URL environment variable is required');
  }

  const adapter = new PrismaPg({ connectionString: databaseUrl });
  const prisma = new PrismaClient({ adapter });

  try {
    const url = `${USDA_API_URL}?api_key=${API_KEY}&pageSize=${PAGE_SIZE}&pageNumber=1`;
    const res = await fetch(url);

    if (!res.ok) {
      throw new Error(`USDA API error: ${res.status} ${res.statusText}`);
    }

    const raw = (await res.json()) as UsdaFood[] | { foods?: UsdaFood[]; data?: UsdaFood[] };
    const foods: UsdaFood[] = Array.isArray(raw)
      ? raw
      : (raw?.foods ?? raw?.data ?? []);
    if (foods.length === 0) {
      console.log('No foods returned from USDA API');
      return;
    }

    const records = foods
      .filter((f) => f.description?.trim())
      .map((f) => {
        const nutrients = f.foodNutrients ?? [];
        const calories = getNutrientValue(nutrients, NUTRIENT_IDS.ENERGY_KCAL);
        const protein = getNutrientValue(nutrients, NUTRIENT_IDS.PROTEIN);
        const carbs = getNutrientValue(nutrients, NUTRIENT_IDS.CARBOHYDRATES);
        const fat = getNutrientValue(nutrients, NUTRIENT_IDS.TOTAL_FAT);

        return {
          name: f.description!.trim(),
          brand: null,
          barcode: null,
          source: 'usda' as const,
          calories_per_100g: calories,
          protein_per_100g: protein,
          carbs_per_100g: carbs,
          fat_per_100g: fat,
          serving_sizes: mapServingSizes(f.foodPortions),
          is_verified: true,
        };
      });

    const result = await prisma.food.createMany({
      data: records,
      skipDuplicates: true,
    });

    console.log(`Inserted ${result.count} USDA food records`);
  } catch (err) {
    console.error('Seed failed:', err);
    throw err;
  } finally {
    await prisma.$disconnect();
  }
}

main();
