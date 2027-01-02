
class DonationVerificationsController < ApplicationController
  before_action :require_admin!
  before_action :set_donation_request, only: [:show, :confirm, :reject]

  def index
    @donation_requests = DonationRequest
      .includes(:orphanage)
      .where(status: "pending", deleted_at: nil)
      .order(created_at: :desc)
  end

  def show
  end

  def confirm
    redirect_to new_donation_management_path(
      donation_request_id: @donation_request.id
    )
  end

  def reject
    rejection_reason = params[:rejection_reason].to_s.strip

    if rejection_reason.blank?
      redirect_to donation_verification_path(@donation_request),
                  alert: "Alasan penolakan wajib diisi."
      return
    end

    rejected = false

    @donation_request.with_lock do
      @donation_request.reload

      if @donation_request.status == "pending" &&
         @donation_request.donation.nil?

        DonationRequestEvent.create!(
          donation_request: @donation_request,
          event_type: "rejected",
          description: "Ditolak oleh admin. Alasan: #{rejection_reason}"
        )

        @donation_request.update!(status: "rejected")
        rejected = true
      end
    end

    if rejected
      redirect_to donation_verifications_path,
                  notice: "Pengajuan donasi berhasil ditolak."
    else
      redirect_to donation_verifications_path,
                  alert: "Pengajuan sudah diproses dan tidak dapat ditolak kembali."
    end
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error("Donation rejection failed: #{e.class}")
    redirect_to donation_verification_path(@donation_request),
                alert: "Penolakan gagal dicatat. Silakan coba kembali."
  end

  private

  def require_admin!
    return if current_user&.admin?

    if current_user
      redirect_to dashboard_path,
                  alert: "Hanya admin yang dapat mengakses verifikasi donasi."
    else
      redirect_to login_path,
                  alert: "Silakan login sebagai admin."
    end
  end

  def set_donation_request
    @donation_request = DonationRequest.find_by!(
      id: params[:id],
      deleted_at: nil
    )
  end
end
