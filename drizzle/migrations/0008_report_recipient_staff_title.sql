ALTER TABLE public.reports ADD COLUMN recipient_staff_title text;
COMMENT ON COLUMN public.reports.recipient_staff_title IS 'When set, notify approved administrators with this role at the report school; NULL with recipient_staff_id also NULL notifies all approved administrators.';

CREATE OR REPLACE FUNCTION public.assign_report_school() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE membership public.school_memberships%ROWTYPE;
BEGIN
 SELECT * INTO membership FROM public.school_memberships WHERE user_id = NEW.owner_id;
 IF FOUND THEN
  IF membership.member_role <> 'student' OR membership.status <> 'approved' THEN RAISE EXCEPTION 'Only approved students can submit school reports'; END IF;
  NEW.school_id := membership.school_id;
 ELSE
  IF NEW.school_id IS NOT NULL OR NEW.recipient_staff_id IS NOT NULL OR NEW.recipient_staff_title IS NOT NULL THEN RAISE EXCEPTION 'School membership required'; END IF;
 END IF;
 IF NEW.recipient_staff_id IS NOT NULL AND NEW.recipient_staff_title IS NOT NULL THEN
  RAISE EXCEPTION 'Choose one administrator or one administration role';
 END IF;
 IF NEW.recipient_staff_id IS NOT NULL AND NOT EXISTS (
  SELECT 1 FROM public.school_memberships WHERE user_id = NEW.recipient_staff_id
  AND school_id = NEW.school_id AND member_role = 'staff' AND status = 'approved'
 ) THEN RAISE EXCEPTION 'Choose an approved administrator from your school'; END IF;
 IF NEW.recipient_staff_title IS NOT NULL AND (
  NEW.recipient_staff_title NOT IN ('HT', 'DOS', 'Discipline Master') OR NOT EXISTS (
   SELECT 1 FROM public.school_memberships WHERE school_id = NEW.school_id
   AND member_role = 'staff' AND status = 'approved' AND staff_title = NEW.recipient_staff_title
  )
 ) THEN RAISE EXCEPTION 'Choose an available administration role at your school'; END IF;
 RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.notify_school_staff() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
 IF NEW.school_id IS NOT NULL THEN
  INSERT INTO public.school_notifications(recipient_id, report_id, kind)
  SELECT user_id, NEW.id, 'student_report' FROM public.school_memberships
  WHERE school_id = NEW.school_id AND member_role = 'staff' AND status = 'approved'
  AND (NEW.recipient_staff_id IS NULL OR user_id = NEW.recipient_staff_id)
  AND (NEW.recipient_staff_title IS NULL OR staff_title = NEW.recipient_staff_title);
 END IF;
 RETURN NEW;
END $$;
