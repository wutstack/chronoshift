begin;
select plan(45);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
 ('11111111-1111-4111-8111-111111111111','00000000-0000-0000-0000-000000000000','authenticated','authenticated','a@example.com','',now(),now(),now()),
 ('22222222-2222-4222-8222-222222222222','00000000-0000-0000-0000-000000000000','authenticated','authenticated','b@example.com','',now(),now(),now());

-- คอลัมน์ ชนิด ค่าตั้งต้น
select has_column('public','events','reminder_minutes','events has reminder_minutes');
select col_type_is('public','events','reminder_minutes','integer','reminder_minutes is integer');
select col_is_null('public','events','reminder_minutes','reminder_minutes is optional (null = no reminder)');
select col_default_is('public','events','reminder_minutes','15','reminder_minutes defaults to 15');
select has_column('public','events','alarm','events has alarm');
select col_type_is('public','events','alarm','boolean','alarm is boolean');
select col_not_null('public','events','alarm','alarm is required');
select col_default_is('public','events','alarm','false','alarm defaults to false');
select has_column('public','subscriptions','reminder_days','subscriptions has reminder_days');
select col_type_is('public','subscriptions','reminder_days','integer','reminder_days is integer');
select col_is_null('public','subscriptions','reminder_days','reminder_days is optional (null = no reminder)');
select col_default_is('public','subscriptions','reminder_days','1','reminder_days defaults to 1');
select has_column('public','subscriptions','last_billed_date','subscriptions has last_billed_date');
select col_type_is('public','subscriptions','last_billed_date','date','last_billed_date is date');
select col_is_null('public','subscriptions','last_billed_date','last_billed_date is optional');
select col_hasnt_default('public','subscriptions','last_billed_date','last_billed_date has no default');

insert into public.events(id,user_id,title,event_date,start_time,end_time,kind,reminder_minutes,alarm,created_at,updated_at)
values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','22222222-2222-4222-8222-222222222222','B event',current_date,'09:00','10:00','online',30,true,now(),now());
insert into public.subscriptions(id,user_id,name,category,billing_cycle,price,next_billing_date,status,reminder_days,last_billed_date,created_at,updated_at)
values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2','22222222-2222-4222-8222-222222222222','B sub','music','monthly',149,current_date,'active',3,'2026-12-05',now(),now());

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claim.role','authenticated',true);

-- แอปรุ่นก่อน v9 ที่ไม่ส่งช่องใหม่ ได้ค่าตั้งต้น
select lives_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01','Standup',current_date,'09:00','09:15','online',now(),now())$$,'pre-v9 client event insert without reminder fields accepted');
select is((select reminder_minutes from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'),15,'missing reminder_minutes gets 15');
select is((select alarm from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'),false,'missing alarm gets false');
select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa11','Spotify','music','monthly',149,current_date,'active',now(),now())$$,'pre-v9 client subscription insert without new fields accepted');
select is((select reminder_days from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa11'),1,'missing reminder_days gets 1');
select is((select last_billed_date from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa11'),null::date,'missing last_billed_date is null');

-- null = ไม่เตือน และขอบของช่วงค่า
select lives_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,reminder_minutes,alarm,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02','Exam',current_date,'10:00','12:00','onsite',null,true,now(),now())$$,'event without reminder and with alarm accepted');
select is((select reminder_minutes from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02'),null::integer,'explicit null reminder_minutes stays null');
select is((select alarm from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02'),true,'alarm stored');
select lives_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,reminder_minutes,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa03','Edge low',current_date,'13:00','14:00','online',1,now(),now()),
        ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa04','Edge high',current_date,'14:00','15:00','online',1440,now(),now())$$,'reminder_minutes 1 and 1440 accepted');
select throws_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,reminder_minutes,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa05','Zero',current_date,'15:00','16:00','online',0,now(),now())$$,'23514',null,'reminder_minutes 0 rejected');
select throws_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,reminder_minutes,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa06','Too far',current_date,'15:00','16:00','online',1441,now(),now())$$,'23514',null,'reminder_minutes 1441 rejected');
select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,reminder_days,last_billed_date,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa12','No reminder','other','monthly',1,current_date,'active',null,'2026-12-05',now(),now()),
        ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa13','Billing day','other','monthly',1,current_date,'active',0,null,now(),now()),
        ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa14','Month ahead','other','yearly',1,current_date,'active',30,null,now(),now())$$,'reminder_days null, 0 and 30 accepted');
select is((select last_billed_date from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa12'),'2026-12-05'::date,'last_billed_date stored as date');
select throws_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,reminder_days,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa15','Negative','other','monthly',1,current_date,'active',-1,now(),now())$$,'23514',null,'reminder_days -1 rejected');
select throws_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,reminder_days,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa16','Too early','other','monthly',1,current_date,'active',31,now(),now())$$,'23514',null,'reminder_days 31 rejected');

-- upsert ของแอปรุ่นก่อน v9 (PostgREST: on conflict อัปเดตเฉพาะคอลัมน์ที่ส่งมา) ไม่ลบค่าเดิม
select lives_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02','Exam renamed',current_date,'10:00','12:00','onsite',now(),now()+interval '1 minute')
 on conflict (id) do update set title=excluded.title,updated_at=excluded.updated_at$$,'pre-v9 client event upsert accepted');
select is((select reminder_minutes from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02'),null::integer,'pre-v9 upsert keeps null reminder_minutes');
select is((select alarm from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02'),true,'pre-v9 upsert keeps alarm');
select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa12','Renamed','other','monthly',1,current_date,'active',now(),now()+interval '1 minute')
 on conflict (id) do update set name=excluded.name,updated_at=excluded.updated_at$$,'pre-v9 client subscription upsert accepted');
select is((select reminder_days from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa12'),null::integer,'pre-v9 upsert keeps null reminder_days');
select is((select last_billed_date from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa12'),'2026-12-05'::date,'pre-v9 upsert keeps last_billed_date');

-- LWW เดิมคลุมคอลัมน์ใหม่
select lives_ok($$update public.events set reminder_minutes=60,updated_at=updated_at-interval '1 hour' where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'$$,'stale reminder update is not an error');
select is((select reminder_minutes from public.events where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'),15,'stale reminder update skipped by LWW');

-- RLS เดิม: ของอีกคนอ่านและแก้ไม่ได้
select is((select count(*) from public.events where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),0::bigint,'A cannot read B event');
select is_empty(
  $$update public.events set reminder_minutes=5,alarm=false,updated_at=updated_at+interval '1 second'
    where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' returning id$$,
  'A cannot update B event reminder'
);
select is_empty(
  $$update public.subscriptions set reminder_days=0,last_billed_date=null,updated_at=updated_at+interval '1 second'
    where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2' returning id$$,
  'A cannot update B subscription reminder'
);

reset role;
select is((select reminder_minutes from public.events where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),30,'B event reminder unchanged');
select is((select last_billed_date from public.subscriptions where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2'),'2026-12-05'::date,'B subscription last_billed_date unchanged');

select * from finish();
rollback;
