require "test_helper"
require "open3"

class TicketSaleTest < ActiveSupport::TestCase
  test "concurrent holds on one ticket: exactly one succeeds" do
    event = "event-#{SecureRandom.hex(4)}"
    buyers = %w[ada grace alan edsger barbara]

    results = concurrently(buyers) { |buyer| TicketSale.ref(event).hold(buyer:) }

    assert_equal 1, results.count { |result| result.fetch("held") }
    assert_equal buyers.length - 1, results.count { |result| result["reason"] == "sold_out" }

    status = TicketSale.ref(event).status
    assert_equal 0, status.fetch("available")
    assert_equal 1, status.fetch("holds").length
  end

  test "releasing a hold lets a new buyer hold the ticket" do
    sale = TicketSale.ref("event-#{SecureRandom.hex(4)}")

    assert sale.hold(buyer: "ada").fetch("held")
    refute sale.hold(buyer: "grace").fetch("held")

    assert_equal({ "released" => true, "available" => 1 }, sale.release(buyer: "ada"))
    assert sale.hold(buyer: "grace").fetch("held")
    assert_equal [ "grace" ], sale.status.fetch("holds").keys
  end

  test "an expired hold lets a new buyer hold the ticket" do
    sale = TicketSale.ref("event-#{SecureRandom.hex(4)}")

    assert sale.hold(buyer: "ada").fetch("held")
    assert_equal 0, run_due_reminders(now: 9.minutes.from_now)
    assert_equal 1, run_due_reminders(now: 11.minutes.from_now)
    drain_solid_objects(roles: [ :actors ])

    assert_equal 1, sale.status.fetch("available")
    assert_empty sale.status.fetch("holds")
    assert sale.hold(buyer: "grace").fetch("held")
  end

  test "a confirmed purchase stays sold in SQLite for a fresh process" do
    event = "event-#{SecureRandom.hex(4)}"
    sale = TicketSale.ref(event)

    assert sale.hold(buyer: "ada").fetch("held")
    assert_equal({ "confirmed" => true, "available" => 0 }, sale.confirm(buyer: "ada"))

    # A separate Rails process opens the same SQLite file and looks the actor up again.
    script = "puts JSON.generate(TicketSale.ref(#{event.inspect}).status)"
    output, errors, process = Open3.capture3({ "RAILS_ENV" => "test" }, "bin/rails", "runner", script, chdir: Rails.root.to_s)
    assert process.success?, errors

    status = JSON.parse(output.lines.last)
    assert_equal 0, status.fetch("available")
    assert_equal [ "ada" ], status.fetch("sold").keys
    assert_empty status.fetch("holds")

    refute TicketSale.ref(event).hold(buyer: "grace").fetch("held")
  end

  private

  # Runs the block once per item, in separate threads released together.
  def concurrently(items)
    ready = Queue.new
    start = Queue.new
    threads = items.map do |item|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          yield(item)
        end
      rescue StandardError => error
        error
      end
    end
    items.length.times { ready.pop }
    items.length.times { start << true }
    threads.map(&:value).each { |result| raise result if result.is_a?(StandardError) }
  end
end
