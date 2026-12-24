-- Waitlist is not a booking (D-04). Default: members are notified and seats go first-come.
-- Auto-confirm needs BOTH the program flag and the member's own consent, only until 3h before start,
-- and an auto-confirmed booking may be cancelled by the member within 1h even inside the 24h deadline.
ALTER TABLE app.programs ADD COLUMN waitlist_auto_confirm boolean NOT NULL DEFAULT false;

CREATE TABLE app.waitlist_entries (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),tenant_id uuid NOT NULL,branch_id uuid NOT NULL,link_id uuid NOT NULL,
 customer_id uuid NOT NULL,session_id uuid NOT NULL,
 status text NOT NULL DEFAULT 'waiting' CHECK(status IN ('waiting','confirmed','left','closed')),
 auto_confirm boolean NOT NULL DEFAULT false,consent_at timestamptz,
 version integer NOT NULL DEFAULT 1 CHECK(version>0),booking_id uuid,
 created_at timestamptz NOT NULL DEFAULT now(),resolved_at timestamptz,resolution text CHECK(char_length(btrim(resolution)) BETWEEN 1 AND 200),
 UNIQUE(tenant_id,branch_id,id),
 CHECK((status='confirmed')=(booking_id IS NOT NULL)),
 CHECK((status='waiting')=(resolved_at IS NULL)),
 CHECK(auto_confirm=(consent_at IS NOT NULL)),
 FOREIGN KEY(tenant_id,branch_id,link_id) REFERENCES app_private.customer_links(tenant_id,branch_id,id),
 FOREIGN KEY(tenant_id,branch_id,customer_id) REFERENCES app.customers(tenant_id,branch_id,id),
 FOREIGN KEY(tenant_id,branch_id,session_id) REFERENCES app.sessions(tenant_id,branch_id,id),
 FOREIGN KEY(tenant_id,branch_id,booking_id) REFERENCES app.bookings(tenant_id,branch_id,id)
);
CREATE UNIQUE INDEX waitlist_one_waiting ON app.waitlist_entries(tenant_id,branch_id,customer_id,session_id) WHERE status='waiting';
CREATE INDEX waitlist_session_queue ON app.waitlist_entries(tenant_id,branch_id,session_id,status,created_at,id);
ALTER TABLE app.waitlist_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.waitlist_entries FORCE ROW LEVEL SECURITY;
CREATE POLICY waitlist_staff_read ON app.waitlist_entries FOR SELECT TO aismall_app USING
 (app_private.can_access_branch(tenant_id,branch_id) AND EXISTS(SELECT 1 FROM app.branches b WHERE b.tenant_id=waitlist_entries.tenant_id AND b.id=waitlist_entries.branch_id));
REVOKE ALL ON app.waitlist_entries FROM PUBLIC,aismall_app;
GRANT SELECT ON app.waitlist_entries TO aismall_app;

ALTER TABLE app.audit_events DROP CONSTRAINT audit_events_action_check;
ALTER TABLE app.audit_events ADD CONSTRAINT audit_events_action_check CHECK(action IN
 ('branch.renamed','organization.created','staff.invited','invitation.cancelled','invitation.accepted','staff.assigned','staff.revoked',
 'customer.created','program.created','session.created','booking.confirmed','booking.cancelled','booking.rescheduled','booking.attendance_recorded',
 'member.invited','member.linked','member.revoked','program.member_policy','request.created','request.approved','request.rejected','request.withdrawn',
 'waitlist.joined','waitlist.left','waitlist.consent_changed','waitlist.auto_confirmed','waitlist.seat_opened','waitlist.closed'));

