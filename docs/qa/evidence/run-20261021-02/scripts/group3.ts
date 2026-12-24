import {randomUUID} from 'node:crypto';
import * as L from './qa-lib';
import {createCustomer,confirmBooking,cancelBooking,getBookings,createProgram} from '/Users/jaejinu/Developer/aismall/src/server/services/bookings';
import {requestMemberBooking,cancelMemberBooking,rescheduleMemberBooking,joinWaitlist,setMemberPolicy} from '/Users/jaejinu/Developer/aismall/src/server/services/member-bookings';
const {db,admin,auth,attempt,record,session,member,program}=L;
const o=await L.org('QA-R2-G3');
const manual=await program(o,'G3 관리자확인');
const autoP=await program(o,'G3 자동확정',{mode:'automatic'});
const waitAuto=await program(o,'G3 대기자동확정',{waitlistAuto:true});
const move=(id:string,startMin:number)=>admin.query("UPDATE app.sessions SET starts_at=now()+make_interval(mins=>$2::int),ends_at=now()+make_interval(mins=>$2::int+60) WHERE id=$1",[id,startMin]);
const confirmedOf=async(s:string)=>(await getBookings(db,auth(o.owner),o.scope)).sessions.find(x=>x.id===s)?.confirmed;
// ---------- U11 ----------
{
 const m=await member(o,'홍지훈','u11@example.test');
 const s=await session(o,manual,72*60,2);
 const b=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s,customerId:m.customer,requestId:randomUUID()});
 await move(s,120);
 const snap=(await m.snap()).bookings.find(x=>x.id===b)!;
 const r=await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,b,1,'급한 일이 생겼어요'));
 record('U11-1',{hoursBefore:2,cancellableShown:snap.cancellable,cancelAttempt:r,bookingAfter:await L.bookingRow(b),seat:await confirmedOf(s),adminNotificationRows:(await admin.query("SELECT count(*)::int n FROM app_private.booking_outbox WHERE booking_id=$1 AND booking_version>1",[b])).rows[0].n,penaltyFields:/penalty|flag/.test(JSON.stringify(await m.snap()))});
 // U11-2 grace cancel after waitlist auto-confirm
 const walk=await createCustomer(db,auth(o.owner),o.scope,'자리채움11');
 const fs=await session(o,waitAuto,30*60,1);
 const wb=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:fs,customerId:walk,requestId:randomUUID()});
 const entry=await joinWaitlist(db,auth(m.uid,m.email),m.link,fs,true);
 await cancelBooking(db,auth(o.owner),o.scope,wb,1,'고객 요청');
 const after=await m.snap();
 const promoted=after.bookings.find(x=>x.session_id===fs);
 const wl=after.waitlists.find(x=>x.id===entry);
 await move(fs,120); // now inside the 24h window, still before start
 const snap2=(await m.snap()).bookings.find(x=>x.session_id===fs)!;
 const grace=promoted?await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,promoted.id,promoted.version,'자동 확정 취소')):null;
 const audit=promoted?await L.audits('booking.cancelled',promoted.id):[];
 record('U11-2',{promoted:promoted?{status:promoted.status,from_waitlist:promoted.from_waitlist,version:promoted.version}:null,waitlistEntry:wl?{status:wl.status,resolution:wl.resolution}:null,cancellableWithin1h:snap2?.cancellable,graceCancel:grace,auditGrace:audit.map(a=>a.details?.grace),seatAfter:await confirmedOf(fs)});
 // U11-5 normal cancel 25h+ before
 const s5=await session(o,manual,72*60,2);
 const b5=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s5,customerId:m.customer,requestId:randomUUID()});
 const ok=await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,b5,1,'일정이 바뀌었어요'));
 record('U11-5',{cancel:ok.ok,row:await L.bookingRow(b5),seat:await confirmedOf(s5),audit:(await L.audits('booking.cancelled',b5)).map(a=>({actor:a.actor_user_id===m.uid?'member':'other',source:a.details?.source})),outbox:await L.outboxFor(b5)});
}
// ---------- U12 ----------
{
 const m=await member(o,'권나래','u12@example.test');
 const s1=await session(o,manual,72*60,2), s2=await session(o,manual,73*60,2);
 const b=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s1,customerId:m.customer,requestId:randomUUID()});
 const r=await attempt(rescheduleMemberBooking(db,auth(m.uid,m.email),m.link,b,s2,1,'한 시간 늦게 갈게요'));
 const row=await L.bookingRow(b);
 const pending=(await admin.query("SELECT count(*)::int n FROM app.member_requests WHERE link_id=$1 AND status='pending'",[m.link]).catch(()=>({rows:[{n:'n/a'}]}))).rows[0].n;
 record('U12-1',{programMode:'manual',reschedule:r.ok?'ok':r,bookingAfter:row,sameId:row.id===b,s1Seat:await confirmedOf(s1),s2Seat:await confirmedOf(s2),newPendingRequests:pending,memberView:(await m.snap()).bookings.filter(x=>x.id===b).map(x=>({status:x.status,session:x.session_id===s2?'s2':'s1'}))});
 record('U12-2',{outbox:await L.outboxFor(b),v2Count:(await L.outboxFor(b)).filter(x=>x.booking_version===2).length});
 const s3=await session(o,manual,20*60,2);
 const toSoon=await attempt(rescheduleMemberBooking(db,auth(m.uid,m.email),m.link,b,s3,2,'더 빨리'));
 const bSoon=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s3,customerId:m.customer,requestId:randomUUID()});
 const fromSoon=await attempt(rescheduleMemberBooking(db,auth(m.uid,m.email),m.link,bSoon,s1,1,'미루기'));
 const otherProg=await session(o,autoP,80*60,2);
 const cross=await attempt(rescheduleMemberBooking(db,auth(m.uid,m.email),m.link,b,otherProg,2,'다른 수업'));
 record('U12-3',{toSessionWithin24h:toSoon,fromBookingWithin24h:fromSoon,toOtherProgram:cross,bookingUnchanged:(await L.bookingRow(b)).session_id===s2});
}
// ---------- U13 ----------
{
 const m=await member(o,'류태양','u13@example.test');
 const s=await session(o,autoP,72*60,3);
 const key=randomUUID();
 const burst=await Promise.allSettled([1,2].map(()=>requestMemberBooking(db,auth(m.uid,m.email),m.link,s,key,'automatic')));
 const ids=burst.map(x=>x.status==='fulfilled'?x.value:'rejected:'+L.code(x.reason));
 const resend=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s,key,'automatic'));
 const bookings=(await admin.query('SELECT id,status FROM app.bookings WHERE session_id=$1 AND customer_id=$2',[s,m.customer])).rows;
 const reqs=(await admin.query('SELECT count(*)::int n FROM app.member_requests WHERE session_id=$1 AND link_id=$2',[s,m.link]).catch(()=>({rows:[{n:'n/a'}]}))).rows[0].n;
 const ob=bookings.length?await L.outboxFor(bookings[0].id):[];
 record('U13-2',{concurrentSameKey:ids,resendSameKey:resend.ok?resend.value:resend,sameRequestId:new Set(ids.filter(x=>!x.startsWith('rejected')).concat(resend.ok?[resend.value]:[])).size===1,bookings:bookings.length,requests:reqs,outbox:ob.length,seat:await confirmedOf(s)});
 const refresh=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s,randomUUID(),'automatic'));
 record('U13-4',{newKeySameSession:refresh,bookingsStill:(await admin.query('SELECT count(*)::int n FROM app.bookings WHERE session_id=$1 AND customer_id=$2 AND status=$3',[s,m.customer,'confirmed'])).rows[0].n});
 const bk=bookings[0].id;
 await cancelMemberBooking(db,auth(m.uid,m.email),m.link,bk,1,'마음이 바뀌었어요');
 const revive=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s,key,'automatic'));
 record('U13-5',{afterCancelResendOriginalKey:revive.ok?revive.value:revive,bookingRow:await L.bookingRow(bk),confirmedBookings:(await admin.query('SELECT count(*)::int n FROM app.bookings WHERE session_id=$1 AND customer_id=$2 AND status=$3',[s,m.customer,'confirmed'])).rows[0].n});
}
// ---------- U14 ----------
{
 const m=await member(o,'전소율','u14@example.test');
 const rival=await member(o,'경쟁회원14','u14b@example.test');
 const s=await session(o,autoP,72*60,1);
 const r1=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s,randomUUID(),'automatic');
 const b1=(await L.requestRow(r1)).booking_id;
 await cancelMemberBooking(db,auth(m.uid,m.email),m.link,b1,1,'잠깐 취소');
 const seatAfterCancel=await confirmedOf(s);
 const rivalTry=await attempt(requestMemberBooking(db,auth(rival.uid,rival.email),rival.link,s,randomUUID(),'automatic'));
 const mineAgain=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s,randomUUID(),'automatic'));
 record('U14-1',{seatAfterCancel,rivalGotSeat:rivalTry.ok,myRetryAfterRivalTook:mineAgain,oldBooking:await L.bookingRow(b1)});
 const s2=await session(o,autoP,80*60,1);
 const q1=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'automatic');
 const old=(await L.requestRow(q1)).booking_id;
 await cancelMemberBooking(db,auth(m.uid,m.email),m.link,old,1,'다시 잡을게요');
 const q2=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'automatic'));
 const fresh=q2.ok?(await L.requestRow(q2.value)).booking_id:null;
 record('U14-2',{rebook:q2.ok,newBookingId:fresh,differentFromOld:fresh!==old,oldRow:await L.bookingRow(old),newRow:fresh?await L.bookingRow(fresh):null,seat:await confirmedOf(s2)});
 // waitlisted member when seat frees (default policy: notify, no auto confirm)
 const s3=await session(o,manual,72*60,1);
 const b3=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s3,customerId:m.customer,requestId:randomUUID()});
 const w=await joinWaitlist(db,auth(rival.uid,rival.email),rival.link,s3,false);
 await cancelMemberBooking(db,auth(m.uid,m.email),m.link,b3,1,'양보');
 const rivalSnap=await rival.snap();
 const notice=(await admin.query("SELECT event,status FROM app_private.booking_outbox WHERE waitlist_entry_id=$1",[w])).rows;
 const seatAudit=(await admin.query("SELECT count(*)::int n FROM app.audit_events WHERE action='waitlist.seat_opened'")).rows[0].n;
 record('U14-3',{waitlistAfterSeatFreed:rivalSnap.waitlists.filter(x=>x.id===w).map(x=>({status:x.status,auto_confirm:x.auto_confirm})),rivalBookingsOnS3:rivalSnap.bookings.filter(x=>x.session_id===s3).length,seatOpenedNotice:notice,seatOpenedAudit:seatAudit,seat:await confirmedOf(s3)});
}
// ---------- U15 ----------
{
 const m=await member(o,'고준혁','u15@example.test');
 const s=await session(o,manual,72*60,3);
 const mk=async()=>confirmBooking(db,auth(o.owner),o.scope,{sessionId:await session(o,manual,72*60,3),customerId:m.customer,requestId:randomUUID()});
 const b1=await mk(), b2=await mk(), b3=await mk();
 const noReason=await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,b1,1,'   '));
 const longReason=await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,b2,1,'가'.repeat(201)));
 const ok=await attempt(cancelMemberBooking(db,auth(m.uid,m.email),m.link,b3,1,'환불 문의드려요. 선결제했는데 돌려받을 수 있나요?'));
 const row=await L.bookingRow(b3);
 const adminView=(await getBookings(db,auth(o.owner),o.scope,{status:'cancelled'})).bookings?.find((x:{id:string})=>x.id===b3);
 record('U15-3',{blankReason:noReason,reason201:longReason,validReason:ok.ok,storedReason:row.cancellation_reason,adminSeesReason:JSON.stringify(adminView??{}).includes('환불 문의드려요'),adminViewKeys:adminView?Object.keys(adminView).sort():null});
}
L.flush('group3-results'); await L.end();
