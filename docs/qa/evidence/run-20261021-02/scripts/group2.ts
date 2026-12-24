import {randomUUID} from 'node:crypto';
import * as L from './qa-lib';
import {createCustomer,confirmBooking,getBookings,recordAttendance,searchBookingChoices} from '/Users/jaejinu/Developer/aismall/src/server/services/bookings';
import {getMemberAdministration,requestMemberBooking,decideMemberRequest} from '/Users/jaejinu/Developer/aismall/src/server/services/member-bookings';
const {db,admin,auth,attempt,record,session,member,program}=L;
const o=await L.org('QA-R2-G2');
const manual=await program(o,'G2 관리자확인');
const autoP=await program(o,'G2 자동확정',{mode:'automatic'});
const staffUid=await L.user();
{const m=(await admin.query("INSERT INTO app.staff_memberships(tenant_id,user_id,role) VALUES($1,$2,'branch_staff') RETURNING id",[o.scope.tenantId,staffUid])).rows[0].id;await admin.query("INSERT INTO app.branch_assignments(tenant_id,membership_id,branch_id,role) VALUES($1,$2,$3,'staff')",[o.scope.tenantId,m,o.scope.branchId]);}
const toPast=(id:string,startMin:number,endMin:number)=>admin.query("UPDATE app.sessions SET starts_at=now()+make_interval(mins=>$2::int),ends_at=now()+make_interval(mins=>$3::int) WHERE id=$1",[id,startMin,endMin]);
// ---------- U06 ----------
{
 const m=await member(o,'서예린','u06@example.test');
 const s1=await session(o,autoP,72*60,2), s2=await session(o,autoP,96*60,2);
 const first=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s1,randomUUID(),'automatic');
 const t0=Date.now();
 const second=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'automatic');
 const ms=Date.now()-t0;
 const snap=await m.snap();
 record('U06-1',{firstRequest:await L.requestRow(first),secondRequest:await L.requestRow(second),bookings:snap.bookings.map(b=>({session:b.session_id,status:b.status,program:b.program_id})),serviceLatencyMs:ms,outboxSecond:await L.outboxFor((await L.requestRow(second)).booking_id)});
 const dup=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,s2,randomUUID(),'automatic'));
 record('U06-3',{duplicateSameSession:dup,bookingsOnS2:(await m.snap()).bookings.filter(b=>b.session_id===s2).length,confirmedS2:(await getBookings(db,auth(o.owner),o.scope)).sessions.find(x=>x.id===s2)?.confirmed});
}
// ---------- U07 ----------
{
 const m=await member(o,'조현우','u07@example.test');
 const noShows:string[]=[];
 for(let i=0;i<2;i++){const s=await session(o,manual,60,1);const b=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s,customerId:m.customer,requestId:randomUUID()});await toPast(s,-180-i*60,-120-i*60);await recordAttendance(db,auth(o.owner),o.scope,b,1,'no_show','연락 없이 불참');noShows.push(b);}
 const rows=await Promise.all(noShows.map(L.bookingRow));
 const next=await session(o,manual,72*60,2);
 const req=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,next,randomUUID()));
 const snap=await m.snap();
 record('U07-1',{noShowRows:rows.map(r=>({status:r.status,attendance:r.attendance,version:r.version})),newRequestAfter2NoShows:req.ok?await L.requestRow(req.value):req,snapshotKeys:Object.keys(snap).sort(),flagFieldPresent:/flag|penalty|no_show_count|blocked/.test(JSON.stringify(snap))});
 record('U07-2',{bookingStatusVsAttendance:rows.map(r=>[r.status,r.attendance]),memberSeesAttendance:snap.bookings.filter(b=>noShows.includes(b.id)).map(b=>({status:b.status,attendance:b.attendance}))});
 // U07-4: no_show before end rejected; after end stays unrecorded
 const s=await session(o,manual,60,1);const b=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s,customerId:m.customer,requestId:randomUUID()});
 await toPast(s,-30,30);
 const early=await attempt(recordAttendance(db,auth(o.owner),o.scope,b,1,'no_show','조기'));
 const attendOk=await attempt(recordAttendance(db,auth(o.owner),o.scope,b,1,'attended','출석'));
 const s3=await session(o,manual,60,1);const b3=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s3,customerId:m.customer,requestId:randomUUID()});
 await toPast(s3,-200,-140);
 record('U07-4',{noShowBeforeEnd:early,attendedAfterStart:attendOk.ok,endedUnrecorded:await L.bookingRow(b3)});
}
// ---------- U08 ----------
{
 const m=await member(o,'문가영','u08@example.test');
 const other=await member(o,'다른회원8','u08b@example.test');
 const s=await session(o,manual,72*60,2);
 const r=await requestMemberBooking(db,auth(m.uid,m.email),m.link,s,randomUUID());
 const r2=await requestMemberBooking(db,auth(other.uid,other.email),other.link,s,randomUUID());
 await decideMemberRequest(db,auth(o.owner),o.scope,r,1,false,'알러지 확인 필요해요');
 const mine=await m.snap(), theirs=await other.snap();
 const mineJson=JSON.stringify(mine), theirsJson=JSON.stringify(theirs);
 record('U08-2',{myReason:mine.requests.find(x=>x.id===r)?.decision_reason,otherSeesMyReason:theirsJson.includes('알러지 확인 필요해요'),otherSeesMyName:theirsJson.includes('문가영'),iSeeOtherName:mineJson.includes('다른회원8'),iSeeOtherRequestId:mineJson.includes(r2),myTopKeys:Object.keys(mine).sort()});
 const staffAdmin=await attempt(getMemberAdministration(db,auth(staffUid),o.scope));
 const staffDecide=await attempt(decideMemberRequest(db,auth(staffUid),o.scope,r2,1,true,'ok'));
 record('U08-3',{staffReadsLinksAndPending:staffAdmin.ok?{links:staffAdmin.value.links.length,requests:staffAdmin.value.requests.length,emailsExposed:staffAdmin.value.links.map(l=>l.email)}:staffAdmin,staffDecide});
}
// ---------- U09 ----------
{
 const m=await member(o,'배성민','u09@example.test');
 const s=await session(o,manual,60,1);const b=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s,customerId:m.customer,requestId:randomUUID()});
 await toPast(s,-180,-120);
 await recordAttendance(db,auth(o.owner),o.scope,b,1,'attended','정상 출석');
 const snap=await m.snap();
 record('U09-2',{pastBookingVisible:snap.bookings.filter(x=>x.id===b).map(x=>({status:x.status,attendance:x.attendance,cancellable:x.cancellable,reschedulable:x.reschedulable})),pastSessionListed:snap.sessions.some(x=>x.id===s)});
 const past=await session(o,manual,60,2);await toPast(past,-30,30);
 const r=await attempt(requestMemberBooking(db,auth(m.uid,m.email),m.link,past,randomUUID()));
 record('U09-3',{startedSessionListed:(await m.snap()).sessions.some(x=>x.id===past),requestOnStarted:r});
}
// ---------- U10 ----------
{
 const a=await member(o,'신하은','u10a@example.test');
 const b=await member(o,'신하은','u10b@example.test');
 const s1=await session(o,manual,72*60,2), s2=await session(o,manual,80*60,2);
 const ba=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s1,customerId:a.customer,requestId:randomUUID()});
 const bb=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s2,customerId:b.customer,requestId:randomUUID()});
 const sa=await a.snap(), sb=await b.snap();
 record('U10-1',{sameName:true,distinctCustomers:a.customer!==b.customer,aSees:sa.bookings.map(x=>x.id),bSees:sb.bookings.map(x=>x.id),aSeesB:sa.bookings.some(x=>x.id===bb),bSeesA:sb.bookings.some(x=>x.id===ba)});
 const search=await searchBookingChoices(db,auth(o.owner),o.scope,'customer','신하은');
 const links=(await getMemberAdministration(db,auth(o.owner),o.scope)).links.filter(l=>l.customer==='신하은');
 record('U10-2',{searchItems:search.items,labelsDistinct:new Set(search.items.map(i=>i.label)).size===search.items.length,adminLinks:links.map(l=>({customer:l.customer,email:l.email}))});
 const both1=await confirmBooking(db,auth(o.owner),o.scope,{sessionId:s2,customerId:a.customer,requestId:randomUUID()});
 record('U10-3',{bothSameSession:(await getBookings(db,auth(o.owner),o.scope)).sessions.find(x=>x.id===s2)?.confirmed,secondBooking:both1});
 const imp=await attempt(requestMemberBooking(db,auth(a.uid,a.email),b.link,s1,randomUUID()));
 const impCancel=await attempt((async()=>{const {cancelMemberBooking}=await import('/Users/jaejinu/Developer/aismall/src/server/services/member-bookings');return cancelMemberBooking(db,auth(a.uid,a.email),a.link,bb,1,'남의 것');})());
 record('U10-4',{requestWithOthersLink:imp,cancelOthersBooking:impCancel,bbStill:await L.bookingRow(bb)});
}
L.flush('group2-results'); await L.end();
