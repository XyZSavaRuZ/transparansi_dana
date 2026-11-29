class DonationRequestsController < ApplicationController
  skip_forgery_protection only: :create,
                          if: -> { request.format.json? }

  def create
    result = DonationRequestCreator.call(donation_request_params)

    if result.success?
      render json: DonationRequestSerializer.success(result.donation_request),
             status: :created
    else
      render_error(result)
    end
  end
  private

  def donation_request_params
    params.require(:donation_request).permit(
      :orphanage_id,
      :request_code,
      :donor_name,
      :donor_email,
      :proposed_amount
    )
  end

  def render_error(result)
    case result.error
    when :not_found
      render json: DonationRequestSerializer.error(
        "not_found",
        "Panti asuhan tidak ditemukan."
      ), status: :not_found

    when :conflict
      render json: DonationRequestSerializer.error(
        "conflict",
        "Kode pengajuan sudah digunakan."
      ), status: :conflict

    when :validation_failed
      render json: DonationRequestSerializer.error(
        "validation_failed",
        "Pengajuan donasi tidak valid.",
        details: result.donation_request.errors.to_hash
      ), status: :unprocessable_entity

     when :internal_error
      render json: DonationRequestSerializer.error(
        "internal_error",
        "Terjadi kesalahan internal. Silakan coba lagi."
      ), status: :internal_server_error
    end
  end
end
