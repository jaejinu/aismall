import {before,after,test} from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {Pool} from 'pg';
import {createFirstOrganization} from '../src/server/services/organizations';
import {listBranches} from '../src/server/services/branches';
import {confirmBooking,cancelBooking,createCustomer,createProgram,createSession,getBookings} from '../src/server/services/bookings';
import {joinWaitlist,leaveWaitlist,setWaitlistConsent,getStaffWaitlist,cancelMemberBooking,inviteCustomer,acceptCustomer,getMemberBookings,requestMemberBooking,setMemberPolicy} from '../src/server/services/member-bookings';
import {setNotificationPreference} from '../src/server/services/member-bookings';
import {claimScopedBookingNotifications,prepareBookingNotification,recordNotificationResult} from '../src/server/notifications/outbox';
import {bookingEmail} from '../src/server/notifications/worker';
import {getNotificationMonitor,redriveNotification} from '../src/server/services/notification-monitor';
import type {SessionProvider} from '../src/server/auth/session';
const db=new Pool({connectionString:process.env.TEST_DATABASE_URL,max:6}),admin=new Pool({connectionString:process.env.TEST_DATABASE_ADMIN_URL});
const worker=new Pool({connectionString:process.env.TEST_DATABASE_ADMIN_URL,options:'-c role=aismall_notification_worker',max:2});
const owner=randomUUID(),member=randomUUID(),other=randomUUID(),staff=randomUUID();
const auth=(userId:string=owner,verifiedEmail='wait@example.test'):SessionProvider=>({getVerifiedSession:async()=>({userId,verifiedEmail,expiresAt:Date.now()+60000})});
const code=(c:string)=>(e:unknown)=>(e as {code:string}).code===c;
let scope:{tenantId:string;branchId:string},customer:string,customer2:string,walkIn:string,program:string,link:string,link2:string;
const snapshot=async(user:string)=>(await getMemberBookings(db,auth(user)))[0];
async function session(capacity=1,hours=72){return createSession(db,auth(),scope,{programId:program,startsAt:new Date(Date.now()+hours*3600000).toISOString(),endsAt:new Date(Date.now()+(hours+1)*3600000).toISOString(),capacity});}
// A full session: the walk-in customer takes the only seat through the staff path.
async function fullSession(){const s=await session();const booking=await confirmBooking(db,auth(),scope,{sessionId:s,customerId:walkIn,requestId:randomUUID()});return {s,booking};}
const bookingVersion=async(id:string)=>(await admin.query('SELECT version,status FROM app.bookings WHERE id=$1',[id])).rows[0] as {version:number;status:string};
const moveSession=(id:string,minutes:number)=>admin.query("UPDATE app.sessions SET starts_at=now()+make_interval(mins=>$2::int),ends_at=now()+make_interval(mins=>$2::int+60) WHERE id=$1",[id,minutes]);
before(async()=>{
 for(const id of [owner,member,other,staff])await admin.query("INSERT INTO app.users(id,auth_issuer,auth_subject) VALUES($1,'waitlist-test',$2)",[id,id]);
 const tenantId=await createFirstOrganization(db,auth(),'Waitlist tests','One');scope={tenantId,branchId:(await listBranches(db,auth(),tenantId))[0].id};
 const m=(await admin.query("INSERT INTO app.staff_memberships(tenant_id,user_id,role) VALUES($1,$2,'branch_staff') RETURNING id",[tenantId,staff])).rows[0].id;
 await admin.query("INSERT INTO app.branch_assignments(tenant_id,membership_id,branch_id,role) VALUES($1,$2,$3,'staff')",[tenantId,m,scope.branchId]);
 customer=await createCustomer(db,auth(),scope,'Waiting one');customer2=await createCustomer(db,auth(),scope,'Waiting two');walkIn=await createCustomer(db,auth(),scope,'Walk in');
 program=await createProgram(db,auth(),scope,'Group class');
 await setMemberPolicy(db,auth(),scope,program,true,24);
 const t1=await inviteCustomer(db,auth(),scope,customer,'wait@example.test');await acceptCustomer(db,auth(member,'wait@example.test'),t1);link=(await snapshot(member)).id;
 const t2=await inviteCustomer(db,auth(),scope,customer2,'other@example.test');await acceptCustomer(db,auth(other,'other@example.test'),t2);link2=(await snapshot(other)).id;
});
after(async()=>{await db.end();await admin.end();await worker.end();});