-- Program policy gains the waitlist flag; older overloads keep it off.
CREATE FUNCTION app_private.set_member_policy(tenant uuid,branch uuid,program uuid,enabled boolean,hours integer,mode text,waitlist_auto boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE previous app.programs;
BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 IF enabled IS NULL OR hours IS NULL OR hours NOT IN (2,24) OR mode IS NULL OR mode NOT IN ('manual','automatic') OR waitlist_auto IS NULL
 THEN RAISE EXCEPTION 'Invalid policy' USING ERRCODE='22023'; END IF;
 SELECT * INTO previous FROM app.programs WHERE id=program AND tenant_id=tenant AND branch_id=branch FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 UPDATE app.programs SET member_booking_enabled=enabled,application_deadline_hours=hours,confirmation_mode=mode,waitlist_auto_confirm=waitlist_auto WHERE id=program;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(tenant,branch,app_private.user_id(),'program.member_policy',jsonb_build_object('id',program,
 'before',jsonb_build_object('enabled',previous.member_booking_enabled,'hours',previous.application_deadline_hours,'mode',previous.confirmation_mode,'waitlist_auto',previous.waitlist_auto_confirm),
 'after',jsonb_build_object('enabled',enabled,'hours',hours,'mode',mode,'waitlist_auto',waitlist_auto)));
END $$;
CREATE OR REPLACE FUNCTION app_private.set_member_policy(tenant uuid,branch uuid,program uuid,enabled boolean,hours integer,mode text) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT app_private.set_member_policy(tenant,branch,program,enabled,hours,mode,false);
$$;

-- Member joins only when the session is actually full and still open for applications.
CREATE FUNCTION app_private.join_waitlist(actor uuid,link uuid,session uuid,consent boolean) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE target app_private.customer_links; meeting app.sessions; policy app.programs; result uuid;
BEGIN
 target:=app_private.require_customer(actor,link);
 IF consent IS NULL THEN RAISE EXCEPTION 'Invalid request' USING ERRCODE='22023'; END IF;
 SELECT * INTO meeting FROM app.sessions WHERE tenant_id=target.tenant_id AND branch_id=target.branch_id AND id=session FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 SELECT * INTO policy FROM app.programs WHERE id=meeting.program_id AND tenant_id=target.tenant_id AND branch_id=target.branch_id FOR SHARE;
 IF NOT policy.member_booking_enabled OR meeting.starts_at<=clock_timestamp()+make_interval(hours=>policy.application_deadline_hours)
 OR EXISTS(SELECT 1 FROM app.bookings WHERE tenant_id=target.tenant_id AND branch_id=target.branch_id AND session_id=session AND customer_id=target.customer_id AND status='confirmed')
 OR EXISTS(SELECT 1 FROM app.member_requests WHERE link_id=link AND session_id=session AND status='pending')
 OR EXISTS(SELECT 1 FROM app.waitlist_entries WHERE tenant_id=target.tenant_id AND branch_id=target.branch_id AND customer_id=target.customer_id AND session_id=session AND status='waiting')
 OR (SELECT count(*) FROM app.waitlist_entries WHERE link_id=link AND status='waiting')>=20
 THEN RAISE EXCEPTION 'Cannot join' USING ERRCODE='22023'; END IF;
 -- A seat is available: the member should book, not wait.
 IF (SELECT count(*) FROM app.bookings WHERE tenant_id=target.tenant_id AND branch_id=target.branch_id AND session_id=session AND status='confirmed')<meeting.capacity
 THEN RAISE EXCEPTION 'Seat available' USING ERRCODE='22023'; END IF;
 INSERT INTO app.waitlist_entries(tenant_id,branch_id,link_id,customer_id,session_id,auto_confirm,consent_at)
 VALUES(target.tenant_id,target.branch_id,link,target.customer_id,session,consent,CASE WHEN consent THEN clock_timestamp() END) RETURNING id INTO result;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(target.tenant_id,target.branch_id,actor,'waitlist.joined',jsonb_build_object('id',result,'session_id',session,'auto_confirm',consent));
 RETURN result;
END $$;

CREATE FUNCTION app_private.leave_waitlist(actor uuid,link uuid,entry uuid,expected integer) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE target app_private.customer_links;
BEGIN
 target:=app_private.require_customer(actor,link);
 UPDATE app.waitlist_entries SET status='left',version=version+1,resolved_at=clock_timestamp(),resolution='회원이 대기를 취소'
 WHERE id=entry AND link_id=link AND status='waiting' AND version=expected;
 IF NOT FOUND THEN RAISE EXCEPTION 'Version conflict' USING ERRCODE='40001'; END IF;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details) VALUES(target.tenant_id,target.branch_id,actor,'waitlist.left',jsonb_build_object('id',entry));
END $$;

