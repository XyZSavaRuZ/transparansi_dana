class TrustfundProfilesController < ApplicationController
  layout "public"

  before_action :set_orphanage

  def show
    donations = @orphanage.donations.where(deleted_at: nil)

    @total_donations = donations.sum(:amount)
    @total_transactions = donations.count

    @recent_donations = donations
      .order(donation_date: :desc, id: :desc)
      .limit(8)

    @chart_data = {}

    [7, 30, 365].each do |days|
      start_date = Date.current - (days - 1).days
      totals = donations
        .where(donation_date: start_date..Date.current)
        .group(:donation_date)
        .sum(:amount)

      dates = (start_date..Date.current).to_a

      @chart_data[days] = {
        labels: dates.map { |date| date.strftime("%d %b") },
        values: dates.map { |date| totals.fetch(date, 0).to_f }
      }
    end
  end

  def create
    attributes = donation_request_params.to_h

      unless attributes["donation_date"].present? &&
         DonationRequest::PAYMENT_METHODS.include?(attributes["payment_method"])
    redirect_to trustfund_profile_path(@orphanage),
      alert: "Tanggal donasi dan metode pembayaran wajib diisi dengan benar."
    return
  end

    if @orphanage.deleted_at.present?
      redirect_to orphanages_path,
                  alert: "Panti asuhan sedang diarsipkan dan tidak menerima pengajuan donasi."
      return
    end

    attributes[:orphanage_id] = @orphanage.id
    attributes[:request_code] = "REQ-#{Time.current.strftime('%Y%m%d%H%M%S')}-#{SecureRandom.hex(3).upcase}"
    attributes[:status] = "pending"

    result = DonationRequestCreator.call(
      attributes,
      request_id: request.request_id
    )

    if result.success?
      redirect_to trustfund_profile_path(@orphanage),
        notice: "Pengajuan donasi berhasil dikirim. Terima kasih atas niat baik Anda."
    else
      redirect_to trustfund_profile_path(@orphanage),
        alert: "Pengajuan belum berhasil dikirim. Periksa kembali data Anda dan coba lagi."
    end
  end

  private

    def set_orphanage
      @orphanage = Orphanage.find(params[:id])

      if @orphanage.deleted_at.present?
        redirect_to orphanages_path,
        alert: "Panti asuhan ini sedang tidak tersedia."
      end
    end

  def donation_request_params
  params.require(:donation_request).permit(
    :donor_name,
    :donor_email,
    :proposed_amount,
    :donation_date,
    :payment_method,
    :description
  )
end
end
