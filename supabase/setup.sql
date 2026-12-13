-- =====================================================================
-- GMET Christmas Trivia: Supabase backend
--
-- Paste this whole file into Supabase → SQL Editor → New query → Run.
-- It is safe to run again later: it keeps your questions, players and PIN.
--
-- What it creates
--   public.game                 one row: phase, current question, revealed answers.
--                               Phones subscribe to it, so changes reach them instantly.
--   public.players / answers    who joined and what they answered (not readable directly)
--   trivia_private.questions    the questions and correct answers (never sent to phones
--                               until the host reveals them)
--   trivia_private.settings     the Host PIN
--   functions (RPC)             join_game, submit_answer, my_result, get_leaderboard,
--                               host_status, host_action, host_get_questions,
--                               host_save_questions, host_reset, host_set_pin
-- =====================================================================

create extension if not exists pgcrypto;
create schema if not exists trivia_private;
revoke all on schema trivia_private from public, anon, authenticated;

-- ---------- tables ----------

create table if not exists trivia_private.settings (
  id       int primary key default 1 check (id = 1),
  host_pin text not null default '1225'
);
insert into trivia_private.settings (id) values (1) on conflict do nothing;

create table if not exists trivia_private.questions (
  n       int primary key check (n >= 1),
  text    text not null,
  a       text not null,
  b       text not null,
  c       text,
  d       text,
  correct char(1) not null check (correct in ('A','B','C','D'))
);

create table if not exists public.game (
  id         int primary key default 1 check (id = 1),
  game_id    int  not null default 1,
  phase      text not null default 'lobby' check (phase in ('lobby','open','revealed','ended')),
  q          int  not null default 0,          -- current question number (0 = none yet)
  total      int  not null default 0,          -- number of questions
  question   jsonb,                            -- current question WITHOUT the answer
  revealed   text[] not null default '{}',     -- correct letters of questions revealed so far (1..k)
  updated_at timestamptz not null default now()
);
insert into public.game (id) values (1) on conflict do nothing;

create table if not exists public.players (
  id        uuid primary key default gen_random_uuid(),
  token     uuid not null unique default gen_random_uuid(),  -- secret kept on the phone
  game_id   int  not null,
  name      text not null,
  joined_at timestamptz not null default clock_timestamp()
);
create unique index if not exists players_unique_name on public.players (game_id, lower(name));

create table if not exists public.answers (
  player_id  uuid not null references public.players(id) on delete cascade,
  q          int  not null,
  answer     char(1) not null,
  correct    boolean not null,
  created_at timestamptz not null default clock_timestamp(),
  primary key (player_id, q)          -- one answer per player per question
);
create index if not exists answers_q on public.answers (q);

-- ---------- security: phones may only READ the game row; everything else goes through functions ----------

alter table public.game    enable row level security;
alter table public.players enable row level security;
alter table public.answers enable row level security;

drop policy if exists "anyone can read game state" on public.game;
create policy "anyone can read game state" on public.game for select to anon, authenticated using (true);

revoke all on public.game, public.players, public.answers from anon, authenticated;
grant select on public.game to anon, authenticated;

-- live updates for the game row
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'game') then
    alter publication supabase_realtime add table public.game;
  end if;
end $$;

-- ---------- starting questions: Christmas movies, easy → hard (only if there are none yet) ----------

