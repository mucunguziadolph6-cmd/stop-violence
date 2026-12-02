ALTER TABLE public.reports ADD COLUMN recipient_staff_id uuid;
COMMENT ON COLUMN public.reports.recipient_staff_id IS 'Selected approved school administrator; NULL notifies all approved school administrators. Does not change existing report visibility.';
CREATE OR REPLACE FUNCTION public.list_school_report_recipients()
RETURNS TABLE(user_id uuid, staff_title text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
 SELECT staff.user_id, staff.staff_title FROM public.school_memberships staff
 JOIN public.school_memberships student ON student.school_id = staff.school_id
 WHERE student.user_id = auth.uid() AND student.member_role = 'student' AND student.status = 'approved'
 AND staff.member_role = 'staff' AND staff.status = 'approved'
 ORDER BY staff.staff_title, staff.user_id
$$;
REVOKE ALL ON FUNCTION public.list_school_report_recipients() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_school_report_recipients() TO authenticated;
CREATE OR REPLACE FUNCTION public.assign_report_school() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE membership public.school_memberships%ROWTYPE;
BEGIN
 SELECT * INTO membership FROM public.school_memberships WHERE user_id = NEW.owner_id;
 IF FOUND THEN
  IF membership.member_role <> 'student' OR membership.status <> 'approved' THEN RAISE EXCEPTION 'Only approved students can submit school reports'; END IF;
  NEW.school_id := membership.school_id;
 ELSE
  IF NEW.school_id IS NOT NULL OR NEW.recipient_staff_id IS NOT NULL THEN RAISE EXCEPTION 'School membership required'; END IF;
 END IF;
 IF NEW.recipient_staff_id IS NOT NULL AND NOT EXISTS (
  SELECT 1 FROM public.school_memberships WHERE user_id = NEW.recipient_staff_id
  AND school_id = NEW.school_id AND member_role = 'staff' AND status = 'approved'
 ) THEN RAISE EXCEPTION 'Choose an approved administrator from your school'; END IF;
 RETURN NEW;
END $$;
CREATE OR REPLACE FUNCTION public.notify_school_staff() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
 IF NEW.school_id IS NOT NULL THEN
  INSERT INTO public.school_notifications(recipient_id, report_id, kind)
  SELECT user_id, NEW.id, 'student_report' FROM public.school_memberships
  WHERE school_id = NEW.school_id AND member_role = 'staff' AND status = 'approved'
  AND (NEW.recipient_staff_id IS NULL OR user_id = NEW.recipient_staff_id);
 END IF;
 RETURN NEW;
END $$;