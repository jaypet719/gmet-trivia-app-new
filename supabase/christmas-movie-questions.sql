-- =====================================================================
-- Christmas MOVIE trivia: 15 questions that get harder as the game goes on
--   1–5 easy · 6 medium · 7–11 hard · 12–15 very hard
--
-- Paste into Supabase → SQL Editor → New query → Run.
-- It REPLACES all current questions. It only runs while the game is in the
-- lobby or finished, so it can't change questions mid-game.
-- Players and scores are not touched (use Reset game on the host page for that).
-- =====================================================================

do $$
begin
  if (select phase from public.game where id = 1) not in ('lobby', 'ended') then
    raise exception 'A game is in progress. Finish it or press Reset game on the host page, then run this again.';
  end if;

  delete from trivia_private.questions where true;

  insert into trivia_private.questions (n, text, a, b, c, d, correct) values
  -- Easy
  (1, 'In "Elf," what is the name of Will Ferrell''s character?', 'Buddy', 'Jingle', 'Chip', 'Ralph', 'A'),
  (2, 'In "Home Alone," where is the McCallister family flying to when they leave Kevin behind?', 'London', 'Rome', 'Paris', 'New York', 'C'),
  (3, 'In "A Christmas Story," what does Ralphie want more than anything for Christmas?', 'A bicycle', 'A Red Ryder BB gun', 'A sled', 'A train set', 'B'),
  (4, 'In "How the Grinch Stole Christmas," what is the name of the Grinch''s dog?', 'Rex', 'Buddy', 'Spot', 'Max', 'D'),
  (5, 'In "The Polar Express," where does the train take the children?', 'The North Pole', 'Santa''s workshop in Lapland', 'The South Pole', 'Toyland', 'A'),
  -- Medium
  (6, 'In "Jingle All the Way," which action figure is Arnold Schwarzenegger desperate to buy?', 'Captain Jingle', 'Turbo-Man', 'Action Andy', 'Booster', 'B'),
  -- Hard
  (7, 'In "Elf," which New York department store does Buddy go to work at?', 'Macy''s', 'Gimbels', 'Saks Fifth Avenue', 'Bloomingdale''s', 'B'),
  (8, 'In "Home Alone," which McCallister owns the pet tarantula that gets loose in the house?', 'Jeff', 'Fuller', 'Buzz', 'Uncle Frank', 'C'),
  (9, 'In "Die Hard," what is the name of the villain played by Alan Rickman?', 'Simon Gruber', 'Karl Vreski', 'Theo', 'Hans Gruber', 'D'),
  (10, 'In "It''s a Wonderful Life," what is the name of George Bailey''s hometown?', 'Bedford Falls', 'Pottersville', 'Bailey Park', 'Hadleyville', 'A'),
  (11, 'In "Home Alone 2: Lost in New York," which hotel does Kevin check into?', 'The Waldorf Astoria', 'The Plaza Hotel', 'The Ritz-Carlton', 'The St. Regis', 'B'),
  -- Very hard
  (12, 'In "A Christmas Story," what message does Ralphie''s secret decoder ring finally reveal?', 'Be sure to drink your Ovaltine', 'You''ll shoot your eye out', 'Merry Christmas from Little Orphan Annie', 'Eat more Cream of Wheat', 'A'),
  (13, 'In "National Lampoon''s Christmas Vacation," what is the name of Cousin Eddie''s dog?', 'Rusty', 'Bubba', 'Snots', 'Moose', 'C'),
  (14, 'In "Scrooged," Bill Murray''s character Frank Cross is president of which TV network?', 'UBC', 'NBS', 'XBC', 'IBC', 'D'),
  (15, 'Which future movie star played young Susan Walker in the original 1947 "Miracle on 34th Street"?', 'Shirley Temple', 'Natalie Wood', 'Judy Garland', 'Elizabeth Taylor', 'B');

  -- refresh the question count the host page and phones see
  perform trivia_private.set_state(q, phase) from public.game where id = 1;
end $$;

select n, correct, text from trivia_private.questions order by n;
