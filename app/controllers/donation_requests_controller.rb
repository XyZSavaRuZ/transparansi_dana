class DonationRequestsController < ApplicationController
  before_action :authenticate_user!, only: [:create, :show, :destroy]

  def create
    attributes = donation_request_params.to_h

    unless current_user.admin?
      attributes[:orphanage_id] = current_user.orphanage_id
    end

    result = DonationRequestCreator.call(attributes)

    if result.success?
      render json: DonationRequestSerializer.success(result.donation_request),
             status: :created
    else
      render_error(result)
    end
  end

  def show
  donation_request =
    if current_user.admin?
      DonationRequest.find_by(id: params[:id])
    else
      current_user.orphanage.donation_requests.find_by(id: params[:id])
    end

  unless donation_request
    render json: DonationRequestSerializer.error(
      "not_found",
      "Pengajuan donasi tidak ditemukan."
    ), status: :not_found
    return
  end

  render json: DonationRequestSerializer.success(donation_request),
         status: :ok
end

def destroy
  unless current_user.admin?
    render json: DonationRequestSerializer.error(
      "forbidden",
      "Anda tidak memiliki izin untuk menghapus pengajuan donasi."
    ), status: :forbidden
    return
  end

  donation_request = DonationRequest.find_by(id: params[:id])

  unless donation_request
    render json: DonationRequestSerializer.error(
      "not_found",
      "Pengajuan donasi tidak ditemukan."
    ), status: :not_found
    return
  end

  donation_request.destroy!

  render json: {
    status: "success",
    message: "Pengajuan donasi berhasil dihapus."
  }, status: :ok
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
