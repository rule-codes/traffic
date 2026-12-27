#if PostgreSQL && !os(Windows)
    import Cardinal
    import ISO_4217
    import Money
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
            let expected: [ISO.`4217`.Code: Money]
            do throws(Money.Error) {
                expected = try ledger.totals
            } catch {
                throw ISO.`9075`.`3`.Error.execution("the ledger's amounts cannot be added")
            }
            return try await database.write(transaction: .opened) { connection throws(ISO.`9075`.`3`.Error) in
                _ = try connection.execute("SELECT pg_advisory_xact_lock(hashtext(\(lock)))")
                _ = try connection.execute(
                    "DELETE FROM event_count WHERE product = \(product.slug) AND kind IN ('checkout', 'abandoned', 'sale', 'refund', 'fee')"
                )
                for entry in ledger.entries {
                    var cents = 0
                    if let money = entry.money {
                        guard let units = money.minorUnits else {
                            throw ISO.`9075`.`3`.Error.execution("an amount of \(money.currency.value) is no whole number of its minor unit")
                        }
                        cents = Int(units)
                    }
                    _ = try connection.execute(
                        """
                        INSERT INTO event_count (day, product, kind, channel, source, currency, n, cents)
                        VALUES ((to_timestamp(\(Int(entry.at.seconds))) AT TIME ZONE \(text: zone))::date, \(product.slug), \(entry.kind.rawValue), \(entry.channel.slug), '', \(entry.money?.currency.value.lowercased() ?? ""), \(Int(clamping: entry.count)), \(cents))
                        ON CONFLICT (day, product, kind, channel, source, currency)
                        DO UPDATE SET n = event_count.n + excluded.n, cents = event_count.cents + excluded.cents
                        """
                    )
                }
                let viewed = try connection.fetchAll(
                    """
                    SELECT upper(currency), sum(net_cents)::bigint FROM revenue
                    WHERE product = \(product.slug) AND channel IS NULL GROUP BY 1
                    """
                ) { row throws(ISO.`9075`.`3`.Error) in
                    guard case .text(let currency) = try row.value(at: 0), case .int(let cents) = try row.value(at: 1) else {
                        throw ISO.`9075`.`3`.Error.decoding("a revenue row is no currency and number")
                    }
                    let code: ISO.`4217`.Code
                    do throws(ISO.`4217`.Code.Error) {
                        code = try ISO.`4217`.Code(currency)
                    } catch {
                        throw ISO.`9075`.`3`.Error.decoding("a revenue row is no currency and number")
                    }
                    guard let money = Money(minorUnits: Int64(cents), currency: code) else {
                        throw ISO.`9075`.`3`.Error.decoding("a revenue row is in a currency without a minor unit")
                    }
                    return money
                }
                var totals: [ISO.`4217`.Code: Money] = [:]
                for money in viewed {
                    totals[money.currency] = money
                }
                var note = ledger.note
                if totals != expected {
                    let difference = "revenue \(totals.compactMapValues(\.minorUnits)) is not the ledger's \(expected.compactMapValues(\.minorUnits))"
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
