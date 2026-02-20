import { Request } from 'express';

export interface AuthenticatedRequest extends Request {
  user?: {
    id: string;
  };
}

export interface ApiError {
  error: string;
  statusCode: number;
}

export interface PaginationParams {
  limit: number;
  offset: number;
}
