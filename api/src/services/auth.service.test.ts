import { hashPassword, comparePassword, generateToken, verifyToken } from './auth.service';

describe('auth.service', () => {
  describe('hashPassword / comparePassword', () => {
    it('should hash and verify a password', async () => {
      const password = 'mySecurePassword123';
      const hash = await hashPassword(password);

      expect(hash).not.toBe(password);
      expect(await comparePassword(password, hash)).toBe(true);
    });

    it('should reject an incorrect password', async () => {
      const hash = await hashPassword('correctPassword');
      expect(await comparePassword('wrongPassword', hash)).toBe(false);
    });
  });

  describe('generateToken / verifyToken', () => {
    it('should generate a valid JWT and verify it', () => {
      const userId = 'test-user-id-123';
      const token = generateToken(userId);

      expect(typeof token).toBe('string');

      const payload = verifyToken(token);
      expect(payload.sub).toBe(userId);
      expect(payload.iat).toBeDefined();
      expect(payload.exp).toBeDefined();
    });

    it('should reject an invalid token', () => {
      expect(() => verifyToken('invalid-token')).toThrow();
    });
  });
});
