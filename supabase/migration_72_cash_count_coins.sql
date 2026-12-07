-- V72: coins in the Finance Center cash counts (GHS 2 and 1 coins, 5 and 1 pesewa coins).
-- Run once in the Supabase SQL editor for EACH church (DT and TT). Safe to re-run.
--
-- Before: a cash count could only hold 200,100,50,20,10,5,2,1 and 50/20/10 pesewas, and a GHS 2 or GHS 1 coin could not be
--         told apart from a GHS 2 or GHS 1 note. The 5 and 1 pesewa coins could not be entered at all.
-- After:  each count row has an is_coin flag, so a GHS 2 / GHS 1 coin is kept separate from the note, and 5 and 1 pesewas are allowed.
-- Existing rows are untouched (is_coin = false; anything under GHS 1 is always treated as a coin by the app).

alter table public.finance_weekly_cash_counts  add column if not exists is_coin boolean not null default false;
alter table public.finance_weekday_cash_counts add column if not exists is_coin boolean not null default false;

-- Replace the old "denomination in (...)" check and the old unique key (which did not know about is_coin).
do $$
declare r record;
begin
  for r in
    select c.conrelid::regclass as tbl, c.conname
    from pg_constraint c
    where c.conrelid in ('public.finance_weekly_cash_counts'::regclass, 'public.finance_weekday_cash_counts'::regclass)
      and c.contype in ('c', 'u')
      and pg_get_constraintdef(c.oid) ilike '%denomination%'
  loop
    execute format('alter table %s drop constraint %I', r.tbl, r.conname);
  end loop;
end $$;

alter table public.finance_weekly_cash_counts
  add constraint finance_weekly_cash_counts_denomination_chk check (denomination in (200,100,50,20,10,5,2,1,0.5,0.2,0.1,0.05,0.01)),
  add constraint finance_weekly_cash_counts_kind_uq unique (report_id, category, denomination, is_coin);

alter table public.finance_weekday_cash_counts
  add constraint finance_weekday_cash_counts_denomination_chk check (denomination in (200,100,50,20,10,5,2,1,0.5,0.2,0.1,0.05,0.01)),
  add constraint finance_weekday_cash_counts_kind_uq unique (collection_id, denomination, is_coin);
