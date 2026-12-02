import { z } from 'zod';

export const submitReportSchema = z.object({
  description: z.string().trim().min(10).max(2000),
  location: z.string().trim().max(200).default(''),
  category: z.string().trim().max(100).default(''),
  summary: z.string().trim().max(300).default(''),
  photoPath: z.string().trim().max(500).optional(),
  // Keep the ID field for compatibility with submissions from older clients.
  recipientStaffId: z.string().uuid().nullable().default(null),
  recipientStaffTitle: z.enum(['DOS', 'HT', 'Discipline Master']).nullable().default(null),
}).refine((report) => !(report.recipientStaffId && report.recipientStaffTitle), {
  message: 'Choose either an administrator or a staff role, not both',
  path: ['recipientStaffTitle'],
});