test('members join only a full session, once, in join order; waiting is not a booking',async()=>{
 const open=await session();
 await assert.rejects(joinWaitlist(db,auth(member),link,open,false),code('22023'));
 const {s}=await fullSession();
 await assert.rejects(joinWaitlist(db,auth(other),link,s,false),code('42501'));
 const entry=await joinWaitlist(db,auth(member),link,s,false);
 await assert.rejects(joinWaitlist(db,auth(member),link,s,true),code('22023'));
 await assert.rejects(requestMemberBooking(db,auth(member),link,s,randomUUID()),code('P0002'));
 const second=await joinWaitlist(db,auth(other),link2,s,true);
 const mine=await snapshot(member),theirs=await snapshot(other);
 assert.deepEqual(mine.waitlists.map(w=>[w.id,w.status,w.position,w.auto_confirm]),[[entry,'waiting',1,false]]);
 assert.deepEqual(theirs.waitlists.map(w=>[w.id,w.status,w.position,w.auto_confirm]),[[second,'waiting',2,true]]);
 assert.equal(mine.sessions.find(x=>x.id===s)?.waiting,2);
 assert.equal(mine.bookings.length,0);
 assert.equal((await getBookings(db,auth(),scope)).sessions.find(x=>x.id===s)?.confirmed,1);
 const queue=await getStaffWaitlist(db,auth(),scope);
 assert.deepEqual(queue.filter(q=>q.session_id===s).map(q=>q.customer),['Waiting one','Waiting two']);
 await assert.rejects(getStaffWaitlist(db,auth(staff),scope),code('42501'));
 assert.equal((await db.query('SELECT * FROM app.waitlist_entries')).rowCount,0); // RLS: nothing without tenant context
 await assert.rejects(db.query("INSERT INTO app.waitlist_entries(tenant_id,branch_id,link_id,customer_id,session_id) VALUES($1,$2,$3,$4,$5)",[scope.tenantId,scope.branchId,link,customer,s]),code('42501'));
});

test('consent can change while waiting; leaving frees the position; stale versions are rejected',async()=>{
 const {s}=await fullSession();
 const first=await joinWaitlist(db,auth(member),link,s,false),second=await joinWaitlist(db,auth(other),link2,s,false);
 await assert.rejects(setWaitlistConsent(db,auth(other),link2,first,1,true),code('40001'));
 await setWaitlistConsent(db,auth(member),link,first,1,true);
 await assert.rejects(setWaitlistConsent(db,auth(member),link,first,1,false),code('40001'));
 const changed=(await snapshot(member)).waitlists.find(w=>w.id===first);
 assert.deepEqual([changed?.version,changed?.auto_confirm],[2,true]);
 assert.equal((await admin.query('SELECT consent_at IS NOT NULL AS c FROM app.waitlist_entries WHERE id=$1',[first])).rows[0].c,true);
 await leaveWaitlist(db,auth(member),link,first,2);
 await assert.rejects(leaveWaitlist(db,auth(member),link,first,3),code('40001'));
 assert.equal((await snapshot(other)).waitlists.find(w=>w.id===second)?.position,1);
 assert.equal((await snapshot(member)).waitlists.find(w=>w.id===first)?.status,'left');
 await joinWaitlist(db,auth(member),link,s,false); // rejoin after leaving is allowed; new entry goes to the back
 assert.equal((await snapshot(member)).waitlists.find(w=>w.session_id===s&&w.status==='waiting')?.position,2);
});

