-- Waitlist seat notices ride the existing booking outbox: same worker role, lease, consent, channel and suppression gates.
-- A notice row has waitlist_entry_id and no booking; payload stays ID-only (no names, addresses or reasons).
ALTER TABLE app_private.booking_outbox
 ALTER COLUMN booking_id DROP NOT NULL,
 ALTER COLUMN booking_version DROP NOT NULL,
 ADD COLUMN waitlist_entry_id uuid REFERENCES app.waitlist_entries(id),
 ADD CONSTRAINT booking_outbox_subject_check CHECK((booking_id IS NULL)=(booking_version IS NULL) AND (booking_id IS NULL)=(waitlist_entry_id IS NOT NULL)),
 ADD CONSTRAINT booking_outbox_waitlist_event_check CHECK((waitlist_entry_id IS NOT NULL)=(event='waitlist.seat_opened'));
ALTER TABLE app_private.booking_outbox DROP CONSTRAINT booking_outbox_event_check;
ALTER TABLE app_private.booking_outbox ADD CONSTRAINT booking_outbox_event_check
 CHECK(event IN ('booking.confirmed','booking.rescheduled','booking.cancelled','waitlist.seat_opened'));
CREATE INDEX booking_outbox_waitlist_entry ON app_private.booking_outbox(waitlist_entry_id,created_at DESC) WHERE waitlist_entry_id IS NOT NULL;

-- Seat release: auto-confirm consenting members first (0022), then record one notice per remaining waiting member.
-- A member gets at most one notice per hour per waitlist entry, however many seats are released in that window.
CREATE OR REPLACE FUNCTION app_private.promote_waitlist(tenant uuid,branch uuid,session uuid,actor uuid) RETURNS void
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
 IF taken<meeting.capacity AND EXISTS(SELECT 1 FROM app.waitlist_entries WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='waiting') THEN
  INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
  VALUES(tenant,branch,actor,'waitlist.seat_opened',jsonb_build_object('session_id',session,'open_seats',meeting.capacity-taken,
   'waiting',(SELECT count(*) FROM app.waitlist_entries WHERE tenant_id=tenant AND branch_id=branch AND session_id=session AND status='waiting')));
  -- First-come notice intents. Delivery eligibility (consent, channel, suppression, seat still open) is rechecked by the worker at send time.
  INSERT INTO app_private.booking_outbox(tenant_id,branch_id,waitlist_entry_id,event,payload)
  SELECT w.tenant_id,w.branch_id,w.id,'waitlist.seat_opened',jsonb_build_object(
   'schema_version',1,'customer_id',w.customer_id,'session_id',session,'program_id',meeting.program_id,
   'starts_at',meeting.starts_at,'ends_at',meeting.ends_at,'previous_session_id',NULL,'entry_id',w.id,'open_seats',meeting.capacity-taken)
  FROM app.waitlist_entries w JOIN app_private.customer_links l ON l.id=w.link_id AND l.status='active'
  WHERE w.tenant_id=tenant AND w.branch_id=branch AND w.session_id=session AND w.status='waiting'
   AND NOT EXISTS(SELECT 1 FROM app_private.booking_outbox o WHERE o.waitlist_entry_id=w.id AND o.created_at>clock_timestamp()-interval '1 hour')
  ORDER BY w.created_at,w.id;
 END IF;
END $$;

