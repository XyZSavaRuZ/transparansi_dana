class DonationRequestsController < ApplicationController
  def create
    # Tanggung jawab 1: mencari panti asuhan
    orphanage = Orphanage.find_by(id: params[:donation_request][:orphanage_id])

    unless orphanage
      return render json: {
        status: "error",
        error: {
          code: "not_found",
          message: "Panti asuhan tidak ditemukan."
        }
      }, status: :not_found
    end

    # Tanggung jawab 2: memeriksa konflik kode pengajuan
    request_code = params[:donation_request][:request_code]

    if DonationRequest.exists?(request_code: request_code)
      return render json: {
        status: "error",
        error: {
          code: "conflict",
          message: "Kode pengajuan sudah digunakan."
        }
      }, status: :conflict
    end

    # Tanggung jawab 3: membuat dan menyimpan data
    donation_request = orphanage.donation_requests.new(donation_request_params)

    if donation_request.save
      # Tanggung jawab 4: membentuk JSON response
      render json: {
        status: "success",
        data: {
          id: donation_request.id,
          request_code: donation_request.request_code,
          donor_name: donation_request.donor_name,
          proposed_amount: donation_request.proposed_amount,
          status: donation_request.status
        }
      }, status: :created
    else
      render json: {
        status: "error",
        error: {
          code: "validation_failed",
          message: "Pengajuan donasi tidak valid.",
          details: donation_request.errors.to_hash
        }
      }, status: :unprocessable_entity
    end
  end

  private

  def donation_request_params
    params.require(:donation_request).permit(
      :request_code,
      :donor_name,
      :donor_email,
      :proposed_amount
    )
  end
end