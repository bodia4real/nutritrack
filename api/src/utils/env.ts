import dotenv from 'dotenv';

dotenv.config();

export const env = {
  PORT: parseInt(process.env.PORT || '3000', 10),
  DATABASE_URL: process.env.DATABASE_URL || '',
  JWT_SECRET: process.env.JWT_SECRET || '',
  AI_SERVICE_URL: process.env.AI_SERVICE_URL || 'http://localhost:8001',
  NODE_ENV: process.env.NODE_ENV || 'development',
  APPLE_CLIENT_ID: process.env.APPLE_CLIENT_ID || '',
  GOOGLE_CLIENT_ID: process.env.GOOGLE_CLIENT_ID || '',
  USDA_API_KEY: process.env.USDA_API_KEY || 'DEMO_KEY',
};
