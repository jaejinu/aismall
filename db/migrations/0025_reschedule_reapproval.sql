-- D-02: in a manual-confirmation program, a member's own transfer becomes a pending request again.
-- The existing booking stays confirmed (and keeps its seat) until an operator approves; approval moves it.
-- Automatic programs keep the immediate transfer. QA run-20261021 found the implementation diverging from D-02.
ALTER TABLE app.member_requests
 ADD COLUMN reschedule_of uuid,ADD COLUMN from_session_id uuid,
 ADD CONSTRAINT requests_reschedule_pair_check CHECK((reschedule_of IS NULL)=(from_session_id IS NULL)),
 ADD CONSTRAINT requests_reschedule_booking_fk FOREIGN KEY(tenant_id,branch_id,reschedule_of) REFERENCES app.bookings(tenant_id,branch_id,id),
 ADD CONSTRAINT requests_reschedule_session_fk FOREIGN KEY(tenant_id,branch_id,from_session_id) REFERENCES app.sessions(tenant_id,branch_id,id);
CREATE UNIQUE INDEX requests_one_pending_reschedule ON app.member_requests(reschedule_of) WHERE status='pending' AND reschedule_of IS NOT NULL;

-- Returns the new request id in a manual program, NULL when the booking moved immediately (automatic program).
DROP FUNCTION app_private.reschedule_member_booking(uuid,uuid,uuid,uuid,integer,text);
CREATE FUNCTION app_private.reschedule_member_booking(actor uuid,link uuid,booking uuid,destination uuid,expected integer,reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE customer_link app_private.customer_links; tenant uuid; branch uuid; original app.bookings; current_booking app.bookings; source_session app.sessions; target_session app.sessions; policy app.programs; request uuid;
BEGIN
 customer_link:=app_private.require_customer(actor,link);
 tenant:=customer_link.tenant_id; branch:=customer_link.branch_id;
 SELECT * INTO original FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND id=booking AND customer_id=customer_link.customer_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 -- Deterministic session order prevents opposite-direction transfers deadlocking.
 PERFORM id FROM app.sessions WHERE tenant_id=tenant AND branch_id=branch AND id IN (original.session_id,destination) ORDER BY id FOR UPDATE;
 SELECT * INTO current_booking FROM app.bookings WHERE id=booking FOR UPDATE;
 IF expected IS NULL OR expected<1 OR current_booking.version<>expected OR current_booking.status<>'confirmed'
    OR current_booking.session_id<>original.session_id OR current_booking.attendance<>'unrecorded'
 THEN RAISE EXCEPTION 'Version conflict' USING ERRCODE='40001'; END IF;
 SELECT * INTO source_session FROM app.sessions WHERE id=original.session_id AND tenant_id=tenant AND branch_id=branch;
 SELECT * INTO target_session FROM app.sessions WHERE id=destination AND tenant_id=tenant AND branch_id=branch;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 IF destination=original.session_id OR source_session.program_id<>target_session.program_id
    OR source_session.starts_at<=clock_timestamp()+interval '24 hours'
    OR target_session.starts_at<=clock_timestamp()+interval '24 hours'
    OR reason IS NULL OR char_length(btrim(reason)) NOT BETWEEN 1 AND 200
 THEN RAISE EXCEPTION 'Invalid reschedule' USING ERRCODE='22023'; END IF;
 SELECT * INTO policy FROM app.programs WHERE id=target_session.program_id AND tenant_id=tenant AND branch_id=branch AND member_booking_enabled FOR SHARE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Member booking closed' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM app.member_requests WHERE link_id=link AND session_id=destination AND status='pending')
   OR EXISTS(SELECT 1 FROM app.member_requests WHERE reschedule_of=booking AND status='pending')
   OR EXISTS(SELECT 1 FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=destination
     AND customer_id=customer_link.customer_id AND status='confirmed')
 THEN RAISE EXCEPTION 'Already requested or booked' USING ERRCODE='22023'; END IF;
 IF (SELECT count(*) FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=destination AND status='confirmed')>=target_session.capacity
 THEN RAISE EXCEPTION 'Session full' USING ERRCODE='P0002'; END IF;
 IF policy.confirmation_mode='automatic' THEN
  UPDATE app.bookings SET session_id=destination,version=version+1 WHERE id=booking;
  INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
  VALUES(tenant,branch,actor,'booking.rescheduled',jsonb_build_object(
   'id',booking,'source','member','link_id',link,'from_session_id',original.session_id,'to_session_id',destination,'version',current_booking.version+1,'reason',btrim(reason)));
  RETURN NULL;
 END IF;
 -- Manual program: ask again. The seat at the destination is not held; the original booking is untouched.
 IF (SELECT count(*) FROM app.member_requests WHERE link_id=link AND status='pending')>=20 THEN RAISE EXCEPTION 'Cannot request' USING ERRCODE='22023'; END IF;
 INSERT INTO app.member_requests(tenant_id,branch_id,link_id,customer_id,session_id,request_key,confirmation_mode,reschedule_of,from_session_id)
 VALUES(tenant,branch,link,customer_link.customer_id,destination,gen_random_uuid(),'manual',booking,original.session_id) RETURNING id INTO request;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(tenant,branch,actor,'request.created',jsonb_build_object('id',request,'mode','manual','kind','reschedule','booking_id',booking,
  'from_session_id',original.session_id,'to_session_id',destination,'reason',btrim(reason)));
 RETURN request;
END $$;
REVOKE ALL ON FUNCTION app_private.reschedule_member_booking(uuid,uuid,uuid,uuid,integer,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_private.reschedule_member_booking(uuid,uuid,uuid,uuid,integer,text) TO aismall_app;

-- Approval of a transfer request moves the existing booking; the booking must still be where the member left it.
CREATE OR REPLACE FUNCTION app_private.decide_request(tenant uuid,branch uuid,request uuid,expected integer,approve boolean,reason text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE target app.member_requests; linked app_private.customer_links; booking uuid; moving app.bookings; destination app.sessions;BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 SELECT * INTO target FROM app.member_requests WHERE tenant_id=tenant AND branch_id=branch AND id=request;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 SELECT * INTO linked FROM app_private.customer_links WHERE id=target.link_id FOR SHARE;
 PERFORM id FROM app.sessions WHERE tenant_id=tenant AND branch_id=branch AND id IN (target.session_id,target.from_session_id) ORDER BY id FOR UPDATE;
 SELECT * INTO target FROM app.member_requests WHERE id=request FOR UPDATE;
 IF expected IS NULL OR target.version<>expected OR target.status<>'pending' THEN RAISE EXCEPTION 'Version conflict' USING ERRCODE='40001'; END IF;
 IF approve IS NULL OR reason IS NULL OR char_length(btrim(reason)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'Invalid decision' USING ERRCODE='22023'; END IF;
 IF approve THEN
  IF linked.status<>'active' OR NOT EXISTS(SELECT 1 FROM app.users WHERE id=linked.user_id AND status='active') THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
  IF target.reschedule_of IS NULL THEN
   booking:=app_private.confirm_booking(tenant,branch,target.session_id,target.customer_id,target.id);
   IF NOT EXISTS(SELECT 1 FROM app.bookings WHERE id=booking AND status='confirmed' AND session_id=target.session_id) THEN RAISE EXCEPTION 'Booking conflict' USING ERRCODE='40001'; END IF;
  ELSE
   SELECT * INTO moving FROM app.bookings WHERE id=target.reschedule_of AND tenant_id=tenant AND branch_id=branch FOR UPDATE;
   -- Staff or member changes since the request (cancel, transfer, attendance) invalidate it rather than being overridden.
   IF NOT FOUND OR moving.status<>'confirmed' OR moving.session_id<>target.from_session_id OR moving.attendance<>'unrecorded'
   THEN RAISE EXCEPTION 'Booking changed' USING ERRCODE='40001'; END IF;
   SELECT * INTO destination FROM app.sessions WHERE id=target.session_id AND tenant_id=tenant AND branch_id=branch;
   IF destination.starts_at<=clock_timestamp() THEN RAISE EXCEPTION 'Session started' USING ERRCODE='22023'; END IF;
   IF EXISTS(SELECT 1 FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=target.session_id AND customer_id=target.customer_id AND status='confirmed')
   THEN RAISE EXCEPTION 'Already booked' USING ERRCODE='22023'; END IF;
   IF (SELECT count(*) FROM app.bookings WHERE tenant_id=tenant AND branch_id=branch AND session_id=target.session_id AND status='confirmed')>=destination.capacity
   THEN RAISE EXCEPTION 'Session full' USING ERRCODE='P0002'; END IF;
   UPDATE app.bookings SET session_id=target.session_id,version=version+1 WHERE id=moving.id;
   booking:=moving.id;
   INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
   VALUES(tenant,branch,app_private.user_id(),'booking.rescheduled',jsonb_build_object(
    'id',booking,'source','member-request','request_id',request,'link_id',target.link_id,'from_session_id',target.from_session_id,'to_session_id',target.session_id,'version',moving.version+1,'reason',btrim(reason)));
  END IF;
 END IF;
 UPDATE app.member_requests SET status=CASE WHEN approve THEN 'approved' ELSE 'rejected' END,version=version+1,booking_id=booking,decision_reason=btrim(reason),decided_at=clock_timestamp() WHERE id=request;
 PERFORM app_private.booking_audit(tenant,branch,CASE WHEN approve THEN 'request.approved' ELSE 'request.rejected' END,request);
END $$;

-- Snapshot: transfer requests carry the original booking and session; a booking with a pending transfer is not reschedulable again.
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
 'requests',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT r.id,r.session_id,r.confirmation_mode,r.version,r.status,r.decision_reason,p.name,s.starts_at,
   r.reschedule_of,f.starts_at AS from_starts_at FROM app.member_requests r
   JOIN app.sessions s ON s.id=r.session_id JOIN app.programs p ON p.id=s.program_id LEFT JOIN app.sessions f ON f.id=r.from_session_id
   WHERE r.link_id=l.id ORDER BY r.created_at DESC,r.id LIMIT 100) x),
 'waitlists',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT w.id,w.session_id,w.version,w.status,w.auto_confirm,w.booking_id,w.resolution,p.name,p.waitlist_auto_confirm,s.starts_at,
   CASE WHEN w.status='waiting' THEN 1+(SELECT count(*) FROM app.waitlist_entries q WHERE q.tenant_id=w.tenant_id AND q.branch_id=w.branch_id AND q.session_id=w.session_id AND q.status='waiting' AND (q.created_at,q.id)<(w.created_at,w.id)) END AS position,
   (w.status='waiting' AND s.starts_at>clock_timestamp()+interval '3 hours') AS auto_confirm_possible
   FROM app.waitlist_entries w JOIN app.sessions s ON s.id=w.session_id JOIN app.programs p ON p.id=s.program_id
   WHERE w.link_id=l.id AND (w.status='waiting' OR w.resolved_at>clock_timestamp()-interval '30 days') ORDER BY w.created_at DESC,w.id LIMIT 100) x),
 'bookings',(SELECT coalesce(jsonb_agg(x),'[]') FROM (SELECT k.id,k.session_id,s.program_id,k.version,k.status,k.attendance,p.name,s.starts_at,
   (k.status='confirmed' AND k.attendance='unrecorded' AND s.starts_at>clock_timestamp() AND (s.starts_at>clock_timestamp()+interval '24 hours'
     OR EXISTS(SELECT 1 FROM app.waitlist_entries w WHERE w.booking_id=k.id AND w.status='confirmed' AND w.resolved_at>clock_timestamp()-interval '1 hour'))) AS cancellable,
   EXISTS(SELECT 1 FROM app.member_requests r WHERE r.reschedule_of=k.id AND r.status='pending') AS pending_reschedule,
   (k.status='confirmed' AND k.attendance='unrecorded' AND p.member_booking_enabled AND s.starts_at>clock_timestamp()+interval '24 hours'
     AND NOT EXISTS(SELECT 1 FROM app.member_requests r WHERE r.reschedule_of=k.id AND r.status='pending')) AS reschedulable,
   EXISTS(SELECT 1 FROM app.waitlist_entries w WHERE w.booking_id=k.id AND w.status='confirmed') AS from_waitlist
   FROM app.bookings k JOIN app.sessions s ON s.id=k.session_id JOIN app.programs p ON p.id=s.program_id
   WHERE k.tenant_id=l.tenant_id AND k.branch_id=l.branch_id AND k.customer_id=l.customer_id ORDER BY k.created_at DESC,k.id LIMIT 100) x)
 )),'[]') INTO result FROM app_private.customer_links l JOIN app.branches b ON b.id=l.branch_id AND b.tenant_id=l.tenant_id AND b.status='active'
 JOIN app.tenants t ON t.id=l.tenant_id AND t.status='active' WHERE l.user_id=actor AND l.status='active';
 RETURN result;
END $$;
