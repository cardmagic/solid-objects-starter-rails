Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  get "events/:event_id" => "ticket_sales#show", as: :event, constraints: { event_id: %r{[^/]+} }
  post "events/:event_id/hold" => "ticket_sales#hold", constraints: { event_id: %r{[^/]+} }
  post "events/:event_id/release" => "ticket_sales#release", constraints: { event_id: %r{[^/]+} }
  post "events/:event_id/confirm" => "ticket_sales#confirm", constraints: { event_id: %r{[^/]+} }
end
