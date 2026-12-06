begin;
select plan(15);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
 ('11111111-1111-4111-8111-111111111111','00000000-0000-0000-0000-000000000000','authenticated','authenticated','a@example.com','',now(),now(),now()),
 ('22222222-2222-4222-8222-222222222222','00000000-0000-0000-0000-000000000000','authenticated','authenticated','b@example.com','',now(),now(),now());

select has_column('public','subscriptions','icon','subscriptions has icon');
select col_type_is('public','subscriptions','icon','text','icon is text');
select col_is_null('public','subscriptions','icon','icon is optional');
select col_hasnt_default('public','subscriptions','icon','icon has no default');

insert into public.subscriptions(id,user_id,name,category,billing_cycle,price,next_billing_date,status,icon,created_at,updated_at)
values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','22222222-2222-4222-8222-222222222222','B sub','entertain','monthly',419,current_date,'active','netflix',now(),now());

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claim.role','authenticated',true);

select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,icon,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01','Spotify','music','monthly',149,current_date,'active','spotify',now(),now())$$,'A writes own icon');
select is((select icon from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'),'spotify','A reads own icon');

select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02','Gym','fitness','monthly',990,current_date,'active',now(),now())$$,'pre-v8 client insert without icon accepted');
select is((select icon from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa02'),null::text,'missing icon is null');

select lives_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,icon,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa03','Future','other','monthly',1,current_date,'active','service-from-a-newer-app',now(),now())$$,'unknown icon key accepted');

select lives_ok($$update public.subscriptions set icon='apple_music',updated_at=updated_at+interval '1 minute' where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'$$,'newer icon update accepted');
select lives_ok($$update public.subscriptions set icon=null,updated_at=updated_at-interval '1 hour' where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'$$,'stale icon update is not an error');
select is((select icon from public.subscriptions where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01'),'apple_music','stale icon update skipped by LWW');

select is((select count(*) from public.subscriptions where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),0::bigint,'A cannot read B icon');
select is_empty(
  $$update public.subscriptions set icon='stolen',updated_at=updated_at+interval '1 second'
    where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' returning id$$,
  'A cannot update B icon'
);

reset role;
select is((select icon from public.subscriptions where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),'netflix','B icon unchanged');

select * from finish();
rollback;
