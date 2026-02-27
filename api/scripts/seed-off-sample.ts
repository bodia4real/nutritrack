import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../src/generated/prisma/client';

const OFF_API_BASE = 'https://world.openfoodfacts.org/api/v2/search';
const PAGE_SIZE = 50;
const TOTAL_PRODUCTS = 1000;
const PAGES_NEEDED = Math.ceil(TOTAL_PRODUCTS / PAGE_SIZE);

interface OffNutriments {
  'energy-kcal_100g'?: number;
  'energy_100g'?: number;
  proteins_100g?: number;
  carbohydrates_100g?: number;
  fat_100g?: number;
}

interface OffProduct {
  product_name?: string;
  code?: string;
  brands?: string;
  nutriments?: OffNutriments;
  serving_quantity?: number;
  serving_size?: string;
}

interface OffSearchResponse {
  count?: number;
  page?: number;
  page_size?: number;
  products?: OffProduct[];
}

function toNumber(val: unknown): number {
  if (val == null || val === '') return 0;
  const n = Number(val);
  return Number.isFinite(n) ? Math.max(0, n) : 0;
}

function energyToKcal(nutriments: OffNutriments | undefined): number {
  if (!nutriments) return 0;
  const kcal = nutriments['energy-kcal_100g'];
  if (kcal != null && Number.isFinite(kcal)) return Math.max(0, kcal);
  const kj = nutriments['energy_100g'];
  if (kj != null && Number.isFinite(kj)) return Math.max(0, kj / 4.184);
  return 0;
}

function mapServingSizes(product: OffProduct): Array<{ label: string; grams: number }> {
  const sizes: Array<{ label: string; grams: number }> = [];
  const qty = product.serving_quantity;
  const sizeStr = product.serving_size?.trim();

  if (qty != null && Number.isFinite(qty) && qty > 0 && sizeStr) {
    // Parse common patterns like "100 g", "30 ml", "1 slice"
    const gMatch = sizeStr.match(/(\d+(?:\.\d+)?)\s*g/i);
    if (gMatch) {
      const grams = parseFloat(gMatch[1]) * qty;
      sizes.push({ label: `${qty} ${sizeStr}`, grams });
    } else {
      sizes.push({ label: `${qty} ${sizeStr}`, grams: qty * 100 });
    }
  }
  return sizes;
}

async function main() {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    throw new Error('DATABASE_URL environment variable is required');
  }

  const adapter = new PrismaPg({ connectionString: databaseUrl });
  const prisma = new PrismaClient({ adapter });

  try {
    const allRecords: Array<{
      name: string;
      brand: string | null;
      barcode: string | null;
      source: 'open_food_facts';
      calories_per_100g: number;
      protein_per_100g: number;
      carbs_per_100g: number;
      fat_per_100g: number;
      serving_sizes: Array<{ label: string; grams: number }>;
      is_verified: boolean;
    }> = [];

    for (let page = 1; page <= PAGES_NEEDED; page++) {
      const url = `${OFF_API_BASE}?page_size=${PAGE_SIZE}&page=${page}`;
      const res = await fetch(url);

      if (!res.ok) {
        throw new Error(`Open Food Facts API error: ${res.status} ${res.statusText}`);
      }

      const data = (await res.json()) as OffSearchResponse;
      const products = data.products ?? [];

      for (const p of products) {
        const name = (p.product_name || p.code || '').toString().trim();
        if (!name) continue;

        const nutriments = p.nutriments ?? {};
        const calories = energyToKcal(nutriments);
        const protein = toNumber(nutriments.proteins_100g);
        const carbs = toNumber(nutriments.carbohydrates_100g);
        const fat = toNumber(nutriments.fat_100g);

        allRecords.push({
          name,
          brand: (p.brands ?? '').trim() || null,
          barcode: (p.code ?? '').toString().trim() || null,
          source: 'open_food_facts',
          calories_per_100g: calories,
          protein_per_100g: protein,
          carbs_per_100g: carbs,
          fat_per_100g: fat,
          serving_sizes: mapServingSizes(p),
          is_verified: false,
        });
      }

      if (products.length < PAGE_SIZE) break;
    }

    if (allRecords.length === 0) {
      console.log('No products returned from Open Food Facts API');
      return;
    }

    const result = await prisma.food.createMany({
      data: allRecords,
      skipDuplicates: true,
    });

    console.log(`Inserted ${result.count} Open Food Facts product records`);
  } catch (err) {
    console.error('Seed failed:', err);
    throw err;
  } finally {
    await prisma.$disconnect();
  }
}

main();
