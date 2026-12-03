import { useEffect, useState } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { Button } from '@/components/ui/button';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { STAFF_TITLES, STAFF_TITLE_LABELS } from '@/components/school-panel';

type Recipient = { user_id: string; staff_title: string };

export function ReportRecipientSelect({ userId, value, onChange }: {
  userId: string;
  value: string | null;
  onChange: (value: string | null) => void;
}) {
  const [recipients, setRecipients] = useState<Recipient[]>([]);
  const [student, setStudent] = useState(false);
  const [status, setStatus] = useState<'loading' | 'ready' | 'error'>('loading');
  const [retry, setRetry] = useState(0);

  useEffect(() => {
    let active = true;
    setStatus('loading');
    onChange(null);
    void Promise.all([
      supabase.from('school_memberships').select('member_role,status').eq('user_id', userId).maybeSingle(),
      supabase.rpc('list_school_report_recipients'),
    ]).then(([membership, result]) => {
      if (!active) return;
      setStudent(membership.data?.member_role === 'student' && membership.data.status === 'approved');
      if (membership.error || result.error) { setStatus('error'); return; }
      setRecipients(result.data ?? []);
      setStatus('ready');
    }).catch(() => { if (active) setStatus('error'); });
    return () => { active = false; };
  }, [userId, onChange, retry]);

  if (status === 'error') return <div className="text-sm text-destructive">Could not load school administrators. <Button type="button" variant="outline" size="sm" onClick={() => setRetry((n) => n + 1)}>Try again</Button></div>;
  if (status === 'loading') return <p className="text-sm text-muted-foreground">Loading school administrators…</p>;
  if (!student) return null;

  const availableTitles = STAFF_TITLES;

  return <div className="space-y-2">
    <label htmlFor="report-recipient" className="block text-sm font-medium">Send to administrator</label>
    <Select value={value ?? 'all'} onValueChange={(title) => onChange(title === 'all' ? null : title)}>
      <SelectTrigger id="report-recipient" className="bg-card"><SelectValue /></SelectTrigger>
      <SelectContent>
        <SelectItem value="all">All school administrators</SelectItem>
        {availableTitles.map((title) => <SelectItem key={title} value={title}>
          {STAFF_TITLE_LABELS[title] ?? title}
        </SelectItem>)}
      </SelectContent>
    </Select>
    {!recipients.length && <p className="text-xs text-muted-foreground">Your school has no approved administrators yet. You can still save your report.</p>}
    {!!value && <p className="text-xs text-muted-foreground">{recipients.some((r) => r.staff_title === value) ? `All approved ${STAFF_TITLE_LABELS[value] ?? value} at your school will be notified.` : `No approved ${STAFF_TITLE_LABELS[value] ?? value} yet — your report is saved and they will see it once approved.`}</p>}
  </div>;
}
