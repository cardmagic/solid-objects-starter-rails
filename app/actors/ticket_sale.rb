# One TicketSale actor owns one event. The event ID is the actor ID.
#
# Calls to one event commit one at a time, so two buyers who race for the last
# ticket cannot both hold it. A successful hold stores the hold and its
# ten-minute expiry reminder in the same commit. The buyer can release the hold,
# confirm it as a purchase, or let the reminder expire it.
class TicketSale < SolidObjects::Actor
  HOLD_DURATION = 10.minutes

  attribute :available, default: 1
  attribute :holds, default: -> { {} }
  attribute :sold, default: -> { {} }

  # Reads do not write, so a hold past its deadline is left out here and freed
  # by the next call or by its reminder.
  query :status do
    active = active_holds
    { "available" => available + (holds.length - active.length), "holds" => active, "sold" => sold }
  end

  def hold(buyer:)
    release_expired_holds
    return { held: true, available:, expires_at: holds.dig(buyer, "expires_at") } if holds.key?(buyer)
    return { held: false, available:, reason: "already_purchased" } if sold.key?(buyer)
    return { held: false, available:, reason: "sold_out" } if available.zero?

    deadline = HOLD_DURATION.from_now
    self.available -= 1
    self.holds = holds.merge(buyer => { "held_at" => Time.current.to_i, "expires_at" => deadline.to_i })
    schedule(at: deadline, key: buyer).expire(buyer:, expires_at: deadline.to_i)
    { held: true, available:, expires_at: deadline.to_i }
  end

  def release(buyer:)
    release_expired_holds
    return { released: false, available: } unless holds.key?(buyer)

    self.holds = holds.except(buyer)
    self.available += 1
    unschedule(:expire, key: buyer)
    { released: true, available: }
  end

  def confirm(buyer:)
    return { confirmed: true, available: } if sold.key?(buyer)

    release_expired_holds
    return { confirmed: false, available:, reason: "no_hold" } unless holds.key?(buyer)

    self.holds = holds.except(buyer)
    self.sold = sold.merge(buyer => Time.current.to_i)
    unschedule(:expire, key: buyer)
    { confirmed: true, available: }
  end

  # Runs from the reminder that the hold stored. A reminder carries the deadline
  # of the hold that stored it, so a late or repeated delivery cannot release a
  # newer hold by the same buyer.
  def expire(buyer:, expires_at:)
    return available unless holds.dig(buyer, "expires_at") == expires_at

    self.holds = holds.except(buyer)
    self.available += 1
  end

  private

  # A hold past its deadline no longer counts, even before the runtime has run
  # its reminder.
  def active_holds
    now = Time.current.to_i
    holds.select { |_buyer, hold| hold.fetch("expires_at") > now }
  end

  def release_expired_holds
    now = Time.current.to_i
    expired = holds.select { |_buyer, hold| hold.fetch("expires_at") <= now }.keys
    return if expired.empty?

    self.holds = holds.except(*expired)
    self.available += expired.length
    expired.each { |buyer| unschedule(:expire, key: buyer) }
  end
end
