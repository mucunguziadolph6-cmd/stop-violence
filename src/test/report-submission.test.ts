import { describe, expect, it } from 'vitest';
import { submitReportSchema } from '@/lib/report-submission';

describe('report administrator selection', () => {
  it('preserves the selected administrator when submitting a report', () => {
    expect(submitReportSchema.parse({ description: 'A student needs help.', recipientStaffId: '20000000-0000-4000-8000-000000000001' }).recipientStaffId).toBe('20000000-0000-4000-8000-000000000001');
  });
  it('defaults to notifying all school administrators', () => {
    expect(submitReportSchema.parse({ description: 'A student needs help.' }).recipientStaffId).toBeNull();
  });
  it('rejects a malformed administrator identifier', () => {
    expect(submitReportSchema.safeParse({ description: 'A student needs help.', recipientStaffId: 'HT' }).success).toBe(false);
  });
});