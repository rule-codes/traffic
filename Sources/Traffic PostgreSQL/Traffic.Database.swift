#if PostgreSQL && !os(Windows)
    import Cardinal
    import ISO_4217
    import ISO_9075_2
    public import ISO_9075_3
    public import PostgreSQL
    public import PostgreSQL_SQL
    import SQL
    import Time
    public import Traffic

    extension Traffic {
        public struct Database: Sendable {
            public let database: PostgreSQL.Database

            public let zone: Traffic.Zone

            public init(_ database: PostgreSQL.Database, zone: Traffic.Zone) {
                self.database = database
                self.zone = zone
            }
        }
    }

    extension Traffic.Database {
        public func migrate(legacy: Traffic.Product? = nil) async throws(ISO.`9075`.`3`.Error) {
            let statements = Self.statements(zone: zone, legacy: legacy)
            try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                for statement in statements {
                    _ = try connection.execute(statement)
                }
            }
        }
    }

    extension Traffic.Database {
        @discardableResult
        public func rebuild(
            _ product: Traffic.Product,
            from ledger: Traffic.Ledger,
            lock: String? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> Traffic.Reconciliation {
            let zone = zone.name
            let lock = lock ?? "\(product.slug) sales"
            return try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute("SELECT pg_advisory_xact_lock(hashtext(\(lock)))")
                _ = try connection.execute(
                    "DELETE FROM event_count WHERE product = \(product.slug) AND kind IN ('checkout', 'abandoned', 'sale', 'refund', 'fee')"
                )
                for entry in ledger.entries {
                    _ = try connection.execute(
                        """
                        INSERT INTO event_count (day, product, kind, channel, source, currency, n, cents)
                        VALUES ((to_timestamp(\(Int(entry.at.seconds))) AT TIME ZONE \(text: zone))::date, \(product.slug), \(entry.kind.rawValue), \(entry.channel.slug), '', \(entry.currency?.value.lowercased() ?? ""), \(Int(clamping: entry.count)), \(entry.cents))
                        ON CONFLICT (day, product, kind, channel, source, currency)
                        DO UPDATE SET n = event_count.n + excluded.n, cents = event_count.cents + excluded.cents
                        """
                    )
                }
                let viewed = try connection.fetchAll(
                    "SELECT currency, net_cents FROM revenue WHERE product = \(product.slug) AND channel IS NULL"
                ) { row throws(ISO.`9075`.`3`.Error) in
                    guard case .text(let currency) = try row.value(at: 0), case .int(let cents) = try row.value(at: 1) else {
                        throw ISO.`9075`.`3`.Error.decoding("a revenue row is no currency and number")
                    }
                    do throws(ISO.`4217`.Code.Error) {
                        return (try ISO.`4217`.Code(currency), Int(cents))
                    } catch {
                        throw ISO.`9075`.`3`.Error.decoding("a revenue row is no currency and number")
                    }
                }
                var note = ledger.note
                let totals = Dictionary(uniqueKeysWithValues: viewed)
                if totals != ledger.totals {
                    let difference = "revenue \(totals) is not the ledger's \(ledger.totals)"
                    note = note.isEmpty ? difference : note + "; " + difference
                }
                _ = try connection.execute(
                    """
                    INSERT INTO sync (product, synced_at, reconciled, note) VALUES (\(product.slug), now(), \(note.isEmpty), \(note))
                    ON CONFLICT (product) DO UPDATE SET synced_at = excluded.synced_at, reconciled = excluded.reconciled, note = excluded.note
                    """
                )
                return Traffic.Reconciliation(note: note)
            }
        }
    }
#endif
