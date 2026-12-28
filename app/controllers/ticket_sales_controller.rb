class TicketSalesController < ApplicationController
  before_action :require_buyer, only: %i[hold release confirm]

  def show
    render json: sale.status
  end

  def hold
    result = sale.hold(buyer:)
    render json: result, status: result.fetch("held") ? :ok : :conflict
  end

  def release
    result = sale.release(buyer:)
    render json: result, status: result.fetch("released") ? :ok : :conflict
  end

  def confirm
    result = sale.confirm(buyer:)
    render json: result, status: result.fetch("confirmed") ? :ok : :conflict
  end

  private

  def sale
    TicketSale.ref(params[:event_id])
  end

  def buyer
    params[:buyer].to_s
  end

  def require_buyer
    render json: { error: "buyer must be a non-empty string" }, status: :bad_request if buyer.blank?
  end
end
