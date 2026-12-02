import { z } from 'zod';

export const submitReportSchema = z.object({
  description: z.string().trim().min(10).max(2000),
  location: z.string().trim().max(200).default(''),
  category: z.string().trim().max(100).default(''),
  summary: z.string().trim().max(300).default(''),
  photoPath: z.string().trim().max(500).optional(),
  recipientStaffId: z.string().uuid().nullable().default(null),
});