-- Consent can be changed while waiting; the consent time is kept as evidence for auto-confirm.
CREATE FUNCTION app_private.set_waitlist_consent(actor uuid,link uuid,entry uuid,expected integer,consent boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE target app_private.customer_links;
BEGIN
 target:=app_private.require_customer(actor,link);
 IF consent IS NULL THEN RAISE EXCEPTION 'Invalid request' USING ERRCODE='22023'; END IF;
 UPDATE app.waitlist_entries SET auto_confirm=consent,consent_at=CASE WHEN consent THEN clock_timestamp() END,version=version+1
 WHERE id=entry AND link_id=link AND status='waiting' AND version=expected;
 IF NOT FOUND THEN RAISE EXCEPTION 'Version conflict' USING ERRCODE='40001'; END IF;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(target.tenant_id,target.branch_id,actor,'waitlist.consent_changed',jsonb_build_object('id',entry,'auto_confirm',consent));
END $$;

-- Called whenever a confirmed seat is released. Caller already holds the session row FOR UPDATE
-- (cancel/reschedule paths lock it first), so the capacity count here is serialized with every confirm path.
-- Queue order is join time. The first consenting entry is auto-confirmed when the program allows it and the
-- session starts in more than 3 hours; entries ahead of it without consent keep their place (first-come after notice).
CREATE FUNCTION app_private.promote_waitlist(tenant uuid,branch uuid,session uuid,actor uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE meeting app.sessions; policy app.programs; taken bigint; entry app.waitlist_entries; booking uuid;
BEGIN
 SELECT * INTO meeting FROM app.sessions WHERE tenant_id=tenant AND branch_id=branch AND id=session FOR UPDATE;
 IF NOT FOUND OR meeting.starts_at<=clock_timestamp() THEN RETURN; END IF;
 IF NOT EXISTS(SELECT 1 FROM app.waitlist_entries WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='waiting') THEN RETURN; END IF;
 SELECT * INTO policy FROM app.programs WHERE id=meeting.program_id AND tenant_id=tenant AND branch_id=branch;
 SELECT count(*) INTO taken FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='confirmed';
 IF taken>=meeting.capacity THEN RETURN; END IF;
 IF policy.waitlist_auto_confirm AND policy.member_booking_enabled AND meeting.starts_at>clock_timestamp()+interval '3 hours' THEN
  FOR entry IN SELECT w.* FROM app.waitlist_entries w JOIN app_private.customer_links l ON l.id=w.link_id
   JOIN app.users u ON u.id=l.user_id AND u.status='active'
   WHERE w.tenant_id=tenant AND w.branch_id=branch AND w.session_id=session AND w.status='waiting' AND w.auto_confirm AND l.status='active'
   ORDER BY w.created_at,w.id FOR UPDATE OF w
  LOOP
   EXIT WHEN taken>=meeting.capacity;
   IF EXISTS(SELECT 1 FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND customer_id=entry.customer_id AND status='confirmed') THEN
    UPDATE app.waitlist_entries SET status='closed',version=version+1,resolved_at=clock_timestamp(),resolution='이미 예약됨' WHERE id=entry.id;
    CONTINUE;
   END IF;
   INSERT INTO app.bookings(tenant_id,branch_id,session_id,customer_id,request_id,requested_session_id)
   VALUES(tenant,branch,session,entry.customer_id,entry.id,session) RETURNING id INTO booking;
   UPDATE app.waitlist_entries SET status='confirmed',version=version+1,booking_id=booking,resolved_at=clock_timestamp(),resolution='자리가 나서 자동 확정' WHERE id=entry.id;
   taken:=taken+1;
   INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details) VALUES
    (tenant,branch,actor,'booking.confirmed',jsonb_build_object('id',booking,'source','waitlist','mode','automatic','entry_id',entry.id,'consent_at',entry.consent_at)),
    (tenant,branch,actor,'waitlist.auto_confirmed',jsonb_build_object('id',entry.id,'booking_id',booking,'session_id',session));
  END LOOP;
 END IF;
 -- Remaining waiting members learn that a seat opened (first-come). Delivery is a follow-up; the fact is recorded here.
 IF taken<meeting.capacity AND EXISTS(SELECT 1 FROM app.waitlist_entries WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='waiting') THEN
  INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
  VALUES(tenant,branch,actor,'waitlist.seat_opened',jsonb_build_object('session_id',session,'open_seats',meeting.capacity-taken,
   'waiting',(SELECT count(*) FROM app.waitlist_entries WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='waiting')));
 END IF;
END $$;

-- Seat release hook: every cancel/reschedule path (staff or member) goes through app.bookings, so one trigger covers them all.
-- AFTER trigger on the same row-level transaction keeps the promotion atomic with the release.
CREATE FUNCTION app_private.waitlist_on_seat_released() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE actor uuid;
BEGIN
 IF OLD.status='confirmed' AND (NEW.status='cancelled' OR NEW.session_id IS DISTINCT FROM OLD.session_id) THEN
  actor:=app_private.user_id();
  IF actor IS NULL THEN SELECT l.user_id INTO actor FROM app_private.customer_links l WHERE l.tenant_id=OLD.tenant_id AND l.branch_id=OLD.branch_id AND l.customer_id=OLD.customer_id; END IF;
  PERFORM app_private.promote_waitlist(OLD.tenant_id,OLD.branch_id,OLD.session_id,actor);
 END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION app_private.waitlist_on_seat_released(),app_private.promote_waitlist(uuid,uuid,uuid,uuid) FROM PUBLIC,aismall_app;
CREATE TRIGGER waitlist_seat_released AFTER UPDATE ON app.bookings
 FOR EACH ROW EXECUTE FUNCTION app_private.waitlist_on_seat_released();

-- A member who was auto-confirmed from the waitlist may cancel within 1 hour even inside the 24h deadline (D-04).
CREATE OR REPLACE FUNCTION app_private.cancel_member_booking(actor uuid,link uuid,booking uuid,expected integer,reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE customer_link app_private.customer_links; original app.bookings; current_booking app.bookings; starts timestamptz; grace boolean;
BEGIN
 customer_link:=app_private.require_customer(actor,link);
 SELECT * INTO original FROM app.bookings WHERE id=booking AND tenant_id=customer_link.tenant_id
   AND branch_id=customer_link.branch_id AND customer_id=customer_link.customer_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 SELECT starts_at INTO starts FROM app.sessions WHERE id=original.session_id
   AND tenant_id=customer_link.tenant_id AND branch_id=customer_link.branch_id FOR UPDATE;
 SELECT * INTO current_booking FROM app.bookings WHERE id=booking FOR UPDATE;
 IF expected IS NULL OR expected<1 OR current_booking.version<>expected OR current_booking.status<>'confirmed'
   OR current_booking.session_id<>original.session_id OR current_booking.attendance<>'unrecorded'
 THEN RAISE EXCEPTION 'Version conflict' USING ERRCODE='40001'; END IF;
 grace:=EXISTS(SELECT 1 FROM app.waitlist_entries w WHERE w.booking_id=booking AND w.status='confirmed' AND w.resolved_at>clock_timestamp()-interval '1 hour');
 IF starts<=clock_timestamp() OR (starts<=clock_timestamp()+interval '24 hours' AND NOT grace) THEN RAISE EXCEPTION 'Cancellation closed' USING ERRCODE='22023'; END IF;
 IF reason IS NULL OR char_length(btrim(reason)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'Invalid reason' USING ERRCODE='22023'; END IF;
 UPDATE app.bookings SET status='cancelled',version=version+1,cancellation_reason=btrim(reason),cancelled_at=clock_timestamp() WHERE id=booking;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(customer_link.tenant_id,customer_link.branch_id,actor,'booking.cancelled',jsonb_build_object('id',booking,'source','member','link_id',link,'grace',grace));
END $$;

CREATE OR REPLACE FUNCTION app_private.member_snapshot(actor uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE result jsonb;BEGIN
 IF NOT EXISTS(SELECT 1 FROM app.users WHERE id=actor AND status='active') THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',l.id,'branch',b.name,'organization',t.name,
 'sessions',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT s.id,s.program_id,p.confirmation_mode,p.waitlist_auto_confirm,p.name,s.starts_at,s.capacity,
   (SELECT count(*) FROM app.bookings k WHERE k.tenant_id=l.tenant_id AND k.branch_id=l.branch_id AND k.session_id=s.id AND k.status='confirmed') AS confirmed,
   (SELECT count(*) FROM app.waitlist_entries w WHERE w.tenant_id=l.tenant_id AND w.branch_id=l.branch_id AND w.session_id=s.id AND w.status='waiting') AS waiting
   FROM app.sessions s JOIN app.programs p ON p.id=s.program_id AND p.tenant_id=s.tenant_id AND p.branch_id=s.branch_id
   WHERE s.tenant_id=l.tenant_id AND s.branch_id=l.branch_id AND p.member_booking_enabled AND s.starts_at>clock_timestamp()+make_interval(hours=>p.application_deadline_hours)
   ORDER BY s.starts_at,s.id LIMIT 100) x),
 'requests',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT r.id,r.session_id,r.confirmation_mode,r.version,r.status,r.decision_reason,p.name,s.starts_at FROM app.member_requests r
   JOIN app.sessions s ON s.id=r.session_id JOIN app.programs p ON p.id=s.program_id
   WHERE r.link_id=l.id ORDER BY r.created_at DESC,r.id LIMIT 100) x),
 'waitlists',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT w.id,w.session_id,w.version,w.status,w.auto_confirm,w.booking_id,w.resolution,p.name,p.waitlist_auto_confirm,s.starts_at,
   CASE WHEN w.status='waiting' THEN 1+(SELECT count(*) FROM app.waitlist_entries q WHERE q.tenant_id=w.tenant_id AND q.branch_id=w.branch_id AND q.session_id=w.session_id AND q.status='waiting' AND (q.created_at,q.id)<(w.created_at,w.id)) END AS position,
   (w.status='waiting' AND s.starts_at>clock_timestamp()+interval '3 hours') AS auto_confirm_possible
   FROM app.waitlist_entries w JOIN app.sessions s ON s.id=w.session_id JOIN app.programs p ON p.id=s.program_id
   WHERE w.link_id=l.id AND (w.status='waiting' OR w.resolved_at>clock_timestamp()-interval '30 days') ORDER BY w.created_at DESC,w.id LIMIT 100) x),
 'bookings',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT k.id,k.session_id,s.program_id,k.version,k.status,k.attendance,p.name,s.starts_at,
   (k.status='confirmed' AND k.attendance='unrecorded' AND s.starts_at>clock_timestamp() AND (s.starts_at>clock_timestamp()+interval '24 hours'
     OR EXISTS(SELECT 1 FROM app.waitlist_entries w WHERE w.booking_id=k.id AND w.status='confirmed' AND w.resolved_at>clock_timestamp()-interval '1 hour'))) AS cancellable,
   (k.status='confirmed' AND k.attendance='unrecorded' AND p.member_booking_enabled AND s.starts_at>clock_timestamp()+interval '24 hours') AS reschedulable,
   EXISTS(SELECT 1 FROM app.waitlist_entries w WHERE w.booking_id=k.id AND w.status='confirmed') AS from_waitlist
   FROM app.bookings k JOIN app.sessions s ON s.id=k.session_id JOIN app.programs p ON p.id=s.program_id
   WHERE k.tenant_id=l.tenant_id AND k.branch_id=l.branch_id AND k.customer_id=l.customer_id ORDER BY k.created_at DESC,k.id LIMIT 100) x)
 )),'[]') INTO result FROM app_private.customer_links l JOIN app.branches b ON b.id=l.branch_id AND b.tenant_id=l.tenant_id AND b.status='active'
 JOIN app.tenants t ON t.id=l.tenant_id AND t.status='active' WHERE l.user_id=actor AND l.status='active';
 RETURN result;
