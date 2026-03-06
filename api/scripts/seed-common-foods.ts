import 'dotenv/config';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../src/generated/prisma/client';

const foods = [
  // Proteins
  { name: 'Chicken Breast', brand: null, barcode: '0049834730221', source: 'usda' as const, calories_per_100g: 165, protein_per_100g: 31, carbs_per_100g: 0, fat_per_100g: 3.6, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 120, serving_unit: 'g' },
  { name: 'Salmon Fillet', brand: null, barcode: '0075457201003', source: 'usda' as const, calories_per_100g: 208, protein_per_100g: 20, carbs_per_100g: 0, fat_per_100g: 13, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 150, serving_unit: 'g' },
  { name: 'Ground Beef 85% Lean', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 215, protein_per_100g: 26, carbs_per_100g: 0, fat_per_100g: 13, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 113, serving_unit: 'g' },
  { name: 'Turkey Breast Sliced', brand: 'Boar\'s Head', barcode: '0042421000014', source: 'usda' as const, calories_per_100g: 104, protein_per_100g: 18, carbs_per_100g: 2, fat_per_100g: 2, fiber_per_100g: 0, sugar_per_100g: 1, serving_size: 56, serving_unit: 'g' },
  { name: 'Tuna in Water', brand: 'StarKist', barcode: '0080000512505', source: 'usda' as const, calories_per_100g: 116, protein_per_100g: 26, carbs_per_100g: 0, fat_per_100g: 0.8, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 85, serving_unit: 'g' },
  { name: 'Shrimp', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 99, protein_per_100g: 24, carbs_per_100g: 0.2, fat_per_100g: 0.3, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 85, serving_unit: 'g' },
  { name: 'Pork Tenderloin', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 143, protein_per_100g: 26, carbs_per_100g: 0, fat_per_100g: 3.5, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 113, serving_unit: 'g' },
  { name: 'Tofu Firm', brand: 'House Foods', barcode: '0076371030049', source: 'usda' as const, calories_per_100g: 76, protein_per_100g: 8, carbs_per_100g: 1.9, fat_per_100g: 4.8, fiber_per_100g: 0.3, sugar_per_100g: 0.6, serving_size: 85, serving_unit: 'g' },

  // Eggs & Dairy
  { name: 'Whole Egg', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 155, protein_per_100g: 13, carbs_per_100g: 1.1, fat_per_100g: 11, fiber_per_100g: 0, sugar_per_100g: 1.1, serving_size: 50, serving_unit: 'g' },
  { name: 'Egg White', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 52, protein_per_100g: 11, carbs_per_100g: 0.7, fat_per_100g: 0.2, fiber_per_100g: 0, sugar_per_100g: 0.7, serving_size: 33, serving_unit: 'g' },
  { name: 'Greek Yogurt 0%', brand: 'Fage', barcode: '0689544001201', source: 'usda' as const, calories_per_100g: 59, protein_per_100g: 10, carbs_per_100g: 3.6, fat_per_100g: 0.4, fiber_per_100g: 0, sugar_per_100g: 3.2, serving_size: 170, serving_unit: 'g' },
  { name: 'Greek Yogurt 2%', brand: 'Chobani', barcode: '0894700010045', source: 'open_food_facts' as const, calories_per_100g: 73, protein_per_100g: 9, carbs_per_100g: 4, fat_per_100g: 2.5, fiber_per_100g: 0, sugar_per_100g: 4, serving_size: 150, serving_unit: 'g' },
  { name: 'Cottage Cheese 2%', brand: 'Daisy', barcode: '0070480060121', source: 'usda' as const, calories_per_100g: 81, protein_per_100g: 11, carbs_per_100g: 3.4, fat_per_100g: 2.3, fiber_per_100g: 0, sugar_per_100g: 3.4, serving_size: 113, serving_unit: 'g' },
  { name: 'Whole Milk', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 61, protein_per_100g: 3.2, carbs_per_100g: 4.8, fat_per_100g: 3.3, fiber_per_100g: 0, sugar_per_100g: 5, serving_size: 244, serving_unit: 'ml' },
  { name: 'Cheddar Cheese', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 403, protein_per_100g: 25, carbs_per_100g: 1.3, fat_per_100g: 33, fiber_per_100g: 0, sugar_per_100g: 0.5, serving_size: 28, serving_unit: 'g' },
  { name: 'Mozzarella Cheese', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 280, protein_per_100g: 28, carbs_per_100g: 3.1, fat_per_100g: 17, fiber_per_100g: 0, sugar_per_100g: 1.2, serving_size: 28, serving_unit: 'g' },
  { name: 'Whey Protein Powder', brand: 'Optimum Nutrition', barcode: '0748927028614', source: 'open_food_facts' as const, calories_per_100g: 375, protein_per_100g: 78, carbs_per_100g: 6.3, fat_per_100g: 3.1, fiber_per_100g: 0, sugar_per_100g: 3.1, serving_size: 32, serving_unit: 'g' },

  // Grains & Carbs
  { name: 'White Rice Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 130, protein_per_100g: 2.7, carbs_per_100g: 28, fat_per_100g: 0.3, fiber_per_100g: 0.4, sugar_per_100g: 0, serving_size: 158, serving_unit: 'g' },
  { name: 'Brown Rice Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 123, protein_per_100g: 2.7, carbs_per_100g: 26, fat_per_100g: 1, fiber_per_100g: 1.6, sugar_per_100g: 0.4, serving_size: 158, serving_unit: 'g' },
  { name: 'Oatmeal Dry', brand: 'Quaker', barcode: '0030000010105', source: 'usda' as const, calories_per_100g: 379, protein_per_100g: 13, carbs_per_100g: 68, fat_per_100g: 6.5, fiber_per_100g: 10, sugar_per_100g: 1, serving_size: 40, serving_unit: 'g' },
  { name: 'Whole Wheat Bread', brand: "Dave's Killer Bread", barcode: '0013764037595', source: 'open_food_facts' as const, calories_per_100g: 250, protein_per_100g: 12, carbs_per_100g: 42, fat_per_100g: 4.5, fiber_per_100g: 5, sugar_per_100g: 5, serving_size: 45, serving_unit: 'g' },
  { name: 'White Bread', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 265, protein_per_100g: 9, carbs_per_100g: 49, fat_per_100g: 3.2, fiber_per_100g: 2.7, sugar_per_100g: 5, serving_size: 28, serving_unit: 'g' },
  { name: 'Pasta Cooked', brand: 'Barilla', barcode: '0076808006803', source: 'usda' as const, calories_per_100g: 157, protein_per_100g: 5.8, carbs_per_100g: 31, fat_per_100g: 0.9, fiber_per_100g: 1.8, sugar_per_100g: 0.6, serving_size: 140, serving_unit: 'g' },
  { name: 'Quinoa Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 120, protein_per_100g: 4.4, carbs_per_100g: 21, fat_per_100g: 1.9, fiber_per_100g: 2.8, sugar_per_100g: 0.9, serving_size: 185, serving_unit: 'g' },
  { name: 'Sweet Potato Baked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 90, protein_per_100g: 2, carbs_per_100g: 21, fat_per_100g: 0.1, fiber_per_100g: 3.3, sugar_per_100g: 6.5, serving_size: 130, serving_unit: 'g' },
  { name: 'Russet Potato Baked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 97, protein_per_100g: 2.5, carbs_per_100g: 21, fat_per_100g: 0.1, fiber_per_100g: 2.2, sugar_per_100g: 1.1, serving_size: 173, serving_unit: 'g' },
  { name: 'Tortilla Flour', brand: 'Mission', barcode: '0073731071069', source: 'open_food_facts' as const, calories_per_100g: 312, protein_per_100g: 8.3, carbs_per_100g: 51, fat_per_100g: 8.3, fiber_per_100g: 2.1, sugar_per_100g: 2.1, serving_size: 48, serving_unit: 'g' },

  // Fruits
  { name: 'Banana', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 89, protein_per_100g: 1.1, carbs_per_100g: 23, fat_per_100g: 0.3, fiber_per_100g: 2.6, sugar_per_100g: 12, serving_size: 118, serving_unit: 'g' },
  { name: 'Apple', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 52, protein_per_100g: 0.3, carbs_per_100g: 14, fat_per_100g: 0.2, fiber_per_100g: 2.4, sugar_per_100g: 10, serving_size: 182, serving_unit: 'g' },
  { name: 'Strawberries', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 32, protein_per_100g: 0.7, carbs_per_100g: 7.7, fat_per_100g: 0.3, fiber_per_100g: 2, sugar_per_100g: 4.9, serving_size: 152, serving_unit: 'g' },
  { name: 'Blueberries', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 57, protein_per_100g: 0.7, carbs_per_100g: 14, fat_per_100g: 0.3, fiber_per_100g: 2.4, sugar_per_100g: 10, serving_size: 148, serving_unit: 'g' },
  { name: 'Orange', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 47, protein_per_100g: 0.9, carbs_per_100g: 12, fat_per_100g: 0.1, fiber_per_100g: 2.4, sugar_per_100g: 9.4, serving_size: 131, serving_unit: 'g' },
  { name: 'Avocado', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 160, protein_per_100g: 2, carbs_per_100g: 8.5, fat_per_100g: 15, fiber_per_100g: 6.7, sugar_per_100g: 0.7, serving_size: 68, serving_unit: 'g' },
  { name: 'Grapes Red', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 69, protein_per_100g: 0.7, carbs_per_100g: 18, fat_per_100g: 0.2, fiber_per_100g: 0.9, sugar_per_100g: 16, serving_size: 151, serving_unit: 'g' },
  { name: 'Mango', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 60, protein_per_100g: 0.8, carbs_per_100g: 15, fat_per_100g: 0.4, fiber_per_100g: 1.6, sugar_per_100g: 14, serving_size: 165, serving_unit: 'g' },

  // Vegetables
  { name: 'Broccoli', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 34, protein_per_100g: 2.8, carbs_per_100g: 7, fat_per_100g: 0.4, fiber_per_100g: 2.6, sugar_per_100g: 1.7, serving_size: 91, serving_unit: 'g' },
  { name: 'Spinach Raw', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 23, protein_per_100g: 2.9, carbs_per_100g: 3.6, fat_per_100g: 0.4, fiber_per_100g: 2.2, sugar_per_100g: 0.4, serving_size: 30, serving_unit: 'g' },
  { name: 'Tomato', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 18, protein_per_100g: 0.9, carbs_per_100g: 3.9, fat_per_100g: 0.2, fiber_per_100g: 1.2, sugar_per_100g: 2.6, serving_size: 123, serving_unit: 'g' },
  { name: 'Carrot', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 41, protein_per_100g: 0.9, carbs_per_100g: 10, fat_per_100g: 0.2, fiber_per_100g: 2.8, sugar_per_100g: 4.7, serving_size: 61, serving_unit: 'g' },
  { name: 'Bell Pepper Red', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 31, protein_per_100g: 1, carbs_per_100g: 6, fat_per_100g: 0.3, fiber_per_100g: 2.1, sugar_per_100g: 4.2, serving_size: 119, serving_unit: 'g' },
  { name: 'Cucumber', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 15, protein_per_100g: 0.7, carbs_per_100g: 3.6, fat_per_100g: 0.1, fiber_per_100g: 0.5, sugar_per_100g: 1.7, serving_size: 52, serving_unit: 'g' },
  { name: 'Kale', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 49, protein_per_100g: 4.3, carbs_per_100g: 9, fat_per_100g: 0.9, fiber_per_100g: 3.6, sugar_per_100g: 2.3, serving_size: 67, serving_unit: 'g' },
  { name: 'Mixed Salad Greens', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 17, protein_per_100g: 1.6, carbs_per_100g: 3.1, fat_per_100g: 0.2, fiber_per_100g: 1.8, sugar_per_100g: 0.8, serving_size: 85, serving_unit: 'g' },

  // Nuts & Seeds
  { name: 'Almonds', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 579, protein_per_100g: 21, carbs_per_100g: 22, fat_per_100g: 50, fiber_per_100g: 12, sugar_per_100g: 4.4, serving_size: 28, serving_unit: 'g' },
  { name: 'Peanut Butter', brand: 'Jif', barcode: '0051500255162', source: 'open_food_facts' as const, calories_per_100g: 588, protein_per_100g: 25, carbs_per_100g: 20, fat_per_100g: 50, fiber_per_100g: 6, sugar_per_100g: 10, serving_size: 32, serving_unit: 'g' },
  { name: 'Walnuts', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 654, protein_per_100g: 15, carbs_per_100g: 14, fat_per_100g: 65, fiber_per_100g: 6.7, sugar_per_100g: 2.6, serving_size: 28, serving_unit: 'g' },
  { name: 'Chia Seeds', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 486, protein_per_100g: 17, carbs_per_100g: 42, fat_per_100g: 31, fiber_per_100g: 34, sugar_per_100g: 0, serving_size: 28, serving_unit: 'g' },
  { name: 'Cashews', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 553, protein_per_100g: 18, carbs_per_100g: 30, fat_per_100g: 44, fiber_per_100g: 3.3, sugar_per_100g: 5.9, serving_size: 28, serving_unit: 'g' },

  // Fats & Oils
  { name: 'Olive Oil', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 884, protein_per_100g: 0, carbs_per_100g: 0, fat_per_100g: 100, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 14, serving_unit: 'ml' },
  { name: 'Butter', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 717, protein_per_100g: 0.9, carbs_per_100g: 0.1, fat_per_100g: 81, fiber_per_100g: 0, sugar_per_100g: 0.1, serving_size: 14, serving_unit: 'g' },
  { name: 'Coconut Oil', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 862, protein_per_100g: 0, carbs_per_100g: 0, fat_per_100g: 100, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 14, serving_unit: 'ml' },

  // Legumes
  { name: 'Black Beans Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 132, protein_per_100g: 8.9, carbs_per_100g: 24, fat_per_100g: 0.5, fiber_per_100g: 8.7, sugar_per_100g: 0.3, serving_size: 172, serving_unit: 'g' },
  { name: 'Chickpeas Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 164, protein_per_100g: 8.9, carbs_per_100g: 27, fat_per_100g: 2.6, fiber_per_100g: 7.6, sugar_per_100g: 4.8, serving_size: 164, serving_unit: 'g' },
  { name: 'Lentils Cooked', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 116, protein_per_100g: 9, carbs_per_100g: 20, fat_per_100g: 0.4, fiber_per_100g: 7.9, sugar_per_100g: 1.8, serving_size: 198, serving_unit: 'g' },
  { name: 'Hummus', brand: 'Sabra', barcode: '0030000318723', source: 'open_food_facts' as const, calories_per_100g: 177, protein_per_100g: 5, carbs_per_100g: 15, fat_per_100g: 11, fiber_per_100g: 4, sugar_per_100g: 0.4, serving_size: 28, serving_unit: 'g' },

  // Beverages
  { name: 'Orange Juice', brand: 'Tropicana', barcode: '0048500300190', source: 'open_food_facts' as const, calories_per_100g: 45, protein_per_100g: 0.7, carbs_per_100g: 10, fat_per_100g: 0.2, fiber_per_100g: 0.2, sugar_per_100g: 8.4, serving_size: 240, serving_unit: 'ml' },
  { name: 'Almond Milk Unsweetened', brand: 'Silk', barcode: '0025293001893', source: 'open_food_facts' as const, calories_per_100g: 13, protein_per_100g: 0.4, carbs_per_100g: 0.3, fat_per_100g: 1, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 240, serving_unit: 'ml' },
  { name: 'Oat Milk', brand: 'Oatly', barcode: '7394376615894', source: 'open_food_facts' as const, calories_per_100g: 42, protein_per_100g: 0.3, carbs_per_100g: 6.7, fat_per_100g: 1.5, fiber_per_100g: 0.8, sugar_per_100g: 4.2, serving_size: 240, serving_unit: 'ml' },
  { name: 'Coffee Black', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 2, protein_per_100g: 0.3, carbs_per_100g: 0, fat_per_100g: 0, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 237, serving_unit: 'ml' },

  // Snacks & Prepared
  { name: 'Protein Bar', brand: 'Quest', barcode: '0888849000036', source: 'open_food_facts' as const, calories_per_100g: 339, protein_per_100g: 34, carbs_per_100g: 39, fat_per_100g: 8.5, fiber_per_100g: 25, sugar_per_100g: 1.7, serving_size: 60, serving_unit: 'g' },
  { name: 'Granola Bar', brand: 'Nature Valley', barcode: '0016000275850', source: 'open_food_facts' as const, calories_per_100g: 471, protein_per_100g: 7.1, carbs_per_100g: 64, fat_per_100g: 20, fiber_per_100g: 3.6, sugar_per_100g: 26, serving_size: 42, serving_unit: 'g' },
  { name: 'Dark Chocolate 70%', brand: 'Lindt', barcode: '3046920028721', source: 'open_food_facts' as const, calories_per_100g: 545, protein_per_100g: 8, carbs_per_100g: 40, fat_per_100g: 38, fiber_per_100g: 8, sugar_per_100g: 28, serving_size: 40, serving_unit: 'g' },
  { name: 'Trail Mix', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 462, protein_per_100g: 13, carbs_per_100g: 45, fat_per_100g: 29, fiber_per_100g: 4.5, sugar_per_100g: 31, serving_size: 40, serving_unit: 'g' },
  { name: 'Rice Cakes', brand: 'Quaker', barcode: '0030000311387', source: 'open_food_facts' as const, calories_per_100g: 387, protein_per_100g: 8.1, carbs_per_100g: 81, fat_per_100g: 2.8, fiber_per_100g: 3.6, sugar_per_100g: 0, serving_size: 9, serving_unit: 'g' },
  { name: 'Popcorn Air-popped', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 387, protein_per_100g: 13, carbs_per_100g: 78, fat_per_100g: 4.5, fiber_per_100g: 15, sugar_per_100g: 0.9, serving_size: 28, serving_unit: 'g' },

  // Condiments & Sauces
  { name: 'Honey', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 304, protein_per_100g: 0.3, carbs_per_100g: 82, fat_per_100g: 0, fiber_per_100g: 0.2, sugar_per_100g: 82, serving_size: 21, serving_unit: 'g' },
  { name: 'Maple Syrup', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 260, protein_per_100g: 0, carbs_per_100g: 67, fat_per_100g: 0, fiber_per_100g: 0, sugar_per_100g: 60, serving_size: 30, serving_unit: 'ml' },
  { name: 'Soy Sauce', brand: 'Kikkoman', barcode: '0041390000126', source: 'open_food_facts' as const, calories_per_100g: 53, protein_per_100g: 8.1, carbs_per_100g: 4.9, fat_per_100g: 0, fiber_per_100g: 0.8, sugar_per_100g: 0.4, serving_size: 15, serving_unit: 'ml' },
  { name: 'Salsa', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 36, protein_per_100g: 1.5, carbs_per_100g: 7, fat_per_100g: 0.2, fiber_per_100g: 1.8, sugar_per_100g: 4, serving_size: 36, serving_unit: 'g' },
  { name: 'Ketchup', brand: 'Heinz', barcode: '0013000006064', source: 'open_food_facts' as const, calories_per_100g: 112, protein_per_100g: 1.7, carbs_per_100g: 26, fat_per_100g: 0.1, fiber_per_100g: 0.3, sugar_per_100g: 22, serving_size: 17, serving_unit: 'g' },
  { name: 'Mayonnaise', brand: 'Hellmann\'s', barcode: '0048001213524', source: 'open_food_facts' as const, calories_per_100g: 680, protein_per_100g: 1, carbs_per_100g: 1, fat_per_100g: 75, fiber_per_100g: 0, sugar_per_100g: 1, serving_size: 13, serving_unit: 'g' },

  // Popular branded items
  { name: 'Coca-Cola', brand: 'Coca-Cola', barcode: '0049000006346', source: 'open_food_facts' as const, calories_per_100g: 42, protein_per_100g: 0, carbs_per_100g: 11, fat_per_100g: 0, fiber_per_100g: 0, sugar_per_100g: 11, serving_size: 355, serving_unit: 'ml' },
  { name: 'Coca-Cola Zero', brand: 'Coca-Cola', barcode: '0049000042566', source: 'open_food_facts' as const, calories_per_100g: 0, protein_per_100g: 0, carbs_per_100g: 0, fat_per_100g: 0, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 355, serving_unit: 'ml' },
  { name: 'Pepperoni Pizza Slice', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 266, protein_per_100g: 11, carbs_per_100g: 30, fat_per_100g: 11, fiber_per_100g: 2.1, sugar_per_100g: 3.6, serving_size: 107, serving_unit: 'g' },
  { name: 'Cheeseburger', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 263, protein_per_100g: 15, carbs_per_100g: 24, fat_per_100g: 12, fiber_per_100g: 1.3, sugar_per_100g: 5.3, serving_size: 156, serving_unit: 'g' },
  { name: 'French Fries', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 312, protein_per_100g: 3.4, carbs_per_100g: 41, fat_per_100g: 15, fiber_per_100g: 3.8, sugar_per_100g: 0.3, serving_size: 117, serving_unit: 'g' },
  { name: 'Sushi Salmon Roll', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 150, protein_per_100g: 6, carbs_per_100g: 21, fat_per_100g: 4.5, fiber_per_100g: 0.8, sugar_per_100g: 3, serving_size: 150, serving_unit: 'g' },
  { name: 'Caesar Salad', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 127, protein_per_100g: 5, carbs_per_100g: 5.2, fat_per_100g: 10, fiber_per_100g: 1.2, sugar_per_100g: 1, serving_size: 200, serving_unit: 'g' },
  { name: 'Burrito Chicken', brand: 'Chipotle', barcode: null, source: 'usda' as const, calories_per_100g: 155, protein_per_100g: 9, carbs_per_100g: 17, fat_per_100g: 6, fiber_per_100g: 2, sugar_per_100g: 1, serving_size: 350, serving_unit: 'g' },

  // Breakfast
  { name: 'Scrambled Eggs', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 148, protein_per_100g: 10, carbs_per_100g: 1.6, fat_per_100g: 11, fiber_per_100g: 0, sugar_per_100g: 1.4, serving_size: 100, serving_unit: 'g' },
  { name: 'Pancake', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 227, protein_per_100g: 6.4, carbs_per_100g: 28, fat_per_100g: 10, fiber_per_100g: 1, sugar_per_100g: 7, serving_size: 77, serving_unit: 'g' },
  { name: 'Bacon', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 541, protein_per_100g: 37, carbs_per_100g: 1.4, fat_per_100g: 42, fiber_per_100g: 0, sugar_per_100g: 0, serving_size: 8, serving_unit: 'g' },
  { name: 'Cereal Corn Flakes', brand: 'Kellogg\'s', barcode: '0038000199086', source: 'open_food_facts' as const, calories_per_100g: 357, protein_per_100g: 7.5, carbs_per_100g: 84, fat_per_100g: 0.4, fiber_per_100g: 3.3, sugar_per_100g: 8, serving_size: 30, serving_unit: 'g' },
  { name: 'Bagel Plain', brand: null, barcode: null, source: 'usda' as const, calories_per_100g: 257, protein_per_100g: 10, carbs_per_100g: 50, fat_per_100g: 1.6, fiber_per_100g: 2.1, sugar_per_100g: 5.6, serving_size: 105, serving_unit: 'g' },
  { name: 'Cream Cheese', brand: 'Philadelphia', barcode: '0021000000920', source: 'open_food_facts' as const, calories_per_100g: 342, protein_per_100g: 5.9, carbs_per_100g: 4.1, fat_per_100g: 34, fiber_per_100g: 0, sugar_per_100g: 3.5, serving_size: 28, serving_unit: 'g' },
];

async function main() {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) throw new Error('DATABASE_URL is required');

  const adapter = new PrismaPg({ connectionString: databaseUrl });
  const prisma = new PrismaClient({ adapter });

  try {
    const result = await prisma.food.createMany({
      data: foods.map(f => ({
        ...f,
        serving_sizes: [],
        is_verified: true,
      })),
      skipDuplicates: true,
    });
    console.log(`Seeded ${result.count} common foods`);
  } finally {
    await prisma.$disconnect();
  }
}

main();
