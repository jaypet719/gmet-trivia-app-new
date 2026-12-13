// Small helper for talking to Supabase.
//  - rpc():       calls one of the game's database functions, retrying if the network blips
//  - getGame():   reads the current game state once
//  - watchGame(): live updates — Supabase pushes every change to the game the moment it happens
(function () {
  const cfg = window.TRIVIA_CONFIG || {};
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  let client = null;

  function isConfigured() {
    return !!window.supabase &&
      /^https:\/\/[^\s]+$/.test(cfg.SUPABASE_URL || '') && !/YOUR-PROJECT/.test(cfg.SUPABASE_URL) &&
      (cfg.SUPABASE_KEY || '').length > 20 && !/YOUR-/.test(cfg.SUPABASE_KEY);
  }

  function db() {
    if (!client) {
      client = window.supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_KEY, {
        auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
      });
    }
    return client;
  }

  async function rpc(fn, args, tries = 4) {
    let lastErr;
    for (let i = 0; i < tries; i++) {
      try {
        const { data, error } = await db().rpc(fn, args || {});
        if (error) throw new Error(error.message || 'Request failed');
        return data;
      } catch (err) {
        lastErr = err;
        if (i < tries - 1) await sleep(400 * 2 ** i + Math.random() * 400);
      }
    }
    throw lastErr;
  }

  // Turns the database row into what the pages use.
  function norm(row) {
    return {
      gameId: String(row.game_id),
      phase: row.phase,
      q: row.q,
      total: row.total,
      question: row.question,
      answers: row.revealed || [],   // correct letters of every question revealed so far
      updatedAt: Date.parse(row.updated_at) || 0,
    };
  }

  async function getGame() {
    const { data, error } = await db().from('game')
      .select('game_id,phase,q,total,question,revealed,updated_at').eq('id', 1).single();
    if (error) throw new Error(error.message);
    return norm(data);
  }

  // onChange(state) runs on every change; onStatus(true/false) reports whether the live link is up.
  function watchGame(onChange, onStatus) {
    db().channel('game-state')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'game' }, payload => {
        if (payload.new && payload.new.id === 1) onChange(norm(payload.new));
      })
      .subscribe(status => { if (onStatus) onStatus(status === 'SUBSCRIBED', status); });
  }

  window.TriviaApi = { isConfigured, rpc, getGame, watchGame };
})();
