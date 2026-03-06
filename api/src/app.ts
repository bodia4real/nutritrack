import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import morgan from 'morgan';
import { errorHandler } from './middleware/error.middleware';
import healthRoutes from './routes/health.routes';
import authRoutes from './routes/auth.routes';
import userRoutes from './routes/user.routes';
import foodRoutes from './routes/food.routes';
import mealRoutes from './routes/meal.routes';
import favoriteRoutes from './routes/favorite.routes';
import customMealRoutes from './routes/custom-meal.routes';
import subscriptionRoutes from './routes/subscription.routes';
import coachRoutes from './routes/coach.routes';
import deviceRoutes from './routes/device.routes';
import workoutRoutes from './routes/workout.routes';

const app = express();

app.set('etag', false);
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(morgan('dev'));
app.use((_req, res, next) => {
  res.set('Cache-Control', 'no-store');
  next();
});

app.use('/health', healthRoutes);
app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/users', deviceRoutes);
app.use('/api/food', foodRoutes);
app.use('/api/foods', foodRoutes);
app.use('/api/meals', mealRoutes);
app.use('/api/favorites', favoriteRoutes);
app.use('/api/custom-meals', customMealRoutes);
app.use('/api/subscriptions', subscriptionRoutes);
app.use('/api/coach', coachRoutes);
app.use('/api', workoutRoutes);

app.use(errorHandler);

export default app;