insert into trivia_private.questions (n, text, a, b, c, d, correct)
select * from (values
  -- Easy
  (1, 'In "Elf," what is the name of Will Ferrell''s character?', 'Buddy', 'Jingle', 'Chip', 'Ralph', 'A'),
  (2, 'In "Home Alone," where is the McCallister family flying to when they leave Kevin behind?', 'London', 'Rome', 'Paris', 'New York', 'C'),
  (3, 'In "A Christmas Story," what does Ralphie want more than anything for Christmas?', 'A bicycle', 'A Red Ryder BB gun', 'A sled', 'A train set', 'B'),
  (4, 'In "How the Grinch Stole Christmas," what is the name of the Grinch''s dog?', 'Rex', 'Buddy', 'Spot', 'Max', 'D'),
  (5, 'In "The Polar Express," where does the train take the children?', 'The North Pole', 'Santa''s workshop in Lapland', 'The South Pole', 'Toyland', 'A'),
  -- Medium
  (6, 'In "Jingle All the Way," which action figure is Arnold Schwarzenegger desperate to buy?', 'Captain Jingle', 'Turbo-Man', 'Action Andy', 'Booster', 'B'),
  (7, 'In "Home Alone," what nickname do the burglars Harry and Marv give themselves?', 'The Sticky Bandits', 'The Holiday Bandits', 'The Wet Bandits', 'The Night Bandits', 'C'),
  (8, 'In "It''s a Wonderful Life," what happens every time a bell rings?', 'Someone falls in love', 'An angel gets his wings', 'A wish comes true', 'Santa takes off', 'B'),
  (9, 'In "National Lampoon''s Christmas Vacation," what does Clark get instead of his Christmas bonus?', 'A fruitcake', 'A gift card', 'A company mug', 'A Jelly of the Month Club membership', 'D'),
  (10, 'In "Elf," which of these is NOT one of the four main elf food groups?', 'Candy canes', 'Gingerbread', 'Candy corn', 'Syrup', 'B'),
  -- Hard
  (11, 'Who plays Ebenezer Scrooge in "The Muppet Christmas Carol"?', 'Michael Caine', 'Patrick Stewart', 'Bill Murray', 'Jim Carrey', 'A'),
  (12, 'In "It''s a Wonderful Life," what is the name of George Bailey''s guardian angel?', 'Gabriel', 'Joseph', 'Clarence', 'Harry', 'C'),
  (13, 'In "Home Alone," what is the name of the old gangster movie Kevin plays to scare people off?', 'Gangsters in Paradise', 'Guns of Christmas Eve', 'The Filthy Rotten Bandits', 'Angels with Filthy Souls', 'D'),
  (14, 'In "Elf," which actor plays Buddy''s real father, Walter Hobbs?', 'Ed Asner', 'James Caan', 'Bob Newhart', 'Robert De Niro', 'B'),
  (15, 'Who won an Oscar for playing Kris Kringle in the original 1947 "Miracle on 34th Street"?', 'Richard Attenborough', 'Jimmy Stewart', 'Edmund Gwenn', 'Bing Crosby', 'C')
) v(n, text, a, b, c, d, correct)
where not exists (select 1 from trivia_private.questions);

-- =====================================================================
-- Internal helpers (not callable from the web)
-- =====================================================================

create or replace function trivia_private.public_question(p_n int)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'n', q.n, 'text', q.text,
    'options', (select coalesce(jsonb_agg(jsonb_build_object('letter', o.letter, 'text', o.txt) order by o.letter), '[]'::jsonb)
                from (values ('A', q.a), ('B', q.b), ('C', q.c), ('D', q.d)) o(letter, txt)
                where coalesce(btrim(o.txt), '') <> ''))
  from trivia_private.questions q where q.n = p_n;
$$;

-- Sets the phase/question and recomputes what phones are allowed to see.
drop function if exists trivia_private.set_state(int, text);
create or replace function trivia_private.set_state(p_q int, p_phase text, p_new_game boolean default false)
returns void language plpgsql set search_path = '' as $$
declare
  k int := case when p_phase in ('revealed','ended') then p_q else greatest(p_q - 1, 0) end;
begin
  update public.game set
    game_id  = game_id + case when p_new_game then 1 else 0 end,
    q        = p_q,
    phase    = p_phase,
    total    = (select count(*) from trivia_private.questions),
    question = case when p_phase in ('open','revealed') then trivia_private.public_question(p_q) end,
    revealed = coalesce((select array_agg(correct::text order by n) from trivia_private.questions where n <= k), '{}'),
    updated_at = now()
  where id = 1;