test('default policy: a released seat is announced, nobody is auto-confirmed, first-come applies',async()=>{
 const {s,booking}=await fullSession();
 await joinWaitlist(db,auth(member),link,s,true);
 await joinWaitlist(db,auth(other),link2,s,true);
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 const mine=await snapshot(member);
 assert.equal(mine.waitlists.find(w=>w.session_id===s)?.status,'waiting');
 assert.equal(mine.bookings.length,0);
 assert.equal(mine.sessions.find(x=>x.id===s)?.confirmed,0);
 const audit=await admin.query("SELECT details FROM app.audit_events WHERE tenant_id=$1 AND action='waitlist.seat_opened' AND details->>'session_id'=$2",[scope.tenantId,s]);
 assert.deepEqual(audit.rows.map(r=>[r.details.open_seats,r.details.waiting]),[[1,2]]);
 await requestMemberBooking(db,auth(other),link2,s,randomUUID()); // first-come: a normal request now works
});

test('auto-confirm needs program flag and member consent; order is join time among consenting members; booking notification is enqueued',async()=>{
 await setMemberPolicy(db,auth(),scope,program,true,24,'manual',true);
 const {s,booking}=await fullSession();
 const first=await joinWaitlist(db,auth(member),link,s,false),second=await joinWaitlist(db,auth(other),link2,s,true);
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 const mine=await snapshot(member),theirs=await snapshot(other);
 assert.equal(mine.waitlists.find(w=>w.id===first)?.status,'waiting');
 const confirmed=theirs.waitlists.find(w=>w.id===second);
 assert.equal(confirmed?.status,'confirmed');
 const won=theirs.bookings.find(b=>b.id===confirmed?.booking_id);
 assert.deepEqual([won?.status,won?.from_waitlist,won?.cancellable],['confirmed',true,true]);
 assert.equal((await getBookings(db,auth(),scope)).sessions.find(x=>x.id===s)?.confirmed,1);
 const outbox=await admin.query("SELECT event FROM app_private.booking_outbox WHERE booking_id=$1",[won!.id]);
 assert.deepEqual(outbox.rows.map(r=>r.event),['booking.confirmed']);
 const audit=await admin.query("SELECT action FROM app.audit_events WHERE tenant_id=$1 AND details->>'id' IN ($2,$3) ORDER BY action",[scope.tenantId,won!.id,second]);
 assert.deepEqual(audit.rows.map(r=>r.action),['booking.confirmed','waitlist.auto_confirmed','waitlist.joined']);
 // The remaining waiting member (no consent) was announced the seat only if one is still open: none here.
 assert.equal((await admin.query("SELECT count(*)::int AS n FROM app.audit_events WHERE action='waitlist.seat_opened' AND details->>'session_id'=$1",[s])).rows[0].n,0);
});

test('auto-confirmed member may cancel within 1 hour even inside the 24h deadline; no auto-confirm under 3 hours',async()=>{
 const {s,booking}=await fullSession();
 const first=await joinWaitlist(db,auth(member),link,s,true),second=await joinWaitlist(db,auth(other),link2,s,true);
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 const won=(await snapshot(member)).bookings.find(b=>b.from_waitlist&&b.status==='confirmed');
 assert.ok(won);
 await moveSession(s,150);
 const view=await snapshot(member);
 assert.equal(view.bookings.find(b=>b.id===won.id)?.cancellable,true);
 assert.equal(view.bookings.find(b=>b.id===won.id)?.reschedulable,false);
 await cancelMemberBooking(db,auth(member),link,won.id,won.version,'Changed plans');
 assert.equal((await bookingVersion(won.id)).status,'cancelled');
 // Seat released under 3h: the consenting second member stays waiting and is told a seat opened.
 const theirs=await snapshot(other);
 assert.equal(theirs.waitlists.find(w=>w.id===second)?.status,'waiting');
 assert.equal(theirs.waitlists.find(w=>w.id===second)?.auto_confirm_possible,false);
 assert.equal(theirs.bookings.filter(b=>b.session_id===s&&b.status==='confirmed').length,0);
 assert.equal((await admin.query("SELECT count(*)::int AS n FROM app.audit_events WHERE action='waitlist.seat_opened' AND details->>'session_id'=$1",[s])).rows[0].n,1);
 assert.equal((await snapshot(member)).waitlists.find(w=>w.id===first)?.status,'confirmed');
});

