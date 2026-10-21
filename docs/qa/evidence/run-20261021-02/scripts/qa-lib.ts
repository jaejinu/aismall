import {randomUUID} from 'node:crypto';
import {Pool} from 'pg';
import {writeFileSync, mkdirSync} from 'node:fs';
import {createFirstOrganization} from '/Users/jaejinu/Developer/aismall/src/server/services/organizations';
import {listBranches} from '/Users/jaejinu/Developer/aismall/src/server/services/branches';
import {createCustomer,createProgram,createSession} from '/Users/jaejinu/Developer/aismall/src/server/services/bookings';
import {inviteCustomer,acceptCustomer,getMemberBookings,setMemberPolicy} from '/Users/jaejinu/Developer/aismall/src/server/services/member-bookings';
import type {SessionProvider} from '/Users/jaejinu/Developer/aismall/src/server/auth/session';
const PORT=process.env.QA_PG_PORT||'60713';
export const db=new Pool({connectionString:`postgresql://aismall_runtime:aismall_local_only@127.0.0.1:${PORT}/postgres`,max:8});
export const admin=new Pool({connectionString:`postgresql://postgres:local_test_only@127.0.0.1:${PORT}/postgres`,max:4});
export const worker=new Pool({connectionString:`postgresql://postgres:local_test_only@127.0.0.1:${PORT}/postgres`,options:'-c role=aismall_notification_worker',max:2});
export const auth=(userId:string,verifiedEmail='owner@example.test'):SessionProvider=>({getVerifiedSession:async()=>({userId,verifiedEmail,expiresAt:Date.now()+60000})});
export async function user(){const id=randomUUID();await admin.query("INSERT INTO app.users(id,auth_issuer,auth_subject) VALUES($1,'qa-run02',$2)",[id,id]);return id;}
export async function org(name:string){const owner=await user();const tenantId=await createFirstOrganization(db,auth(owner),name,name+' 본점');const branchId=(await listBranches(db,auth(owner),tenantId))[0].id;return {owner,scope:{tenantId,branchId}};}
export type Org=Awaited<ReturnType<typeof org>>;
export const iso=(minutes:number)=>new Date(Date.now()+minutes*60000).toISOString();
export async function session(o:Org,program:string,startMin:number,capacity=1,durationMin=60){return createSession(db,auth(o.owner),o.scope,{programId:program,startsAt:iso(startMin),endsAt:iso(startMin+durationMin),capacity});}
export async function member(o:Org,name:string,email:string){const customer=await createCustomer(db,auth(o.owner),o.scope,name);const uid=await user();const code=await inviteCustomer(db,auth(o.owner),o.scope,customer,email);await acceptCustomer(db,auth(uid,email),code);const link=(await getMemberBookings(db,auth(uid,email)))[0].id;return {customer,uid,email,link,snap:async()=>(await getMemberBookings(db,auth(uid,email)))[0]};}
export async function program(o:Org,name:string,opts:{enabled?:boolean;hours?:number;mode?:'manual'|'automatic';waitlistAuto?:boolean}={}){const id=await createProgram(db,auth(o.owner),o.scope,name);if(opts.enabled!==false)await setMemberPolicy(db,auth(o.owner),o.scope,id,true,opts.hours??24,opts.mode??'manual',opts.waitlistAuto??false);return id;}
export const code=(e:unknown)=>{const x=e as {code?:string;message?:string;name?:string};return x?.code??x?.name??'ERR';};
export async function attempt<T>(p:Promise<T>):Promise<{ok:true;value:T}|{ok:false;code:string;message:string}>{try{return {ok:true,value:await p};}catch(e){return {ok:false,code:code(e),message:String((e as Error).message).slice(0,200)};}}
export const results:Record<string,unknown>[]=[];
export function record(id:string,data:Record<string,unknown>){results.push({id,at:new Date().toISOString(),...data});console.log(JSON.stringify({id,...data},null,0));}
export function flush(name:string){const dir='/Users/jaejinu/Developer/aismall/docs/qa/evidence/run-20261021-02';mkdirSync(dir,{recursive:true});writeFileSync(`${dir}/${name}.json`,JSON.stringify(results,null,1));}
export async function end(){await db.end();await admin.end();await worker.end();}
export const outboxFor=async(booking:string)=>(await admin.query("SELECT event,status,booking_version FROM app_private.booking_outbox WHERE booking_id=$1 ORDER BY created_at",[booking])).rows;
export const audits=async(action:string,id:string)=>(await admin.query("SELECT actor_user_id,details FROM app.audit_events WHERE action=$1 AND details->>'id'=$2",[action,id])).rows;
export const bookingRow=async(id:string)=>(await admin.query('SELECT id,session_id,status,version,attendance,cancellation_reason FROM app.bookings WHERE id=$1',[id])).rows[0];
export const requestRow=async(id:string)=>(await admin.query('SELECT id,session_id,status,booking_id,decision_reason FROM app.member_requests WHERE id=$1',[id])).rows[0];
