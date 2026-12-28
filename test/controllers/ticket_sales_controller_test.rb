require "test_helper"

class TicketSalesControllerTest < ActionDispatch::IntegrationTest
  test "two buyers race for one ticket over HTTP" do
    event = "event-#{SecureRandom.hex(4)}"

    post "/events/#{event}/hold", params: { buyer: "ada" }, as: :json
    assert_response :success
    assert response.parsed_body.fetch("held")

    post "/events/#{event}/hold", params: { buyer: "grace" }, as: :json
    assert_response :conflict
    refute response.parsed_body.fetch("held")

    get "/events/#{event}"
    assert_response :success
    assert_equal [ "ada" ], response.parsed_body.fetch("holds").keys

    post "/events/#{event}/confirm", params: { buyer: "ada" }, as: :json
    assert_response :success
    assert response.parsed_body.fetch("confirmed")

    post "/events/#{event}/hold", params: { buyer: "grace" }, as: :json
    assert_response :conflict
  end

  test "a hold without a buyer is rejected" do
    post "/events/event-missing-buyer/hold", params: {}, as: :json
    assert_response :bad_request
  end
end
