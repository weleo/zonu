-- Run once as the migration owner on the writable Postgres primary.
begin;
create schema zonu;
revoke all on schema zonu from public;

create table zonu.retired (b bytea primary key check (length(b) = 32));
create table zonu.books (
  b bytea primary key check (length(b) = 32),
  epoch text not null default replace(gen_random_uuid()::text, '-', ''),
  head numeric(20,0) not null default 0 check (head between 0 and 18446744073709551615),
  floor numeric(20,0) not null default 0 check (floor between 0 and head),
  snapshot text, previous text, parts integer,
  used integer not null default 0 check (used >= 0),
  staged integer not null default 0 check (staged >= 0)
);
-- Keep receipts separate so publishing a snapshot can drop the payloads
-- without rewriting every receipt and all its indexes. Only the last
-- receipt of each compacted prefix carries that prefix's expiry.
create table zonu.changes (
  b bytea references zonu.books on delete cascade,
  id text, seq numeric(20,0) not null, digest bytea not null,
  expires_through timestamptz,
  primary key (b, id), unique (b, seq)
);
create index on zonu.changes (b, expires_through, seq) where expires_through is not null;
-- Sealed bytes never get smaller, so storage external skips trying to.
create table zonu.payloads (
  b bytea references zonu.books on delete cascade,
  seq numeric(20,0), blob bytea storage external not null,
  primary key (b, seq)
);
create table zonu.uploads (
  b bytea references zonu.books on delete cascade,
  id text, used integer not null default 0, expires timestamptz,
  primary key (b, id)
);
create index on zonu.uploads (b, expires) where expires is not null;
create table zonu.chunks (
  b bytea, upload text, part integer check (part between 0 and 4095),
  id text not null, blob bytea storage external not null,
  primary key (b, upload, part),
  foreign key (b, upload) references zonu.uploads on delete cascade
);

-- One call, one READ COMMITTED transaction. Take the same lock even for an
-- absent book. VOLATILE gets fresh snapshots after waiting on another writer.
create function zonu.run(book text, req jsonb, cfg jsonb, admit boolean)
returns jsonb language plpgsql volatile security definer
set search_path = pg_catalog, zonu, pg_temp as $$
declare
  k bytea := decode(book, 'hex');
  op text := req->>'type';
  cap integer := (cfg->>'quota')::integer;
  zero constant text := repeat('0',32);
  t timestamptz;
  v books%rowtype;
  item jsonb;
  payload bytea;
  n integer;
  cursor_seq numeric := (req->>'since')::numeric;
  start_head numeric;
  expired_through numeric;
  ack numeric;
  receipt_hash bytea;
  acks numeric[] := '{}';
  page jsonb := '[]';
  more boolean := false;
  r record;
  sid text := req->>'id';
  idx integer := (req->>'index')::integer;
  covers numeric := (req->>'covers')::numeric;
  total integer := (req->>'count')::integer;
  upload_size integer;
  old_size integer;
  freed integer;