-- Send-time gate: a notice is superseded once the member stops waiting or the seat is taken again.
CREATE OR REPLACE FUNCTION app_private.prepare_booking_notification(job uuid,token uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE item app_private.booking_outbox; booking app.bookings; entry app.waitlist_entries; recipient_customer uuid; target app_private.customer_links; pref app_private.notification_preferences; reason text;
BEGIN
 SELECT * INTO item FROM app_private.booking_outbox WHERE id=job;
 IF NOT FOUND OR item.status<>'processing' OR token IS NULL OR item.lease_token<>token OR item.lease_until<=clock_timestamp()
 THEN RAISE EXCEPTION 'Lease conflict' USING ERRCODE='40001'; END IF;
 IF item.waitlist_entry_id IS NOT NULL THEN
  SELECT * INTO entry FROM app.waitlist_entries WHERE id=item.waitlist_entry_id AND tenant_id=item.tenant_id AND branch_id=item.branch_id;
  recipient_customer:=entry.customer_id;
 ELSE
  SELECT * INTO booking FROM app.bookings WHERE id=item.booking_id AND tenant_id=item.tenant_id AND branch_id=item.branch_id;
  recipient_customer:=booking.customer_id;
 END IF;
 IF NOT EXISTS(SELECT 1 FROM app.tenants WHERE id=item.tenant_id AND status='active')
 OR NOT EXISTS(SELECT 1 FROM app.branches WHERE id=item.branch_id AND tenant_id=item.tenant_id AND status='active') THEN reason:='inactive_scope';
 ELSIF item.waitlist_entry_id IS NULL AND (booking.id IS NULL OR booking.version<>item.booking_version) THEN reason:='superseded';
 ELSIF item.waitlist_entry_id IS NOT NULL AND (entry.id IS NULL OR entry.status<>'waiting'
  OR (SELECT count(*) FROM app.bookings k WHERE k.tenant_id=item.tenant_id AND k.branch_id=item.branch_id AND k.session_id=entry.session_id AND k.status='confirmed')
   >=(SELECT s.capacity FROM app.sessions s WHERE s.id=entry.session_id)) THEN reason:='superseded';
 ELSIF item.created_at<=clock_timestamp()-interval '24 hours' OR (item.payload->>'starts_at')::timestamptz<=clock_timestamp() THEN reason:='expired_event';
 END IF;
 IF reason IS NOT NULL THEN RETURN jsonb_build_object('allowed',false,'reason',reason); END IF;
 SELECT * INTO target FROM app_private.customer_links WHERE tenant_id=item.tenant_id AND branch_id=item.branch_id AND customer_id=recipient_customer AND status='active';
 IF NOT FOUND OR NOT EXISTS(SELECT 1 FROM app.users WHERE id=target.user_id AND status='active') THEN RETURN jsonb_build_object('allowed',false,'reason','recipient_unavailable'); END IF;
 IF app_private.notification_recipient_suppressed(item.tenant_id,item.branch_id,recipient_customer) THEN RETURN jsonb_build_object('allowed',false,'reason','recipient_suppressed'); END IF;
 SELECT * INTO pref FROM app_private.notification_preferences WHERE link_id=target.id;
 IF NOT FOUND OR NOT pref.enabled THEN RETURN jsonb_build_object('allowed',false,'reason','consent_missing'); END IF;
 IF item.created_at<pref.enabled_at THEN RETURN jsonb_build_object('allowed',false,'reason','before_consent'); END IF;
 IF NOT EXISTS(SELECT 1 FROM app_private.notification_channels WHERE tenant_id=item.tenant_id AND branch_id=item.branch_id AND email_enabled)
 THEN RETURN jsonb_build_object('allowed',false,'reason','channel_disabled'); END IF;
 RETURN jsonb_build_object('allowed',true,'channel','email','recipient',target.email,'recipient_user_id',target.user_id,'idempotency_key',item.id,'lease_until',item.lease_until);
END $$;

-- Seat notices are time-sensitive and first-come; a failed notice is never manually redriven.
CREATE OR REPLACE FUNCTION app_private.redrive_booking_notification(tenant uuid,branch uuid,job uuid,expected integer) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE item app_private.booking_outbox; current_version integer;
BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 IF expected IS NULL OR expected NOT BETWEEN 0 AND 2 THEN RAISE EXCEPTION 'Invalid generation' USING ERRCODE='22023'; END IF;
 IF EXISTS(SELECT 1 FROM app_private.booking_outbox WHERE id=job AND tenant_id=tenant AND branch_id=branch AND waitlist_entry_id IS NOT NULL)
 THEN RAISE EXCEPTION 'Notification cannot be retried' USING ERRCODE='40001'; END IF;
 -- Booking before outbox matches booking mutations and serializes newer events.
 SELECT k.version INTO current_version FROM app.bookings k
 JOIN app_private.booking_outbox o ON o.booking_id=k.id AND o.tenant_id=k.tenant_id AND o.branch_id=k.branch_id
 WHERE o.id=job AND o.tenant_id=tenant AND o.branch_id=branch FOR UPDATE OF k;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unavailable notification' USING ERRCODE='42501'; END IF;
 SELECT * INTO item FROM app_private.booking_outbox WHERE id=job AND tenant_id=tenant AND branch_id=branch FOR UPDATE;
 -- Replay of an already accepted generation never resets an active lease or later failure.
 IF item.redrive_count=expected+1 THEN RETURN; END IF;
 IF item.redrive_count<>expected OR item.status<>'dead' OR item.booking_version<>current_version
 OR item.created_at<=clock_timestamp()-interval '24 hours' OR (item.payload->>'starts_at')::timestamptz<=clock_timestamp()
 THEN RAISE EXCEPTION 'Notification cannot be retried' USING ERRCODE='40001'; END IF;
 INSERT INTO app_private.notification_redrives(outbox_id,generation,actor_user_id,previous_attempts,previous_error)
 VALUES(job,expected+1,app_private.user_id(),item.attempts,item.last_error);
 UPDATE app_private.booking_outbox SET status='pending',attempts=0,redrive_count=expected+1,
 available_at=clock_timestamp(),finished_at=NULL,last_error=NULL,lease_token=NULL,lease_until=NULL WHERE id=job;
END $$;

-- Branch monitor: notices appear beside booking events, named by the payload customer; never redrivable.
CREATE OR REPLACE FUNCTION app_private.booking_notification_status(tenant uuid,branch uuid,filter_status text,page_number integer) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE summary jsonb; entries jsonb; more boolean;
BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 IF filter_status IS NULL OR filter_status NOT IN ('all','pending','processing','delivered','dead')
 OR page_number IS NULL OR page_number NOT BETWEEN 1 AND 10000
 THEN RAISE EXCEPTION 'Invalid filter' USING ERRCODE='22023'; END IF;
 SELECT jsonb_build_object('pending',count(*) FILTER(WHERE status='pending'),
 'processing',count(*) FILTER(WHERE status='processing'),'delivered',count(*) FILTER(WHERE status='delivered'),
 'dead',count(*) FILTER(WHERE status='dead'),
 'expired',count(*) FILTER(WHERE status='processing' AND lease_until<=clock_timestamp()))
 INTO summary FROM app_private.booking_outbox WHERE tenant_id=tenant AND branch_id=branch;
 SELECT coalesce(jsonb_agg(x ORDER BY x.created_at DESC,x.id DESC),'[]') INTO entries FROM (
  SELECT app_private.notification_delivery_status(tenant,branch,o.id) AS delivery,(SELECT jsonb_build_object('reason',r.reason,'generation',r.generation,'attempt',r.attempt,'created_at',r.created_at) FROM app_private.notification_attempt_results r WHERE r.outbox_id=o.id ORDER BY r.generation DESC,r.attempt DESC LIMIT 1) AS last_result,o.redrive_count,
   (o.booking_id IS NOT NULL AND o.status='dead' AND o.redrive_count<3 AND o.booking_version=k.version AND o.created_at>clock_timestamp()-interval '24 hours' AND (o.payload->>'starts_at')::timestamptz>clock_timestamp()) AS can_redrive,
   o.id,o.booking_id,o.booking_version,o.waitlist_entry_id,o.event,o.status,o.attempts,o.last_error,o.created_at,o.available_at,o.finished_at,
   (o.status='processing' AND o.lease_until<=clock_timestamp()) AS expired,
   c.name AS customer,p.name AS program,o.payload->>'starts_at' AS starts_at
  FROM app_private.booking_outbox o
  LEFT JOIN app.bookings k ON k.tenant_id=o.tenant_id AND k.branch_id=o.branch_id AND k.id=o.booking_id
  JOIN app.customers c ON c.tenant_id=o.tenant_id AND c.branch_id=o.branch_id AND c.id=(o.payload->>'customer_id')::uuid
  JOIN app.programs p ON p.tenant_id=o.tenant_id AND p.branch_id=o.branch_id AND p.id=(o.payload->>'program_id')::uuid
  WHERE o.tenant_id=tenant AND o.branch_id=branch AND (filter_status='all' OR o.status=filter_status)
  ORDER BY o.created_at DESC,o.id DESC LIMIT 50 OFFSET (page_number-1)*50
 ) x;
 SELECT EXISTS(SELECT 1 FROM app_private.booking_outbox WHERE tenant_id=tenant AND branch_id=branch
  AND (filter_status='all' OR status=filter_status) OFFSET page_number*50 LIMIT 1) INTO more;
 RETURN jsonb_build_object('counts',summary,'items',entries,'hasMore',more,'page',page_number,'status',filter_status);
END $$;
