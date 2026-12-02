import { describe, expect, it } from 'vitest';
import { submitReportSchema } from '@/lib/report-submission';

const description = 'A student needs help.';

describe('report administrator selection', () => {
  it('preserves a selected individual administrator for older clients', () => {
    expect(submitReportSchema.parse({ description, recipientStaffId: '20000000-0000-4000-8000-000000000001' }).recipientStaffId).toBe('20000000-0000-4000-8000-000000000001');
  });
  it('preserves a selected administration role', () => {
    expect(submitReportSchema.parse({ description, recipientStaffTitle: 'HT' }).recipientStaffTitle).toBe('HT');
  });
  it('defaults to notifying all school administrators', () => {
    const report = submitReportSchema.parse({ description });
    expect(report.recipientStaffId).toBeNull();
    expect(report.recipientStaffTitle).toBeNull();
  });
  it('rejects a malformed administrator identifier', () => {
    expect(submitReportSchema.safeParse({ description, recipientStaffId: 'HT' }).success).toBe(false);
  });
  it('rejects unsupported roles and conflicting recipient choices', () => {
    expect(submitReportSchema.safeParse({ description, recipientStaffTitle: 'Teacher' }).success).toBe(false);
    expect(submitReportSchema.safeParse({ description, recipientStaffId: '20000000-0000-4000-8000-000000000001', recipientStaffTitle: 'HT' }).success).toBe(false);
  });
});