begin
  perform pg_advisory_xact_lock(hashtextextended(encode(k,'hex'), 0));
  t := clock_timestamp();
  if exists (select from retired where b=k) then return '{"status":410}'; end if;
  if op='delete' then
    insert into retired values (k);
    delete from books where b=k;
    return '{"status":204}';
  end if;

  select * into v from books where b=k;
  if not found then
    if (op='sync' and jsonb_array_length(req->'records')>0 and cursor_seq=0)
        or (op='stage' and idx=0) then
      if not admit then return '{"status":428}'; end if;
      insert into books (b) values (k) returning * into v;
    else
      v.epoch := zero;
      v.floor := 0;
      v.head := 0;
    end if;
  else
    -- A DELETE with a subquery can scan the whole book even when nothing
    -- has expired. Look up the last due prefix in the partial index first.
    n := 0;
    select seq into expired_through from changes where b=k and expires_through<=t
      order by expires_through desc, seq desc limit 1;
    if found then
      delete from changes where b=k and seq<=expired_through;
      get diagnostics n = row_count;
    end if;
    with expired as (delete from uploads where b=k and expires<=t returning used)
      select coalesce(sum(used),0) into freed from expired;
    if n>0 or freed>0 then
      update books set staged=staged-freed, used=used-56*n where b=k returning * into v;
    end if;
  end if;
  if op='head' then return jsonb_build_object('status',200,'head',v.head::text); end if;

  if op='sync' then
    if cursor_seq>v.head then return '{"status":409}'; end if;
    start_head := v.head;
    if cursor_seq>=v.floor then
      for item in select * from jsonb_array_elements(req->'records') loop
        payload := decode(item->>'blob','base64');
        select seq, digest into ack, receipt_hash from changes where b=k and id=item->>'id';
        if found then
          if receipt_hash<>sha256(payload) then raise sqlstate 'Z0001' using message='422'; end if;
        else
          v.used := v.used + length(payload) + 56;
          if v.used>cap then raise sqlstate 'Z0001' using message='507'; end if;
          v.head := v.head + 1;
          ack := v.head;
          insert into changes (b,id,seq,digest) values (k,item->>'id',ack,sha256(payload));
          insert into payloads values (k,ack,payload);
        end if;
        acks := array_append(acks,ack);
      end loop;
      if v.head<>start_head then update books set head=v.head, used=v.used where b=k; end if;

      -- Same conservative framing budget as api.page. Do not aggregate a
      -- whole log or send skipped blobs to the function.
      n := 64 + 10 * cardinality(acks);
      for r in select seq,id,blob from changes join payloads using (b,seq)
          where b=k and seq>cursor_seq and seq<=start_head and seq<>all(acks)
          order by seq limit (cfg->>'records')::int + 1 loop
        n := n + 30 + length(r.blob);
        if n>1048576 or jsonb_array_length(page)>=(cfg->>'records')::int then
          more := true;
          exit;
        end if;
        page := page || jsonb_build_object('id',r.id,'seq',r.seq::text,'kind',1,
          'blob',replace(encode(r.blob,'base64'),chr(10),''));
      end loop;
    end if;
    return jsonb_build_object('status',200,'epoch',v.epoch,'head',v.head::text,
      'floor',v.floor::text,'acks',acks::text[],
      'records',page,'more',more,'snapshot',case when v.snapshot is not null
        then jsonb_build_object('id',v.snapshot,'count',v.parts) end);
  end if;

  if op='get' then
    select id,blob into r from chunks where b=k and upload=sid and part=idx and sid=v.snapshot;
    if not found then return '{"status":404}'; end if;
    return jsonb_build_object('status',200,'record',jsonb_build_object('id',r.id,'kind',2,
      'blob',replace(encode(r.blob,'base64'),chr(10),'')));
  end if;

  select used into upload_size from uploads where b=k and id=sid;
  if op='stage' then
    item := req->'record';
    payload := decode(item->>'blob','base64');
    n := length(payload)+16;
    if upload_size is null then
      if idx<>0 then return '{"status":409}'; end if;
      insert into uploads (b,id,expires) values (k,sid,t + (cfg->>'stagingMs')::bigint * interval '1 ms');
      upload_size := 0;
    else
      select id,blob into r from chunks where b=k and upload=sid and part=idx;
      if found then
        if r.id=item->>'id' and r.blob=payload then return '{"status":204}'; end if;
        return '{"status":409}';
      end if;
      if sid=v.snapshot then return '{"status":409}'; end if;
    end if;
    if upload_size+n>cap then raise sqlstate 'Z0001' using message='413'; end if;
    if v.staged+n>cap then raise sqlstate 'Z0001' using message='507'; end if;
    insert into chunks values (k,sid,idx,item->>'id',payload);
    update uploads set used=used+n where b=k and id=sid;
    update books set staged=staged+n where b=k;
    return '{"status":204}';
  end if;

  if op<>'commit' then raise exception 'Unknown operation'; end if;
  if v.epoch=req->>'epoch' and v.snapshot=sid and v.previous=req->>'previous'
     and v.floor=covers and v.parts=total then return '{"status":204}'; end if;
  if v.epoch<>req->>'epoch' or coalesce(v.snapshot,zero)<>req->>'previous' then
    -- A 412 deliberately commits the discard, never the current snapshot.
    if upload_size is not null and sid is distinct from v.snapshot then
      delete from uploads where b=k and id=sid;
      update books set staged=staged-upload_size where b=k;
    end if;
    return '{"status":412}';
  end if;
  if upload_size is null or sid=v.snapshot or covers<v.floor or covers>v.head
     or not (select count(*)=total and max(part)=total-1 from chunks where b=k and upload=sid)
     then return '{"status":409}'; end if;
  if upload_size>cap then return '{"status":413}'; end if;
  select used into old_size from uploads where b=k and id=v.snapshot;
  select coalesce(sum(length(blob)),0) into freed from payloads
    where b=k and seq>v.floor and seq<=covers;
  n := v.used + upload_size - coalesce(old_size,0) - freed;
  if n>cap then return '{"status":507}'; end if;
  if covers>v.floor then
    delete from payloads where b=k and seq>v.floor and seq<=covers;
    -- Expire in order even if the clock steps back or the lifetime is cut.
    update changes set expires_through=greatest(
      t + (cfg->>'receiptMs')::bigint * interval '1 ms',
      (select expires_through from changes where b=k and seq=v.floor)
    ) where b=k and seq=covers;
  end if;
  delete from uploads where b=k and id=v.snapshot;
  update uploads set expires=null where b=k and id=sid;
  update books set used=n, staged=staged-upload_size, snapshot=sid, previous=req->>'previous',
    parts=total, floor=covers where b=k;
  return '{"status":204}';
exception when sqlstate 'Z0001' then
  -- Roll back the entire operation, including any new book and earlier
  -- records in a rejected batch, before reporting an expected refusal.
  return jsonb_build_object('status',sqlerrm::int);
end;
$$;
revoke all on function zonu.run(text,jsonb,jsonb,boolean) from public;
commit;
