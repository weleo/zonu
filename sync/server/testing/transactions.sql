-- For a scratch Postgres after 001-sync.sql. Stop at the first error.
begin;
set local plpgsql.check_asserts = on;
do $$
declare
  book text := encode(sha256(gen_random_uuid()::text::bytea),'hex');
  cfg jsonb := '{"quota":650,"records":256,"stagingMs":86400000,"receiptMs":2592000000}';
  pull jsonb := '{"type":"sync","since":"0","records":[]}';
  item jsonb := jsonb_build_object('id',repeat('a',32),'kind',1,'blob',
    replace(encode(repeat('x',256)::bytea,'base64'),chr(10),''));
  push jsonb := pull || jsonb_build_object('records',jsonb_build_array(item,item));
  other jsonb := item || jsonb_build_object('id',repeat('b',32));
  part jsonb := jsonb_build_object('type','stage','id',repeat('c',32),'index',0,
    'record',item || '{"kind":2}');
  publish jsonb;
  result jsonb;
begin
  assert zonu.run(book,pull,cfg,false) @> '{"head":"0","acks":[],"records":[]}';
  assert zonu.run(book,push,cfg,false) = '{"status":428}'::jsonb;
  assert not exists (select from zonu.books where b=decode(book,'hex'));
  result := zonu.run(book,push,cfg,true);
  assert result->'acks' = '["1","1"]'::jsonb and result->>'head'='1';
  assert zonu.run(book,pull,cfg,false)->'records'->0 = item || '{"seq":"1"}';
  assert zonu.run(book,pull || jsonb_build_object('records',
    jsonb_build_array(other,item || '{"blob":"eQ=="}')),cfg,false) = '{"status":422}'::jsonb;
  assert zonu.run(book,'{"type":"head"}',cfg,false)->>'head'='1';
  assert (select count(*)=1 from zonu.changes where b=decode(book,'hex'));

  publish := jsonb_build_object('type','commit','id',part->>'id','count',1,'covers','1',
    'epoch',result->>'epoch','previous',repeat('0',32));
  assert zonu.run(book,part,cfg,false) = '{"status":204}'::jsonb;
  assert zonu.run(book,part || '{"type":"get"}',cfg,false) = '{"status":404}'::jsonb;
  assert zonu.run(book,publish || '{"count":2}',cfg,false) = '{"status":409}'::jsonb;
  assert zonu.run(book,publish,cfg,false) = '{"status":204}'::jsonb;
  assert zonu.run(book,publish,cfg,false) = '{"status":204}'::jsonb;
  assert zonu.run(book,part || '{"type":"get"}',cfg,false)->'record'=part->'record';
  assert zonu.run(book,push,cfg,false)->'acks'='[]'::jsonb;
  assert zonu.run(book,push || '{"since":"1"}',cfg,false)->'acks'='["1","1"]'::jsonb;
  assert (select used=328 and staged=0 from zonu.books where b=decode(book,'hex'));
  update zonu.changes set expires=now()-interval '1 day' where b=decode(book,'hex');
  assert zonu.run(book,push || '{"since":"1"}',cfg,false)->'acks'='["2","2"]'::jsonb;
  assert zonu.run(book,'{"type":"delete"}',cfg,false) = '{"status":204}'::jsonb;
  assert zonu.run(book,push,cfg,true) = '{"status":410}'::jsonb;
  assert not exists (select from zonu.chunks where b=decode(book,'hex'));
end;
$$;
rollback;
