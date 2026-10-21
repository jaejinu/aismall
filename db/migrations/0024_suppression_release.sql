-- Bounded, evidence-based release of the 0021 bounce/complaint suppression (D-20).
-- An operator may release only after the member renewed email consent later than the last bounce/complaint.
-- The release covers facts up to that moment; a newer bounce/complaint suppresses again. Consent is never rewritten.
CREATE TABLE app_private.notification_suppression_releases(
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 tenant_id uuid NOT NULL,branch_id uuid NOT NULL,customer_id uuid NOT NULL,
 actor_user_id uuid NOT NULL REFERENCES app.users(id),
 reason text NOT NULL CHECK(char_length(reason) BETWEEN 1 AND 200),
 through_at timestamptz NOT NULL,consent_version integer NOT NULL,
 created_at timestamptz NOT NULL DEFAULT now(),
 FOREIGN KEY(tenant_id,branch_id,customer_id) REFERENCES app.customers(tenant_id,branch_id,id)
);
CREATE INDEX notification_suppression_releases_customer ON app_private.notification_suppression_releases(tenant_id,branch_id,customer_id,through_at DESC);
REVOKE ALL ON app_private.notification_suppression_releases FROM PUBLIC,aismall_app,aismall_notification_worker,aismall_notification_webhook;

ALTER TABLE app.audit_events DROP CONSTRAINT audit_events_action_check;
ALTER TABLE app.audit_events ADD CONSTRAINT audit_events_action_check CHECK(action IN
 ('branch.renamed','organization.created','staff.invited','invitation.cancelled','invitation.accepted','staff.assigned','staff.revoked',
 'customer.created','program.created','session.created','booking.confirmed','booking.cancelled','booking.rescheduled','booking.attendance_recorded',
 'member.invited','member.linked','member.revoked','program.member_policy','request.created','request.approved','request.rejected','request.withdrawn',
 'waitlist.joined','waitlist.left','waitlist.consent_changed','waitlist.auto_confirmed','waitlist.seat_opened','waitlist.closed',
 'notification.suppression_released'));

-- Latest bounce/complaint fact attached to this branch customer through trusted receipts (NULL when none).
CREATE FUNCTION app_private.notification_last_suppressing_event(tenant uuid,branch uuid,customer uuid) RETURNS timestamptz
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT max(e.occurred_at) FROM app_private.booking_outbox o
 JOIN app_private.notification_receipts r ON r.outbox_id=o.id
 JOIN app_private.notification_delivery_events e ON e.email_id=r.email_id
 WHERE o.tenant_id=tenant AND o.branch_id=branch AND (o.payload->>'customer_id')::uuid=customer
 AND e.event_type IN ('email.bounced','email.complained');
$$;
REVOKE ALL ON FUNCTION app_private.notification_last_suppressing_event(uuid,uuid,uuid) FROM PUBLIC,aismall_app,aismall_notification_worker,aismall_notification_webhook;

CREATE OR REPLACE FUNCTION app_private.notification_recipient_suppressed(tenant uuid,branch uuid,customer uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
 SELECT coalesce(app_private.notification_last_suppressing_event(tenant,branch,customer)
  >coalesce((SELECT max(s.through_at) FROM app_private.notification_suppression_releases s WHERE s.tenant_id=tenant AND s.branch_id=branch AND s.customer_id=customer),'-infinity'::timestamptz),false);
$$;

CREATE FUNCTION app_private.release_notification_suppression(tenant uuid,branch uuid,customer uuid,reason text) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE latest timestamptz; target app_private.customer_links; pref app_private.notification_preferences; release_id uuid;
BEGIN
 PERFORM app_private.require_booking_operator(tenant,branch);
 IF reason IS NULL OR char_length(btrim(reason)) NOT BETWEEN 1 AND 200 THEN RAISE EXCEPTION 'Invalid reason' USING ERRCODE='22023'; END IF;
 -- Serialize releases per customer; the customer row also proves the branch scope.
 PERFORM 1 FROM app.customers WHERE tenant_id=tenant AND branch_id=branch AND id=customer FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Access denied' USING ERRCODE='42501'; END IF;
 IF NOT app_private.notification_recipient_suppressed(tenant,branch,customer) THEN RAISE EXCEPTION 'Not suppressed' USING ERRCODE='22023'; END IF;
 IF (SELECT count(*) FROM app_private.notification_suppression_releases WHERE tenant_id=tenant AND branch_id=branch AND customer_id=customer)>=3
 THEN RAISE EXCEPTION 'Release limit reached' USING ERRCODE='22023'; END IF;
 latest:=app_private.notification_last_suppressing_event(tenant,branch,customer);
 -- Evidence: the member's own opt-in, made after the last bounce/complaint, on the active link.
 SELECT * INTO target FROM app_private.customer_links WHERE tenant_id=tenant AND branch_id=branch AND customer_id=customer AND status='active';
 IF NOT FOUND THEN RAISE EXCEPTION 'Fresh consent required' USING ERRCODE='22023'; END IF;
 SELECT * INTO pref FROM app_private.notification_preferences WHERE link_id=target.id;
 IF NOT FOUND OR NOT pref.enabled OR pref.enabled_at<=latest THEN RAISE EXCEPTION 'Fresh consent required' USING ERRCODE='22023'; END IF;
 INSERT INTO app_private.notification_suppression_releases(tenant_id,branch_id,customer_id,actor_user_id,reason,through_at,consent_version)
 VALUES(tenant,branch,customer,app_private.user_id(),btrim(reason),latest,pref.version) RETURNING id INTO release_id;
 INSERT INTO app.audit_events(tenant_id,branch_id,actor_user_id,action,details)
 VALUES(tenant,branch,app_private.user_id(),'notification.suppression_released',jsonb_build_object('id',release_id,'customer_id',customer,'through_at',latest,'consent_version',pref.version,'reason',btrim(reason)));
 RETURN release_id;
END $$;
REVOKE ALL ON FUNCTION app_private.release_notification_suppression(uuid,uuid,uuid,text) FROM PUBLIC,aismall_notification_worker,aismall_notification_webhook;
GRANT EXECUTE ON FUNCTION app_private.release_notification_suppression(uuid,uuid,uuid,text) TO aismall_app;

-- Monitor projection: current suppression state and release count per item, keyed by the payload customer.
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
   c.id AS customer_id,c.name AS customer,p.name AS program,o.payload->>'starts_at' AS starts_at,
   app_private.notification_recipient_suppressed(o.tenant_id,o.branch_id,c.id) AS suppressed,
   (SELECT count(*) FROM app_private.notification_suppression_releases s WHERE s.tenant_id=o.tenant_id AND s.branch_id=o.branch_id AND s.customer_id=c.id)::integer AS release_count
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