end $$;

create or replace function trivia_private.check_pin(p_pin text)
returns boolean language plpgsql set search_path = '' as $$
begin
  if exists (select 1 from trivia_private.settings where id = 1 and host_pin = btrim(coalesce(p_pin, ''))) then
    return true;
  end if;
  perform pg_sleep(0.7);   -- slows down PIN guessing
  return false;
end $$;

create or replace function trivia_private.clean_name(p text)
returns text language sql immutable set search_path = '' as $$
  select left(btrim(regexp_replace(regexp_replace(coalesce(p, ''), '[[:cntrl:]]', ' ', 'g'), '\s+', ' ', 'g')), 30);
$$;

-- =====================================================================
-- Player functions
-- =====================================================================

-- Join (or re-join with the token saved on the phone).
create or replace function public.join_game(p_name text, p_token uuid default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  g    public.game;
  pl   public.players;
  nm   text := trivia_private.clean_name(p_name);
begin
  select * into g from public.game where id = 1;

  if p_token is not null then
    select * into pl from public.players where token = p_token and game_id = g.game_id;
    if found then
      return jsonb_build_object('ok', true, 'resumed', true, 'name', pl.name, 'token', pl.token, 'gameId', g.game_id);
    end if;
  end if;

  if nm = '' then return jsonb_build_object('ok', false, 'error', 'Please enter your name.'); end if;

  begin
    insert into public.players (game_id, name) values (g.game_id, nm) returning * into pl;
  exception when unique_violation then
    return jsonb_build_object('ok', false, 'error', 'Someone already joined as "' || nm || '". Try adding a last initial.');
  end;
  return jsonb_build_object('ok', true, 'name', pl.name, 'token', pl.token, 'gameId', g.game_id);
end $$;

-- Lock in an answer for the current question.
create or replace function public.submit_answer(p_token uuid, p_q int, p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  g    public.game;
  pid  uuid;
  ans  text := upper(left(btrim(coalesce(p_answer, '')), 1));
  key  text;
  prev text;
  is_option boolean;
begin
  select * into g from public.game where id = 1 for share;   -- waits if the host is mid-click
  select id into pid from public.players where token = p_token and game_id = g.game_id;
  if pid is null then return jsonb_build_object('ok', false, 'notJoined', true, 'error', 'Please join again.'); end if;
  if g.phase <> 'open' or p_q <> g.q then
    return jsonb_build_object('ok', false, 'closed', true, 'error', 'This question is closed.');
  end if;

  select correct, (g.question -> 'options') @> jsonb_build_array(jsonb_build_object('letter', ans))
    into key, is_option
    from trivia_private.questions where n = p_q;
  if is_option is not true then return jsonb_build_object('ok', false, 'error', 'Pick one of the answers.'); end if;

  insert into public.answers (player_id, q, answer, correct)
  values (pid, p_q, ans, ans = key)
  on conflict (player_id, q) do nothing;

  if not found then
    select answer into prev from public.answers where player_id = pid and q = p_q;
    return jsonb_build_object('ok', true, 'duplicate', true, 'answer', prev);
  end if;
  return jsonb_build_object('ok', true, 'answer', ans);
end $$;

-- Leaderboard: only revealed questions count, so scores never give an answer away.
-- Ties go to whoever reached that score first.
create or replace function public.get_leaderboard()
returns jsonb language sql stable security definer set search_path = '' as $$
  with g as (
    select game_id, phase, q, coalesce(array_length(revealed, 1), 0) as k from public.game where id = 1
  ),
  s as (
    select p.name,
           count(*) filter (where a.correct and a.q <= g.k) as score,
           max(a.created_at) filter (where a.correct and a.q <= g.k) as reached
    from g
    join public.players p on p.game_id = g.game_id
    left join public.answers a on a.player_id = p.id
    group by p.id, p.name
  ),
  r as (
    select name, score, row_number() over (order by score desc, reached asc nulls last, lower(name)) as rank from s
  )
  select jsonb_build_object(
    'ok', true,
    'phase', g.phase,
    'q', g.q,
    'accepting', g.phase = 'open',
    'playerCount', (select count(*) from r),
    'answered', case when g.q > 0 then (select count(*) from public.answers a join public.players p on p.id = a.player_id
                                        where p.game_id = g.game_id and a.q = g.q) else 0 end,
    'players', coalesce((select jsonb_agg(jsonb_build_object('rank', rank, 'name', name, 'score', score) order by rank) from r), '[]'::jsonb)
  ) from g;
$$;

-- A player's final score and rank (shown on their phone at the end).
create or replace function public.my_result(p_token uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce((
    select jsonb_build_object('ok', true, 'rank', (e->>'rank')::int, 'score', (e->>'score')::int,
                              'players', (lb->>'playerCount')::int)
    from public.get_leaderboard() lb,
         jsonb_array_elements(lb->'players') e,
         public.players p
    where p.token = p_token and e->>'name' = p.name
  ), jsonb_build_object('ok', false));
$$;

-- =====================================================================
-- Host functions (all need the Host PIN)
-- =====================================================================

create or replace function public.host_status(p_pin text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  g  public.game;
  qr trivia_private.questions;
  nx trivia_private.questions;
  answered int := 0; right_ct int := 0; players int;
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  select * into g from public.game where id = 1;
  select count(*) into players from public.players where game_id = g.game_id;
  if g.q > 0 then
    select count(*), count(*) filter (where a.correct) into answered, right_ct
    from public.answers a join public.players p on p.id = a.player_id
    where p.game_id = g.game_id and a.q = g.q;
  end if;
  select * into qr from trivia_private.questions where n = g.q;
  select * into nx from trivia_private.questions where n = g.q + 1;
  return jsonb_build_object(
    'ok', true, 'phase', g.phase, 'q', g.q,
    'total', (select count(*) from trivia_private.questions),
    'players', players, 'answered', answered, 'correctCount', right_ct,
    'question', case when qr.n is not null then trivia_private.public_question(qr.n) || jsonb_build_object('correct', qr.correct) end,
    'next', case when nx.n is not null then trivia_private.public_question(nx.n) end
  );
end $$;

-- cmd: start | reveal | next | reopen | end
-- p_from_q / p_from_phase = what the host screen was showing, so a double-click can't skip a question.
create or replace function public.host_action(p_pin text, p_cmd text, p_from_q int, p_from_phase text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  g public.game;
  total int;
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  select * into g from public.game where id = 1 for update;
  select count(*) into total from trivia_private.questions;

  if p_from_q = g.q and p_from_phase = g.phase then
    if    p_cmd = 'start'  and g.phase = 'lobby' and total > 0 then perform trivia_private.set_state(1, 'open');
    elsif p_cmd = 'reveal' and g.phase = 'open'                then perform trivia_private.set_state(g.q, 'revealed');
    elsif p_cmd = 'next'   and g.phase = 'revealed' then
      if g.q < total then perform trivia_private.set_state(g.q + 1, 'open');
      else perform trivia_private.set_state(g.q, 'ended'); end if;
    elsif p_cmd = 'reopen' and g.phase = 'revealed'            then perform trivia_private.set_state(g.q, 'open');
    -- ending mid-question drops that unrevealed question from scoring
    elsif p_cmd = 'end'    and g.phase in ('open','revealed')  then
      perform trivia_private.set_state(case when g.phase = 'open' then g.q - 1 else g.q end, 'ended');
    end if;
  end if;
  return public.host_status(p_pin);
end $$;

create or replace function public.host_get_questions(p_pin text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  return jsonb_build_object('ok', true, 'questions', coalesce((
    select jsonb_agg(jsonb_build_object('text', text, 'a', a, 'b', b, 'c', coalesce(c, ''), 'd', coalesce(d, ''), 'correct', correct) order by n)
    from trivia_private.questions), '[]'::jsonb));
end $$;

-- Replaces all questions. Only allowed in the lobby or after the game has ended.
-- p_questions: [{text, a, b, c, d, correct}, ...]
create or replace function public.host_save_questions(p_pin text, p_questions jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  g public.game;
  item jsonb;
  i int := 0;
  letters text;
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  select * into g from public.game where id = 1 for update;
  if g.phase not in ('lobby','ended') then
    return jsonb_build_object('ok', false, 'error', 'Questions can only be changed before the game starts (or after Reset).');
  end if;
  if jsonb_typeof(p_questions) <> 'array' then return jsonb_build_object('ok', false, 'error', 'Bad data.'); end if;

  -- check everything first
  for item in select * from jsonb_array_elements(p_questions) loop
    i := i + 1;
    letters := 'AB' || case when coalesce(btrim(item->>'c'), '') <> '' then 'C' else '' end
                    || case when coalesce(btrim(item->>'d'), '') <> '' then 'D' else '' end;
    if coalesce(btrim(item->>'text'), '') = '' or coalesce(btrim(item->>'a'), '') = '' or coalesce(btrim(item->>'b'), '') = '' then
      return jsonb_build_object('ok', false, 'error', 'Question ' || i || ' needs a question and at least answers A and B.');
    end if;
    if position(upper(coalesce(item->>'correct', '?')) in letters) = 0 or length(coalesce(item->>'correct', '')) <> 1 then
      return jsonb_build_object('ok', false, 'error', 'Question ' || i || ': the correct answer must be one of the filled-in letters.');
    end if;
  end loop;

  delete from trivia_private.questions where true;
  insert into trivia_private.questions (n, text, a, b, c, d, correct)
  select ord, btrim(x->>'text'), btrim(x->>'a'), btrim(x->>'b'),
         nullif(btrim(x->>'c'), ''), nullif(btrim(x->>'d'), ''), upper(x->>'correct')
  from jsonb_array_elements(p_questions) with ordinality t(x, ord);

  perform trivia_private.set_state(g.q, g.phase);   -- refresh the question count
  return public.host_get_questions(p_pin);
end $$;

-- Clears all players and answers and goes back to the lobby. Questions are kept.
create or replace function public.host_reset(p_pin text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  perform 1 from public.game where id = 1 for update;
  delete from public.players where true;             -- answers go with them
  perform trivia_private.set_state(0, 'lobby', true);   -- new game id: phones see a new game and start fresh
  return public.host_status(p_pin);
end $$;

create or replace function public.host_set_pin(p_pin text, p_new_pin text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not trivia_private.check_pin(p_pin) then return jsonb_build_object('ok', false, 'badPin', true, 'error', 'Wrong host PIN.'); end if;
  if length(btrim(coalesce(p_new_pin, ''))) < 4 then return jsonb_build_object('ok', false, 'error', 'Use at least 4 characters.'); end if;
  update trivia_private.settings set host_pin = btrim(p_new_pin) where id = 1;
  return jsonb_build_object('ok', true);
end $$;

-- ---------- who may call what ----------

revoke all on all functions in schema trivia_private from public, anon, authenticated;

do $$
declare f text;
begin
  foreach f in array array[
    'public.join_game(text, uuid)', 'public.submit_answer(uuid, int, text)', 'public.get_leaderboard()',
    'public.my_result(uuid)', 'public.host_status(text)', 'public.host_action(text, text, int, text)',
    'public.host_get_questions(text)', 'public.host_save_questions(text, jsonb)', 'public.host_reset(text)',
    'public.host_set_pin(text, text)']
  loop
    execute format('revoke all on function %s from public', f);
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
end $$;

-- make sure the game row reflects the current questions
do $$ begin perform trivia_private.set_state(q, phase) from public.game where id = 1; end $$;
