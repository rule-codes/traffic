#if PostgreSQL && !os(Windows)
    public import ISO_9075_3
    import ISO_9075_2
    import PostgreSQL
    import PostgreSQL_SQL
    import SQL
    public import Traffic

    extension Traffic.Database: Traffic.Store {
        public func pairs() async throws(ISO.`9075`.`3`.Error) -> [Traffic.Pair] {
            let zone = zone.name
            return try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                try connection.fetchAll(
                    "SELECT DISTINCT channel, source FROM event_count WHERE day = (now() AT TIME ZONE \(text: zone))::date"
                ) { row throws(ISO.`9075`.`3`.Error) in
                    guard case .text(let channel) = try row.value(at: 0), case .text(let source) = try row.value(at: 1) else {
                        throw ISO.`9075`.`3`.Error.decoding("a channel or a source is no text")
                    }
                    return Traffic.Pair(channel: channel, source: source)
                }
            }
        }

        public func count(_ event: Traffic.Event) async throws(ISO.`9075`.`3`.Error) {
            let zone = zone.name
            try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute("SET LOCAL lock_timeout = 1000")
                _ = try connection.execute("SET LOCAL statement_timeout = 2000")
                _ = try connection.execute(
                    """
                    INSERT INTO event_count (day, product, kind, channel, source, n, cents)
                    VALUES ((now() AT TIME ZONE \(text: zone))::date, \(event.product.slug), \(event.kind.rawValue), \(event.channel.slug), \(event.source.name), 1, 0)
                    ON CONFLICT (day, product, kind, channel, source, currency) DO UPDATE SET n = event_count.n + 1
                    """
                )
            }
        }
    }
#endif
