#if PostgreSQL && !os(Windows)
    import ISO_9075_2
    import PostgreSQL_SQL
    import SQL
    import Traffic

    extension Traffic.Database {
        static func statements(zone: Traffic.Zone, legacy: Traffic.Product?) -> [ISO.`9075`.`2`.Fragment] {
            var statements = tables
            if let legacy {
                statements.append(adoption(legacy))
            }
            statements += untagging
            statements += views(zone: zone)
            return statements
        }

        private static var tables: [ISO.`9075`.`2`.Fragment] {
            [
                "SET LOCAL lock_timeout = 5000",
                "SET LOCAL statement_timeout = 60000",
                """
                create table if not exists event_count (
                    day date not null,
                    product text not null,
                    kind text not null,
                    channel text not null,
                    source text not null,
                    currency text not null default '',
                    n integer not null,
                    cents integer not null,
                    primary key (day, product, kind, channel, source, currency)
                )
                """,
                "alter table event_count add column if not exists currency text not null default ''",
                "alter table event_count drop constraint if exists event_count_kind_check",
                """
                alter table event_count add constraint event_count_kind_check
                    check (kind in ('visit', 'download', 'update_check', 'checkout', 'abandoned', 'sale', 'refund', 'fee', 'activation'))
                """,
                """
                do $$
                begin
                    if (select count(*) from pg_index i join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey)
                        where i.indrelid = 'event_count'::regclass and i.indisprimary) < 6 then
                        alter table event_count drop constraint event_count_pkey;
                        alter table event_count add primary key (day, product, kind, channel, source, currency);
                    end if;
                end
                $$
                """,
                """
                create table if not exists sync (
                    product text primary key,
                    synced_at timestamptz not null,
                    reconciled boolean not null,
                    note text not null default ''
                )
                """,
            ]
        }

        private static func adoption(_ product: Traffic.Product) -> ISO.`9075`.`2`.Fragment {
            let name = product.slug
            return """
                do $$
                begin
                    if to_regclass('download_count') is not null then
                        drop view if exists channel_totals;
                        drop view if exists channels;
                        insert into event_count
                        select day, \(text: name), 'update_check', 'update', '', '', n, 0 from download_count where path like '%.xml'
                        union all
                        select z.day, \(text: name), 'download', 'unknown', '', '', z.n - coalesce(named.n, 0), 0
                        from (select day, sum(n)::int as n from download_count where path like '%.zip' group by day) as z
                        left join (select day, sum(n)::int as n from channel_count where kind = 'download' group by day) as named
                            on named.day = z.day
                        where z.n - coalesce(named.n, 0) > 0
                        union all
                        select day, \(text: name), kind, case when ref = '' then 'direct' else ref end, source, '', n, 0 from channel_count
                        on conflict (day, product, kind, channel, source, currency) do update set n = event_count.n + excluded.n;
                        drop table download_count, channel_count;
                        drop table if exists sale_count;
                    end if;
                end
                $$
                """
        }

        private static var untagging: [ISO.`9075`.`2`.Fragment] {
            [
                """
                insert into event_count (day, product, kind, channel, source, currency, n, cents)
                select day, product, kind, 'untagged', source, currency, n, cents from event_count where channel = 'direct'
                on conflict (day, product, kind, channel, source, currency)
                do update set n = event_count.n + excluded.n, cents = event_count.cents + excluded.cents
                """,
                "delete from event_count where channel = 'direct'",
            ]
        }

        private static func views(zone: Traffic.Zone) -> [ISO.`9075`.`2`.Fragment] {
            [
                "drop view if exists stats",
                "drop view if exists revenue",
                "drop view if exists counted",
                """
                create view counted as
                select *,
                       case when channel = 'test' or channel like 'test-%' then 'test'
                            when channel in ('homebrew', 'update', 'app', 'unknown', 'stripe') then 'other'
                            else 'page' end as grp,
                       channel = 'test' or channel like 'test-%' as test,
                       kind = 'fee' as fee,
                       day = (now() at time zone \(text: zone.name))::date as today
                from event_count
                """,
                """
                create view stats as
                select product, channel, grp, min(day) as since,
                       coalesce(sum(n) filter (where kind = 'visit'), 0)::int as visits,
                       coalesce(sum(n) filter (where kind = 'download' and channel <> 'update'), 0)::int as downloads,
                       coalesce(sum(n) filter (where kind = 'download' and channel = 'update'), 0)::int as updates,
                       coalesce(sum(n) filter (where kind = 'update_check'), 0)::int as update_checks,
                       coalesce(sum(n) filter (where kind = 'activation'), 0)::int as activations,
                       coalesce(sum(n) filter (where kind = 'checkout'), 0)::int as checkouts,
                       coalesce(sum(n) filter (where kind = 'abandoned'), 0)::int as abandoned,
                       (coalesce(sum(n) filter (where kind = 'sale'), 0) - coalesce(sum(n) filter (where kind = 'refund'), 0))::int as sales,
                       coalesce(sum(n) filter (where kind = 'refund'), 0)::int as refunds,
                       coalesce(sum(n) filter (where kind = 'visit' and today), 0)::int as visits_today,
                       coalesce(sum(n) filter (where kind = 'download' and channel <> 'update' and today), 0)::int as downloads_today,
                       coalesce(sum(n) filter (where kind = 'download' and channel = 'update' and today), 0)::int as updates_today,
                       coalesce(sum(n) filter (where kind = 'update_check' and today), 0)::int as update_checks_today,
                       coalesce(sum(n) filter (where kind = 'activation' and today), 0)::int as activations_today,
                       coalesce(sum(n) filter (where kind = 'checkout' and today), 0)::int as checkouts_today,
                       coalesce(sum(n) filter (where kind = 'abandoned' and today), 0)::int as abandoned_today,
                       (coalesce(sum(n) filter (where kind = 'sale' and today), 0)
                           - coalesce(sum(n) filter (where kind = 'refund' and today), 0))::int as sales_today,
                       coalesce(sum(n) filter (where kind = 'refund' and today), 0)::int as refunds_today
                from counted
                where kind <> 'fee'
                group by grouping sets ((product, grp, channel), (product, test))
                having grouping(channel) = 0 or not test
                order by product, channel is not null, grp, visits desc, downloads desc, channel
                """,
                """
                create view revenue as
                select product, channel, currency,
                       sum(cents)::int as net_cents,
                       coalesce(sum(cents) filter (where today), 0)::int as net_cents_today
                from counted
                where currency <> ''
                group by grouping sets ((product, channel, currency, fee), (product, currency))
                having grouping(channel) = 1 or not fee
                order by product, channel is not null, channel, currency
                """,
            ]
        }
    }
#endif
