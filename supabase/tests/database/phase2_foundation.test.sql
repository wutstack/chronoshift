begin;
select plan(40);

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
 ('11111111-1111-4111-8111-111111111111','00000000-0000-0000-0000-000000000000','authenticated','authenticated','a@example.com','',now(),now(),now()),
 ('22222222-2222-4222-8222-222222222222','00000000-0000-0000-0000-000000000000','authenticated','authenticated','b@example.com','',now(),now(),now());

select has_table('public','projects','projects exists');
select has_table('public','tasks','tasks exists');
select has_table('public','events','events exists');
select has_table('public','subscriptions','subscriptions exists');
select col_type_is('public','subscriptions','price','double precision','price mirrors Drift real');
select col_type_is('public','events','event_date','date','event date is date');
select col_type_is('public','events','start_time','time without time zone','event start is time');
select col_not_null('public','events','end_time','event end is required');
select col_not_null('public','subscriptions','next_billing_date','billing date is required');

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select set_config('request.jwt.claim.role','authenticated',true);

insert into public.projects(id,name,color,created_at,updated_at)
values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','A project','#112233',now(),now());

select is((select count(*) from public.projects),1::bigint,'A reads own row');

select lives_ok($$insert into public.tasks(id,project_id,title,created_at,updated_at)
 values ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaa01','aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa','A task',now(),now())$$,'A writes own row');

reset role;
insert into public.projects(id,user_id,name,color,created_at,updated_at)
values ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','22222222-2222-4222-8222-222222222222','B project','#445566',now(),now());

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select is((select count(*) from public.projects where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),0::bigint,'A cannot read B');
select throws_ok($$insert into public.projects(id,user_id,name,color,created_at,updated_at)
 values ('cccccccc-cccc-4ccc-8ccc-cccccccccccc','22222222-2222-4222-8222-222222222222','bad','#000000',now(),now())$$,'42501',null,'A cannot insert B row');
select is_empty(
  $$update public.projects set name='stolen',updated_at=updated_at+interval '1 second'
    where id='bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb' returning id$$,
  'A cannot update B'
);

select throws_ok($$insert into public.tasks(id,project_id,title,created_at,updated_at)
 values ('dddddddd-dddd-4ddd-8ddd-dddddddddddd','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cross owner',now(),now())$$,'23503',null,'cross-owner task project rejected');
select throws_ok($$insert into public.events(id,project_id,title,event_date,start_time,end_time,kind,created_at,updated_at)
 values ('dddddddd-dddd-4ddd-8ddd-dddddddddd03','bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb','cross owner',current_date,'09:00','10:00','online',now(),now())$$,'23503',null,'cross-owner event project rejected');

reset role;
insert into public.projects(id,user_id,name,color,created_at,updated_at)
values ('dddddddd-dddd-4ddd-8ddd-dddddddddd01','11111111-1111-4111-8111-111111111111','temporary','#123456',now(),now());
insert into public.tasks(id,user_id,project_id,title,created_at,updated_at)
values ('dddddddd-dddd-4ddd-8ddd-dddddddddd02','11111111-1111-4111-8111-111111111111','dddddddd-dddd-4ddd-8ddd-dddddddddd01','orphan-safe',now(),now());
delete from public.projects where id='dddddddd-dddd-4ddd-8ddd-dddddddddd01';
select is((select project_id from public.tasks where id='dddddddd-dddd-4ddd-8ddd-dddddddddd02'),null::uuid,'task project is cleared when project is deleted');
select is((select user_id from public.tasks where id='dddddddd-dddd-4ddd-8ddd-dddddddddd02'),'11111111-1111-4111-8111-111111111111'::uuid,'task owner survives project delete');

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);

select throws_ok($$insert into public.projects(id,name,color,created_at,updated_at)
 values ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeeeee','', '#000000',now(),now())$$,'23514',null,'project name constraint');
select throws_ok($$insert into public.events(id,title,event_date,start_time,end_time,kind,created_at,updated_at)
 values ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee01','bad',current_date,'10:00','09:00','online',now(),now())$$,'23514',null,'event time constraint');
select throws_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,created_at,updated_at)
 values ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee02','bad','other','daily',-1,current_date,'active',now(),now())$$,'23514',null,'price constraint');
select throws_ok($$insert into public.subscriptions(id,name,category,billing_cycle,price,next_billing_date,status,created_at,updated_at)
 values ('eeeeeeee-eeee-4eee-8eee-eeeeeeeeee03','bad','wrong','daily',1,current_date,'active',now(),now())$$,'23514',null,'enum constraint');

select lives_ok($$update public.projects set name='newer',updated_at=updated_at+interval '1 minute',server_updated_at='2000-01-01' where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'$$,'newer update accepted');
select is((select name from public.projects where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),'newer','newer update stored');
select ok((select server_updated_at > '2000-01-01'::timestamptz from public.projects where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),'server_updated_at is maintained on update');
select lives_ok($$update public.projects set name='stale',updated_at=updated_at-interval '1 minute' where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'$$,'stale update is not an error');
select is((select name from public.projects where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),'newer','stale update skipped');
select lives_ok($$update public.projects set name='equal timestamp',updated_at=updated_at where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'$$,'equal timestamp update is not an error');
select is((select name from public.projects where id='aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),'newer','equal timestamp update skipped');

set local role anon;
select set_config('request.jwt.claim.sub','',true);
select throws_ok($$select count(*) from public.projects$$,'42501',null,'anon cannot read projects');
select throws_ok($$insert into public.projects(id,user_id,name,color,created_at,updated_at)
 values ('ffffffff-ffff-4fff-8fff-ffffffffffff','11111111-1111-4111-8111-111111111111','anon','#000000',now(),now())$$,'42501',null,'anon cannot write');
select is((select count(*) from pg_policies where schemaname='public' and cmd='DELETE' and policyname like '%_delete_own'),4::bigint,'all application tables have owner-scoped delete policies');
select ok(not has_table_privilege('authenticated','public.projects','DELETE'),'authenticated cannot hard delete');
select ok(not has_function_privilege('anon','public.delete_my_account()','EXECUTE'),'anon cannot execute delete_my_account');
select ok(has_function_privilege('authenticated','public.delete_my_account()','EXECUTE'),'authenticated can execute delete_my_account');
select ok(not has_table_privilege('anon','public.projects','SELECT'),'anon has no project select privilege');

set local role authenticated;
select set_config('request.jwt.claim.sub','11111111-1111-4111-8111-111111111111',true);
select lives_ok($$select public.delete_my_account()$$,'user can delete own account');
reset role;
select is((select count(*) from auth.users where id='11111111-1111-4111-8111-111111111111'),0::bigint,'caller deleted');
select is((select count(*) from auth.users where id='22222222-2222-4222-8222-222222222222'),1::bigint,'other user remains');
select is((select count(*) from public.projects where user_id='11111111-1111-4111-8111-111111111111'),0::bigint,'caller rows cascade');

select * from finish();
rollback;
