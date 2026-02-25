import app from './app';
import { env } from './utils/env';

app.listen(env.PORT, () => {
  console.log(`NutriTrack API running on port ${env.PORT}`);
});
