# These grants let any caller send messages to TicketSale actors and read their
# state. They are for this local example only. Every other actor type, and every
# destroy, subscription, administration, and transmission request, still goes to
# the policies in config/initializers/solid_objects.rb, which deny by default.
#
# A production policy must bind the actor type, the actor ID, and the operation
# to the authenticated user or tenant. See:
# https://github.com/cardmagic/solid-objects-ruby/blob/main/docs/authorization.md
SolidObjects.configure do |configuration|
  application_message_policy = configuration.authorize_message
  application_query_policy = configuration.authorize_query

  configuration.authorize_message = lambda do |actor_type:, **arguments|
    actor_type == "TicketSale" || application_message_policy.call(actor_type:, **arguments)
  end
  configuration.authorize_query = lambda do |actor_type:, **arguments|
    actor_type == "TicketSale" || application_query_policy.call(actor_type:, **arguments)
  end
end
