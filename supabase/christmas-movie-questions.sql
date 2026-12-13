-- =====================================================================
-- Christmas MOVIE trivia: 15 questions that get harder as the game goes on
--   1–5 easy · 6–10 medium · 11–15 hard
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
  (7, 'In "Home Alone," what nickname do the burglars Harry and Marv give themselves?', 'The Sticky Bandits', 'The Holiday Bandits', 'The Wet Bandits', 'The Night Bandits', 'C'),
  (8, 'In "It''s a Wonderful Life," what happens every time a bell rings?', 'Someone falls in love', 'An angel gets his wings', 'A wish comes true', 'Santa takes off', 'B'),
  (9, 'In "National Lampoon''s Christmas Vacation," what does Clark get instead of his Christmas bonus?', 'A fruitcake', 'A gift card', 'A company mug', 'A Jelly of the Month Club membership', 'D'),
  (10, 'In "Elf," which of these is NOT one of the four main elf food groups?', 'Candy canes', 'Gingerbread', 'Candy corn', 'Syrup', 'B'),
  -- Hard
  (11, 'Who plays Ebenezer Scrooge in "The Muppet Christmas Carol"?', 'Michael Caine', 'Patrick Stewart', 'Bill Murray', 'Jim Carrey', 'A'),
  (12, 'In "It''s a Wonderful Life," what is the name of George Bailey''s guardian angel?', 'Gabriel', 'Joseph', 'Clarence', 'Harry', 'C'),
  (13, 'In "Home Alone," what is the name of the old gangster movie Kevin plays to scare people off?', 'Gangsters in Paradise', 'Guns of Christmas Eve', 'The Filthy Rotten Bandits', 'Angels with Filthy Souls', 'D'),
  (14, 'In "Elf," which actor plays Buddy''s real father, Walter Hobbs?', 'Ed Asner', 'James Caan', 'Bob Newhart', 'Robert De Niro', 'B'),
  (15, 'Who won an Oscar for playing Kris Kringle in the original 1947 "Miracle on 34th Street"?', 'Richard Attenborough', 'Jimmy Stewart', 'Edmund Gwenn', 'Bing Crosby', 'C');

  -- refresh the question count the host page and phones see
  perform trivia_private.set_state(q, phase) from public.game where id = 1;
end $$;

select n, correct, text from trivia_private.questions order by n;
