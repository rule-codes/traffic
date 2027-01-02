#if PostgreSQL && !os(Windows)
    import Cardinal
    import ISO_4217
    import ISO_9075_2
    import ISO_9075_3
    import Money
    import PostgreSQL
    import PostgreSQL_SQL
    import PostgreSQL_Test_Support
    import SQL
    import Testing
    import Time
    import Traffic
    import Traffic_PostgreSQL
    import Traffic_Test_Support

    private let product = Traffic.Product("app")!

    private let zone = Traffic.Zone("Europe/Amsterdam")!

    private func text(_ query: ISO.`9075`.`2`.Fragment, on database: PostgreSQL.Database) async throws -> [String] {
        try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
            try connection.fetchAll(query) { row throws(ISO.`9075`.`3`.Error) in
                switch try row.value(at: 0) {
                case .text(let value): value
                default: ""
                }
            }
        }
    }

    private func run(_ statements: [ISO.`9075`.`2`.Fragment], on database: PostgreSQL.Database) async throws {
        try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
            for statement in statements {
                _ = try connection.execute(statement)
            }
        }
    }

    private func entry(
        _ kind: Traffic.Ledger.Kind,
        _ channel: String,
        count: Cardinal = 1,
        money: Money? = nil
    ) -> Traffic.Ledger.Entry {
        Traffic.Ledger.Entry(
            at: Time.Instant(secondsSinceUnixEpoch: 1_793_577_600),
            kind: kind,
            channel: Traffic.Channel(channel)!,
            count: count,
            money: money
        )
    }

    @Suite(.postgreSQL())
    struct `Traffic.Database Tests` {

        private var database: PostgreSQL.Database { get throws(PostgreSQL.Error) { try PostgreSQL.Test.Database.database } }

        private var counts: Traffic.Database { get throws(PostgreSQL.Error) { Traffic.Database(try database, zone: zone) } }

        @Test
        func `the database keeps the laws of a store`() async throws {
            try await counts.migrate(legacy: product)
            let event = Traffic.Event(product: product, kind: .visit, channel: .untagged)
            #expect(try await Traffic.Laws.counts(counts, event))
            #expect(try await Traffic.Laws.distinct(counts, event))
        }

        @Test
        func `migrating makes the eight columns, and running it again changes nothing`() async throws {
            try await counts.migrate(legacy: product)
            try await counts.migrate(legacy: product)
            let columns = try await text(
                "SELECT column_name FROM information_schema.columns WHERE table_name = 'event_count' ORDER BY ordinal_position",
                on: database
            )
            #expect(columns == ["day", "product", "kind", "channel", "source", "currency", "n", "cents"])
        }

        @Test
        func `the tables before event_count move into it once, each row by what it can say`() async throws {
            try await run(
                [
                    "create table download_count (day date not null, path text not null, n integer not null, primary key (day, path))",
                    """
                    create table channel_count (day date not null, kind text not null check (kind in ('visit', 'download')),
                        ref text not null, source text not null, n integer not null, primary key (day, kind, ref, source))
                    """,
                    "create table sale_count (day date not null, ref text not null, sales integer not null, primary key (day, ref))",
                    "insert into download_count values ('2026-11-02', '/a/App-1.0.zip', 5), ('2026-11-02', '/a/appcast.xml', 3)",
                    """
                    insert into channel_count values ('2026-11-02', 'visit', '', '', 4), ('2026-11-02', 'visit', 'x', 'x.com', 2),
                        ('2026-11-02', 'download', 'youtube', '', 2)
                    """,
                    "insert into sale_count values ('2026-11-02', '', 1)",
                ],
                on: database
            )
            try await counts.migrate(legacy: product)
            try await counts.migrate(legacy: product)
            let rows = try await text(
                "SELECT kind || ' ' || channel || ' ' || source || ' ' || n FROM event_count ORDER BY 1",
                on: database
            )
            #expect(
                rows == [
                    "download unknown  3", "download youtube  2", "update_check update  3", "visit untagged  4",
                    "visit x x.com 2",
                ]
            )
            let left = try await text(
                "SELECT table_name FROM information_schema.tables WHERE table_name IN ('download_count', 'channel_count', 'sale_count')",
                on: database
            )
            #expect(left.isEmpty)
        }

        @Test
        func `a count adds to today's row and its pair is known`() async throws {
            try await counts.migrate()
            let event = Traffic.Event(
                product: product,
                kind: .visit,
                channel: Traffic.Channel("x")!,
                source: Traffic.Source(referer: "https://x.com/", site: "example.org")
            )
            try await counts.count(event)
            try await counts.count(event)
            let pairs = try await counts.pairs()
            #expect(pairs == [Traffic.Pair(channel: "x", source: "x.com")])
            let visits = try await text(
                "SELECT visits || ' ' || visits_today FROM stats WHERE channel = 'x' AND product = 'app'",
                on: database
            )
            #expect(visits == ["2 2"])
        }

        @Test
        func `a rebuild replaces the money counts and checks revenue against the ledger`() async throws {
            try await counts.migrate()
            try await counts.count(Traffic.Event(product: product, kind: .activation, channel: .app))
            let eur = try ISO.`4217`.Code("eur")
            func euros(_ cents: Int64) -> Money? { Money(minorUnits: cents, currency: eur) }
            let ledger = Traffic.Ledger(entries: [
                entry(.checkout, "x"), entry(.checkout, "x"), entry(.sale, "x", money: euros(1800)),
                entry(.refund, "x", money: euros(-1900)), entry(.sale, "test-flow", money: euros(-100)),
                entry(.fee, "stripe", count: 0, money: euros(-300)),
            ])
            try await counts.rebuild(product, from: ledger)
            let second = try await counts.rebuild(product, from: ledger)
            #expect(second.isReconciled, "\(second.note)")
            let stats = try await text(
                "SELECT checkouts || ' ' || sales || ' ' || refunds || ' ' || activations FROM stats WHERE channel IS NULL",
                on: database
            )
            #expect(stats == ["2 0 1 1"])
            let revenue = try await text(
                "SELECT currency || ' ' || net_cents FROM revenue WHERE channel IS NULL AND product = 'app'",
                on: database
            )
            #expect(revenue == ["eur -500"])
            let noted = try await counts.rebuild(product, from: Traffic.Ledger(entries: ledger.entries, note: "other charges"))
            #expect(!noted.isReconciled)
            let sync = try await text("SELECT reconciled::text || ' ' || note FROM sync WHERE product = 'app'", on: database)
            #expect(sync == ["false other charges"])
        }

        @Test
        func `a rebuild names revenue that the ledger does not hold`() async throws {
            try await counts.migrate()
            try await run(
                ["insert into event_count values ('2026-11-02', 'app', 'visit', 'x', '', 'eur', 1, 100)"],
                on: database
            )
            let eur = try ISO.`4217`.Code("eur")
            let ledger = Traffic.Ledger(entries: [entry(.sale, "x", money: Money(minorUnits: 1800, currency: eur))])
            let reconciliation = try await counts.rebuild(product, from: ledger)
            #expect(!reconciliation.isReconciled)
            #expect(reconciliation.note.hasPrefix("revenue "))
            #expect(reconciliation.note.contains("1900"))
            #expect(reconciliation.note.contains("is not the ledger's"))
            #expect(reconciliation.note.contains("1800"))
        }

        @Test
        func `revenue that is stored under two spellings of a currency is one amount`() async throws {
            try await counts.migrate()
            try await run(
                [
                    """
                    insert into event_count values ('2026-11-02', 'app', 'visit', 'x', '', 'eur', 1, 100),
                        ('2026-11-02', 'app', 'visit', 'x', '', 'EUR', 1, 200)
                    """
                ],
                on: database
            )
            let reconciliation = try await counts.rebuild(product, from: Traffic.Ledger(entries: [], note: "other charges"))
            #expect(!reconciliation.isReconciled)
            #expect(reconciliation.note.hasPrefix("other charges; revenue "))
            #expect(reconciliation.note.contains("300"))
        }

        @Test
        func `a channel that is stored as no text is refused`() async throws {
            try await run(
                [
                    "create table event_count (day date not null, channel integer not null, source text not null)",
                    "insert into event_count values ((now() at time zone 'Europe/Amsterdam')::date, 1, '')",
                ],
                on: database
            )
            await #expect(throws: ISO.`9075`.`3`.Error.decoding("a channel or a source is no text")) { try await counts.pairs() }
        }

        @Test(arguments: [
            ("e1x", "1", "a revenue row is no currency and number"),
            ("eur", "null", "a revenue row is no currency and number"),
            ("xau", "1", "a revenue row is in a currency without a minor unit"),
        ])
        func `revenue that is no amount of a currency is refused`(currency: String, cents: String, reason: String) async throws {
            try await counts.migrate()
            try await run(
                [
                    "drop view revenue",
                    """
                    create view revenue as
                    select 'app' as product, null::text as channel, \(text: currency) as currency, nullif(\(text: cents), 'null')::int as net_cents
                    """,
                ],
                on: database
            )
            await #expect(throws: ISO.`9075`.`3`.Error.decoding(reason)) {
                try await counts.rebuild(product, from: Traffic.Ledger(entries: []))
            }
        }

        @Test
        func `an amount that is no whole number of its minor unit is refused, and nothing is stored`() async throws {
            try await counts.migrate()
            let cent = try #require(Money(minorUnits: 1, currency: try ISO.`4217`.Code("eur")))
            let split = try Money(amount: cent.amount, currency: try ISO.`4217`.Code("jpy"))
            await #expect(throws: ISO.`9075`.`3`.Error.execution("an amount of JPY is no whole number of its minor unit")) {
                try await counts.rebuild(product, from: Traffic.Ledger(entries: [entry(.checkout, "x"), entry(.sale, "x", money: split)]))
            }
            #expect(try await text("SELECT kind FROM event_count", on: database).isEmpty)
        }

        @Test
        func `a ledger whose amounts cannot be added exactly is refused`() async throws {
            var amount = try #require(Money(minorUnits: .max, currency: try ISO.`4217`.Code("eur")))
            var isExact = true
            while isExact {
                do throws(Money.Error) { amount = try amount.adding(amount) } catch { isExact = false }
            }
            let ledger = Traffic.Ledger(entries: [entry(.sale, "x", money: amount), entry(.sale, "x", money: amount)])
            await #expect(throws: ISO.`9075`.`3`.Error.execution("the ledger's amounts cannot be added")) {
                try await counts.rebuild(product, from: ledger)
            }
        }

        @Test(arguments: [(nil, "app sales"), ("shared", "shared")] as [(String?, String)])
        func `a rebuild holds the lock it is given, or else its product's`(lock: String?, name: String) async throws {
            try await counts.migrate()
            try await run(
                [
                    "create table held (matches boolean not null)",
                    """
                    create function note_lock() returns trigger language plpgsql as $$
                    begin
                        insert into held select objid::bigint = hashtext(\(text: name))::bigint & 4294967295
                        from pg_locks where locktype = 'advisory' and pid = pg_backend_pid();
                        return new;
                    end
                    $$
                    """,
                    "create trigger note_lock before insert on sync for each row execute function note_lock()",
                ],
                on: database
            )
            try await counts.rebuild(product, from: Traffic.Ledger(entries: []), lock: lock)
            #expect(try await text("SELECT matches::text FROM held", on: database) == ["true"])
        }
    }
#endif
