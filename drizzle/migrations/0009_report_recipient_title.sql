ALTER TABLE public.reports ADD COLUMN IF NOT EXISTS recipient_staff_title text CHECK (recipient_staff_title IN ('DOS','HT','Discipline Master'));
CREATE OR REPLACE FUNCTION public.notify_school_staff() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public' AS $$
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