test('grace expires after 1 hour; a normal booking inside 24h stays locked',async()=>{
 const {s,booking}=await fullSession();
 await joinWaitlist(db,auth(member),link,s,true);
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 const won=(await snapshot(member)).bookings.find(b=>b.from_waitlist&&b.status==='confirmed')!;
 await admin.query("UPDATE app.waitlist_entries SET resolved_at=now()-interval '61 minutes' WHERE booking_id=$1",[won.id]);
 await moveSession(s,600);
 assert.equal((await snapshot(member)).bookings.find(b=>b.id===won.id)?.cancellable,false);
 await assert.rejects(cancelMemberBooking(db,auth(member),link,won.id,won.version,'Too late'),code('22023'));
});

test('a member already holding a seat is skipped; audit failure rolls the whole release back',async()=>{
 const {s,booking}=await fullSession();
 const entry=await joinWaitlist(db,auth(member),link,s,true);
 await admin.query("ALTER TABLE app.audit_events ADD CONSTRAINT fail_waitlist_audit CHECK(action<>'waitlist.auto_confirmed') NOT VALID");
 try{await assert.rejects(cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled'));}
 finally{await admin.query('ALTER TABLE app.audit_events DROP CONSTRAINT fail_waitlist_audit');}
 assert.deepEqual(await bookingVersion(booking),{version:1,status:'confirmed'});
 assert.equal((await snapshot(member)).waitlists.find(w=>w.id===entry)?.status,'waiting');
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 assert.equal((await snapshot(member)).waitlists.find(w=>w.id===entry)?.status,'confirmed');
 // Second seat opens while the member already holds one: the stale entry is closed, not double-booked.
 const bigger=await session(2);
 const seat=await confirmBooking(db,auth(),scope,{sessionId:bigger,customerId:walkIn,requestId:randomUUID()});
 await confirmBooking(db,auth(),scope,{sessionId:bigger,customerId:customer2,requestId:randomUUID()});
 const stale=await joinWaitlist(db,auth(member),link,bigger,true);
 await admin.query("UPDATE app.waitlist_entries SET customer_id=$2 WHERE id=$1",[stale,customer2]); // simulate a customer who got a seat another way
 await cancelBooking(db,auth(),scope,seat,1,'Walk-in cancelled');
 assert.equal((await admin.query('SELECT status FROM app.waitlist_entries WHERE id=$1',[stale])).rows[0].status,'closed');
 assert.equal((await getBookings(db,auth(),scope)).sessions.find(x=>x.id===bigger)?.confirmed,1);
});

test('a released seat enqueues one first-come notice per waiting member; sending rechecks consent, seat and waiting state; no redrive',async()=>{
 await setMemberPolicy(db,auth(),scope,program,true,24,'manual',false);
 await admin.query("INSERT INTO app_private.notification_channels(tenant_id,branch_id,email_enabled) VALUES($1,$2,true) ON CONFLICT(tenant_id,branch_id) DO UPDATE SET email_enabled=true",[scope.tenantId,scope.branchId]);
 await setNotificationPreference(db,auth(member),link,true,0);
 await admin.query("UPDATE app_private.booking_outbox SET status='delivered',lease_token=NULL,lease_until=NULL,finished_at=now() WHERE tenant_id=$1 AND status IN ('pending','processing')",[scope.tenantId]);
 const {s,booking}=await fullSession();
 const mine=await joinWaitlist(db,auth(member),link,s,false),theirs=await joinWaitlist(db,auth(other),link2,s,true);
 await cancelBooking(db,auth(),scope,booking,1,'Walk-in cancelled');
 const rows=(await admin.query("SELECT waitlist_entry_id,booking_id,booking_version,event,payload FROM app_private.booking_outbox WHERE waitlist_entry_id IN ($1,$2) ORDER BY created_at,id",[mine,theirs])).rows;
 rows.sort((x,y)=>[mine,theirs].indexOf(x.waitlist_entry_id)-[mine,theirs].indexOf(y.waitlist_entry_id));
 assert.deepEqual(rows.map(r=>[r.waitlist_entry_id,r.booking_id,r.booking_version,r.event,r.payload.open_seats,r.payload.customer_id]),
  [[mine,null,null,'waitlist.seat_opened',1,customer],[theirs,null,null,'waitlist.seat_opened',1,customer2]]);
 assert.ok(!JSON.stringify(rows).includes('Waiting'));assert.ok(!JSON.stringify(rows).includes('example.test'));
 const jobs=(await claimScopedBookingNotifications(worker,scope,10)).filter(j=>j.event==='waitlist.seat_opened');
 const job=(id:string)=>jobs.find(j=>j.payload.entry_id===id)!;
 assert.equal(jobs.length,2);assert.equal(job(mine).booking_id,null);
 const ok=await prepareBookingNotification(worker,job(mine).id,job(mine).lease_token);
 assert.deepEqual([ok.allowed,ok.allowed?ok.recipient:null],[true,'wait@example.test']);
 assert.deepEqual(await prepareBookingNotification(worker,job(theirs).id,job(theirs).lease_token),{allowed:false,reason:'consent_missing'});
 const mail=bookingEmail(job(mine),'wait@example.test');
 assert.equal(mail.subject,'대기 중인 수업에 자리가 났어요');assert.ok(mail.text.includes('선착순'));assert.equal(mail.idempotencyKey,job(mine).id);
 // The member leaves: their notice is superseded. The seat is taken again: the other notice is superseded too.
 await leaveWaitlist(db,auth(member),link,mine,1);
 assert.deepEqual(await prepareBookingNotification(worker,job(mine).id,job(mine).lease_token),{allowed:false,reason:'superseded'});
 const refill=await confirmBooking(db,auth(),scope,{sessionId:s,customerId:walkIn,requestId:randomUUID()});
 assert.deepEqual(await prepareBookingNotification(worker,job(theirs).id,job(theirs).lease_token),{allowed:false,reason:'superseded'});
 // One notice per entry per hour, however many seats are released in between.
 const count=async()=>(await admin.query('SELECT count(*)::int AS n FROM app_private.booking_outbox WHERE waitlist_entry_id=$1',[theirs])).rows[0].n;
 await cancelBooking(db,auth(),scope,refill,1,'Walk-in cancelled');
 assert.equal(await count(),1);
 await admin.query("UPDATE app_private.booking_outbox SET created_at=now()-interval '2 hours' WHERE waitlist_entry_id=$1",[theirs]);
 const again=await confirmBooking(db,auth(),scope,{sessionId:s,customerId:walkIn,requestId:randomUUID()});
 await cancelBooking(db,auth(),scope,again,1,'Walk-in cancelled');
 assert.equal(await count(),2);
 // The branch monitor names the customer from the ID-only payload; a failed notice is never redriven.
 assert.equal(await recordNotificationResult(worker,job(theirs).id,job(theirs).lease_token,'transport_permanent'),'dead');
 const shown=(await getNotificationMonitor(db,auth(),scope,'dead')).items.find(i=>i.id===job(theirs).id);
 assert.deepEqual([shown?.event,shown?.customer,shown?.booking_id,shown?.waitlist_entry_id,shown?.can_redrive],['waitlist.seat_opened','Waiting two',null,theirs,false]);
 await assert.rejects(redriveNotification(db,auth(),scope,job(theirs).id,0),code('40001'));
 // An auto-confirmed member gets the booking notification, not a seat notice.
 await setMemberPolicy(db,auth(),scope,program,true,24,'manual',true);
 const full=await fullSession();
 const winner=await joinWaitlist(db,auth(member),link,full.s,true);
 await cancelBooking(db,auth(),scope,full.booking,1,'Walk-in cancelled');
 assert.equal((await admin.query('SELECT count(*)::int AS n FROM app_private.booking_outbox WHERE waitlist_entry_id=$1',[winner])).rows[0].n,0);
 assert.equal((await snapshot(member)).waitlists.find(w=>w.id===winner)?.status,'confirmed');
});
