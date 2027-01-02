class DashboardController < ApplicationController
  before_action :authenticate_user!

  def index
    @donation_requests = DonationRequest.where(deleted_at: nil)

    unless current_user.admin?
      @donation_requests = @donation_requests.where(
        orphanage_id: current_user.orphanage_id
      )
    end

    @total_requests = @donation_requests.count
    @total_amount = @donation_requests.sum(:proposed_amount)

    @status_counts = @donation_requests.group(:status).count

    @recent_requests = @donation_requests
      .includes(:orphanage)
      .order(created_at: :desc, id: :desc)
      .limit(5)
  end
end