END $$;

-- Staff view of a session's queue (position order), read through the operator gate rather than raw table access.
CREATE FUNCTION app_private.waitlist_for_staff(tenant uuid,branch uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE result jsonb;BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',w.id,'session_id',w.session_id,'customer',c.name,'program',p.name,'starts_at',s.starts_at,
  'auto_confirm',w.auto_confirm,'created_at',w.created_at) ORDER BY s.starts_at,w.session_id,w.created_at,w.id),'[]') INTO result
 FROM app.waitlist_entries w JOIN app.customers c ON c.id=w.customer_id JOIN app.sessions s ON s.id=w.session_id JOIN app.programs p ON p.id=s.program_id
 WHERE w.tenant_id=tenant AND w.branch_id=branch AND w.status='waiting' AND s.starts_at>clock_timestamp();
 RETURN result;
END $$;

REVOKE ALL ON FUNCTION app_private.set_member_policy(uuid,uuid,uuid,boolean,integer,text,boolean),app_private.join_waitlist(uuid,uuid,uuid,boolean),
 app_private.leave_waitlist(uuid,uuid,uuid,integer),app_private.set_waitlist_consent(uuid,uuid,uuid,integer,boolean),app_private.waitlist_for_staff(uuid,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_private.set_member_policy(uuid,uuid,uuid,boolean,integer,text,boolean),app_private.join_waitlist(uuid,uuid,uuid,boolean),
 app_private.leave_waitlist(uuid,uuid,uuid,integer),app_private.set_waitlist_consent(uuid,uuid,uuid,integer,boolean),app_private.waitlist_for_staff(uuid,uuid) TO aismall_app;
