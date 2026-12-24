import {randomUUID} from 'node:crypto';
import * as L from './qa-lib';
import {createCustomer,confirmBooking,getBookings} from '/Users/jaejinu/Developer/aismall/src/server/services/bookings';
import {inviteCustomer,acceptCustomer,getMemberBookings,getMemberAdministration,requestMemberBooking,joinWaitlist} from '/Users/jaejinu/Developer/aismall/src/server/services/member-bookings';
import {claimScopedBookingNotifications,prepareBookingNotification} from '/Users/jaejinu/Developer/aismall/src/server/notifications/outbox';
const {db,admin,worker,auth,attempt,record,session,member,program}=L;
const o=await L.org('QA-R2-G1');
const X=await L.org('QA-R2-X');
const manual=await program(o,'G1 관리자확인 프로그램');
const autoP=await program(o,'G1 자동확정 프로그램',{mode:'automatic'});
const two=await program(o,'G1 2시간마감 프로그램',{hours:2});
// ---------- U01 ----------
{
 const customer=await createCustomer(db,auth(o.owner),o.scope,'한지우');
 const uid=await L.user();
 const code=await inviteCustomer(db,auth(o.owner),o.scope,customer,'u01@example.test');
 const wrong=await attempt(acceptCustomer(db,auth(uid,'someone-else@example.test'),code));
 const right=await attempt(acceptCustomer(db,auth(uid,'u01@example.test'),code));
 const again=await attempt(acceptCustomer(db,auth(uid,'u01@example.test'),code));
 const snap=(await getMemberBookings(db,auth(uid,'u01@example.test')))[0];
 const adminSnap=await getMemberAdministration(db,auth(o.owner),o.scope);
 const linkRow=adminSnap.links.find(l=>l.customer==='한지우');
 record('U01-3',{wrongEmail:wrong,rightEmail:right.ok,secondUse:again,linkId:snap?.id,branch:snap?.branch,org:snap?.organization,sessionsVisible:snap?.sessions.length,bookings:snap?.bookings.length,adminLink:linkRow,codeExposedInAdminSnapshot:JSON.stringify(adminSnap).includes(code),codeLength:code.length});
}
// ---------- U02 ----------
{
 const m=await member(o,'오세진','u02@example.test');
 const s1=await session(o,manual,72*60,3);
 const s2=await session(o,autoP,80*60,2);
 const before=await m.snap();
 const visible=before.sessions.map(s=>({id:s.id,name:s.name,starts_at:s.starts_at,capacity:s.capacity,confirmed:s.confirmed,confirmation_mode:s.confirmation_mode,keys:Object.keys(s).sort()}));
 const chosen=before.sessions.find(s=>s.id===s1)!;
 const req=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s1,randomUUID(),'manual');
 const row=await L.requestRow(req);
 record('U02-1',{visibleSessions:visible,chosen:{id:chosen.id,name:chosen.name},savedRequest:row,match:row.session_id===s1,status:row.status,seatHeld:(await getBookings(db,auth(o.owner),o.scope)).sessions.find(x=>x.id===s1)?.confirmed});
 record('U02-2',{note:'가격·소요시간 필드 없음',sessionKeys:visible[0].keys,hasPrice:visible[0].keys.some(k=>/price|fee|amount/.test(k)),hasEnd:visible[0].keys.some(k=>/ends|duration/.test(k))});
 const mismatch=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'manual'));
 const okAuto=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'automatic'));
 const after=await m.snap();
 const b=after.bookings.find(x=>x.session_id===s2);
 record('U02-3',{modeMismatch:mismatch,correctMode:okAuto.ok,requestRow:okAuto.ok?await L.requestRow(okAuto.value):null,booking:b?{status:b.status,session_id:b.session_id,version:b.version}:null,outbox:b?await L.outboxFor(b.id):null,confirmedCount:(await getBookings(db,auth(o.owner),o.scope)).sessions.find(x=>x.id===s2)?.confirmed});
}
// ---------- U03 ----------
{
 const m=await member(o,'윤보라','u03@example.test');
 const late24=await session(o,manual,23*60+50,2), ok24=await session(o,manual,24*60+10,2);
 const r1=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,late24,randomUUID()));
 const r2=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,ok24,randomUUID()));
 const vis=(await m.snap()).sessions.map(s=>s.id);
 record('U03-1',{deadlineHours:24,at23h50:r1,at24h10:r2.ok,late24Listed:vis.includes(late24),ok24Listed:vis.includes(ok24)});
 const late2=await session(o,two,110,2), ok2=await session(o,two,130,2);
 const r3=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,late2,randomUUID()));
 const r4=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,ok2,randomUUID()));
 record('U03-2',{deadlineHours:2,at1h50:r3,at2h10:r4.ok});
 // midnight-crossing session: KST tomorrow+1 23:30 -> +90min
 const kst=new Date(Date.now()+9*3600000); kst.setUTCDate(kst.getUTCDate()+2); kst.setUTCHours(23,30,0,0); const startUtc=new Date(kst.getTime()-9*3600000);
 const mid=await attempt((async()=>{const {createSession}=await import('/Users/jaejinu/Developer/aismall/src/server/services/bookings');return createSession(db,auth(o.owner),o.scope,{programId:manual,startsAt:startUtc.toISOString(),endsAt:new Date(startUtc.getTime()+90*60000).toISOString(),capacity:2});})());
 let midInfo:unknown=null;
 if(mid.ok){const s=(await m.snap()).sessions.find(x=>x.id===mid.value);const r=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,mid.value,randomUUID()));const row=(await admin.query("SELECT to_char(starts_at AT TIME ZONE 'Asia/Seoul','YYYY-MM-DD HH24:MI') s,to_char(ends_at AT TIME ZONE 'Asia/Seoul','YYYY-MM-DD HH24:MI') e FROM app.sessions WHERE id=$1",[mid.value])).rows[0];midInfo={visible:!!s,starts_at:s?.starts_at,kst:row,request:r.ok?'pending':r};}
 record('U03-3',{created:mid,midInfo});
 const full=await session(o,manual,72*60,1);
 const other=await createCustomer(db,auth(o.owner),o.scope,'자리채움');
 await confirmBooking(db,auth(o.owner),o.scope,{sessionId:full,customerId:other,requestId:randomUUID()});
 const snapFull=(await m.snap()).sessions.find(x=>x.id===full);
 const rFull=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,full,randomUUID()));
 const w=await attempt(joinWaitlist(db,auth(m.uid,m.email),m.link,full,false));
 const wl=(await m.snap()).waitlists.find(x=>x.session_id===full);
 record('U03-5',{fullSessionShown:snapFull?{capacity:snapFull.capacity,confirmed:snapFull.confirmed,waiting:snapFull.waiting}:null,requestOnFull:rFull,waitlistJoin:w.ok,entry:wl?{status:wl.status,position:wl.position,auto_confirm:wl.auto_confirm}:null,bookingsAfter:(await m.snap()).bookings.length});
}
// ---------- U04 ----------
{
 const padded=await attempt(createCustomer(db,auth(o.owner),o.scope,'  임도현  '));
 const blank=await attempt(createCustomer(db,auth(o.owner),o.scope,'   '));
 const stored=padded.ok?(await admin.query('SELECT name,length(name) len FROM app.customers WHERE id=$1',[padded.value])).rows[0]:null;
 record('U04-2',{padded:padded.ok,stored,blank});
 const c=await createCustomer(db,auth(o.owner),o.scope,'임도현');
 const uid=await L.user();
 const code1=await inviteCustomer(db,auth(o.owner),o.scope,c,'U04@Example.test');
 const caseMismatch=await attempt(acceptCustomer(db,auth(uid,'u04@example.test'),code1));
 let exact:unknown=null; if(!caseMismatch.ok){const code2=await inviteCustomer(db,auth(o.owner),o.scope,c,'u04@example.test');exact=await attempt(acceptCustomer(db,auth(uid,'u04@example.test'),code2));}
 const inviteSpace=await attempt(inviteCustomer(db,auth(o.owner),o.scope,c,' u04b@example.test '));
 record('U04-3',{invitedAs:'U04@Example.test',acceptedWith:'u04@example.test',caseMismatch,exactRetry:exact,inviteWithSpaces:inviteSpace});
 const key=randomUUID();
 const a=await createCustomer(db,auth(o.owner),o.scope,'임도현 재시도',key);
 const b=await createCustomer(db,auth(o.owner),o.scope,'임도현 재시도',key);
 const conflict=await attempt(createCustomer(db,auth(o.owner),o.scope,'다른 이름',key));
 const count=(await admin.query("SELECT count(*)::int n FROM app.customers WHERE branch_id=$1 AND name='임도현 재시도'",[o.scope.branchId])).rows[0].n;
 record('U04-4',{sameId:a===b,count,differentInputSameKey:conflict});
}
// ---------- U05 ----------
{
 const m=await member(o,'강민재','u05@example.test');
 const s=await session(o,manual,72*60,2);
 const booking=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s,customerId:m.customer,requestId:randomUUID()});
 const snap=await m.snap();
 const mine=snap.bookings.find(b=>b.id===booking);
 record('U05-1',{notificationPref:snap.notification,visible:!!mine,booking:mine?{status:mine.status,name:mine.name,starts_at:mine.starts_at,cancellable:mine.cancellable}:null});
 const other=await member(o,'다른회원','u05b@example.test');
 const stranger=await L.user();
 const otherSees=(await other.snap()).bookings.some(b=>b.id===booking);
 const strangerSnap=await getMemberBookings(db,auth(stranger,'nobody@example.test'));
 const xOwner=await attempt(getBookings(db,auth(X.owner),o.scope));
 const rls=(await db.query('SELECT count(*)::int n FROM app.bookings')).rows[0].n;
 record('U05-2',{otherMemberSees:otherSees,strangerConnections:strangerSnap.length,otherOrgOwnerReadsThisBranch:xOwner,runtimeWithoutContextRows:rls});
 const ob=await L.outboxFor(booking);
 const jobs=await claimScopedBookingNotifications(worker,o.scope,20);
 const job=jobs.find(j=>j.booking_id===booking);
 const prep=job?await prepareBookingNotification(worker,job.id,job.lease_token):null;
 record('U05-3',{outboxRows:ob,claimed:!!job,prepare:prep,consentDefault:snap.notification});
}
L.flush('group1-results'); await L.end();
