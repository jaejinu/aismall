import 'server-only';
import type {NotificationResultReason} from '../notifications/outbox';
import type {Pool} from 'pg';
import {withTenant} from '../access/tenant';
import {uuidPattern,type SessionProvider} from '../auth/session';
import {BookingInputError,type BookingScope} from './bookings';
export type NotificationStatus='all'|'pending'|'processing'|'delivered'|'dead';
export type NotificationDelivery={receipt_recorded:boolean;last_received_at:string|null;events:{type:string;occurred_at:string}[]};
export type NotificationMonitor={
 counts:Record<'pending'|'processing'|'delivered'|'dead'|'expired',number>;
 items:{delivery:NotificationDelivery;last_result:{reason:NotificationResultReason;generation:number;attempt:number;created_at:string}|null;redrive_count:number;can_redrive:boolean;id:string;booking_id:string|null;booking_version:number|null;waitlist_entry_id:string|null;event:string;status:Exclude<NotificationStatus,'all'>;attempts:number;
 last_error:'temporary'|'permanent'|'lease_expired'|null;created_at:string;available_at:string;finished_at:string|null;expired:boolean;
 customer_id:string;customer:string;program:string;starts_at:string;suppressed:boolean;release_count:number}[];
 hasMore:boolean;page:number;status:NotificationStatus;
};
export async function getNotificationMonitor(pool:Pool,provider:SessionProvider,scope:BookingScope,status:NotificationStatus='all',page=1):Promise<NotificationMonitor> {
 if(!uuidPattern.test(scope.branchId)||!['all','pending','processing','delivered','dead'].includes(status)||!Number.isSafeInteger(page)||page<1||page>10000)throw new BookingInputError('조회 조건을 확인해 주세요.');
 return withTenant(pool,provider,scope.tenantId,async db=>(await db.query('SELECT app_private.booking_notification_status($1,$2,$3,$4) AS data',[scope.tenantId,scope.branchId,status,page])).rows[0].data);
}

/** Releases the 0021 bounce/complaint suppression for one branch customer (D-20). The DB requires the member's own
 * renewed consent after the last bounce/complaint, caps releases at 3 and records an audit event. */
export async function releaseNotificationSuppression(pool:Pool,provider:SessionProvider,scope:BookingScope,customer:string,reason:string):Promise<string> {
 reason=reason.trim();
 if(!uuidPattern.test(scope.branchId)||!uuidPattern.test(customer))throw new BookingInputError('대상 고객을 확인해 주세요.');
 if(!reason||[...reason].length>200)throw new BookingInputError('해제 사유를 1~200자로 입력해 주세요.');
 return withTenant(pool,provider,scope.tenantId,async db=>(await db.query('SELECT app_private.release_notification_suppression($1,$2,$3,$4) AS id',[scope.tenantId,scope.branchId,customer,reason])).rows[0].id);
}
export async function redriveNotification(pool:Pool,provider:SessionProvider,scope:BookingScope,id:string,generation:number):Promise<void> {
 if(!uuidPattern.test(scope.branchId)||!uuidPattern.test(id)||!Number.isSafeInteger(generation)||generation<0||generation>2)throw new BookingInputError('재처리 요청을 확인해 주세요.');
 await withTenant(pool,provider,scope.tenantId,async db=>{await db.query('SELECT app_private.redrive_booking_notification($1,$2,$3,$4)',[scope.tenantId,scope.branchId,id,generation]);});
}
