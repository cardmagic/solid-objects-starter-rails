# Solid Objects starter for Rails

A Rails API app with one actor per event: two buyers can race for the same
ticket, a hold and its ten-minute expiry commit together, the buyer can
release or confirm the hold, and a confirmed purchase stays in SQLite.

State lives in the application's SQLite database. No Redis or other service
is needed.

Requirements: Ruby 3.3 or newer, Rails 7.1 or newer, SQLite 3.35 or newer.

    bundle install
    bin/rails db:prepare
    bin/rails test        # buyers race for one ticket; exactly one hold succeeds
    bin/ticket-demo       # hold, refuse, release, hold again, confirm, reload
    bin/rails server      # HTTP server on :3000

Reminders, such as the ten-minute expiry, run in the Solid Objects runtime.
Start it beside the web server in another terminal:

    bundle exec solid_objects start

Delivery of scheduled work is at least once, not exactly once.

## HTTP routes

Race two buyers for the same ticket:

    curl -s -X POST http://127.0.0.1:3000/events/event-42/hold \
      -H 'content-type: application/json' \
      -d '{"buyer":"ada"}'

    curl -s -X POST http://127.0.0.1:3000/events/event-42/hold \
      -H 'content-type: application/json' \
      -d '{"buyer":"grace"}'

The first response has `"held": true`. The second has `"held": false` with
status 409. The successful hold and its ten-minute expiry are committed
together in `storage/development.sqlite3`.

Ada can release the hold, which frees the ticket for another buyer:

    curl -s -X POST http://127.0.0.1:3000/events/event-42/release \
      -H 'content-type: application/json' \
      -d '{"buyer":"ada"}'

Or confirm it as a purchase:

    curl -s -X POST http://127.0.0.1:3000/events/event-42/confirm \
      -H 'content-type: application/json' \
      -d '{"buyer":"ada"}'

`GET /events/event-42` returns the current `available` count, `holds`, and
`sold` purchases.

If nobody releases or confirms a hold, its reminder expires it after ten
minutes and the ticket is available again. The reminder is stored in SQLite,
so it still runs if the runtime was stopped when it came due and starts later.

The grants in `config/initializers/solid_objects_ticket_sale.rb` are for this
local example only. Production policies must bind actor IDs and operations to
the authenticated user or tenant.

## Files

- `app/actors/ticket_sale.rb`: the `TicketSale` actor: `hold`, `release`, `confirm`, the scheduled `expire`, and the `status` query
- `app/controllers/ticket_sales_controller.rb`: the HTTP routes
- `config/routes.rb`: `GET /events/:event_id` and `POST /events/:event_id/hold`, `/release`, `/confirm`
- `bin/ticket-demo`: a command-line run of the hold, release, and confirm flow
- `config/initializers/solid_objects.rb`: the Solid Objects configuration written by `solid_objects:install`
- `config/initializers/solid_objects_ticket_sale.rb`: grants messages and queries to `TicketSale` only
- `db/migrate/`: the Solid Objects tables
- `test/actors/ticket_sale_test.rb`: concurrent holds on one ticket, release, expiry, and a purchase reloaded by a fresh process
- `test/controllers/ticket_sales_controller_test.rb`: the same race over HTTP

## License

MIT. See `MIT-LICENSE`.
