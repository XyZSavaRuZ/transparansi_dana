class DonationPagesController < ApplicationController
  before_action :authenticate_page_user!

  def index
    @donations = Donation.where(deleted_at: nil).includes(:orphanage)

    unless current_user.admin?
      @donations = @donations.where(
        orphanage_id: current_user.orphanage_id
      )
    end

    @donations = @donations.order(
      donation_date: :desc,
      id: :desc
    )
  end

  def new
    @donation = Donation.new(donation_date: Date.current)
    @donation_request = nil

    if params[:donation_request_id].present?
      unless current_user.admin?
        redirect_to dashboard_path,
                    alert: "Hanya admin yang dapat memverifikasi pengajuan."
        return
      end

      @donation_request = DonationRequest.includes(:orphanage).find_by(
        id: params[:donation_request_id],
        deleted_at: nil
      )

      unless @donation_request &&
       @donation_request.status == "pending" &&
       @donation_request.donation.nil?
       redirect_to donation_verifications_path,
       alert: "Pengajuan tidak ditemukan atau sudah diproses."
      return
      end

      if @donation_request.orphanage.deleted_at.present?
      redirect_to donation_verification_path(@donation_request),
      alert: "Panti sedang diarsipkan. Pengajuan tidak dapat dikonfirmasi."
      return
      end

      @donation.assign_attributes(
        donation_code: generated_donation_code,
        donor_name: @donation_request.donor_name,
        donor_email: @donation_request.donor_email,
        amount: @donation_request.proposed_amount,
        donation_date: @donation_request.donation_date,
        payment_method: @donation_request.payment_method,
        description: @donation_request.description,
        orphanage_id: @donation_request.orphanage_id
      )
    end

    load_orphanages
  end

  def create
    if params[:donation_request_id].present?
      create_from_donation_request
    else
      create_manual_donation
    end
  end

  private

  def create_from_donation_request
    unless current_user.admin?
      redirect_to dashboard_path,
                  alert: "Hanya admin yang dapat memverifikasi pengajuan."
      return
    end

    @donation_request = DonationRequest.find_by(
      id: params[:donation_request_id],
      deleted_at: nil
    )

    unless @donation_request
      redirect_to donation_verifications_path,
                  alert: "Pengajuan tidak ditemukan."
      return
    end

    @donation = Donation.new(donation_params.except(:orphanage_id))
    @donation.orphanage = @donation_request.orphanage
    @donation.donation_request = @donation_request

    already_processed = false
    request_archived = false
    orphanage_archived = false

    @donation_request.with_lock do
      @donation_request.reload

      if @donation_request.deleted_at.present?
        request_archived = true
      elsif @donation_request.status != "pending" ||
        @donation_request.donation.present?
        already_processed = true
      else
        orphanage = @donation_request.orphanage

        orphanage.with_lock do
          orphanage.reload

          if orphanage.deleted_at.present?
            orphanage_archived = true
          elsif @donation.save
            @donation_request.update!(status: "confirmed")

            DonationRequestEvent.create!(
              donation_request: @donation_request,
              event_type: "confirmed",
              description: "Pengajuan donasi berhasil dikonfirmasi oleh admin."
            )
          end
        end
      end
    end

    if request_archived
      redirect_to donation_verifications_path,
                  alert: "Pengajuan tidak ditemukan atau sudah diarsipkan."
    elsif orphanage_archived
      redirect_to donation_verification_path(@donation_request),
                  alert: "Panti sedang diarsipkan. Pengajuan tidak dapat dikonfirmasi."
    elsif already_processed
      redirect_to donation_verifications_path,
                  alert: "Pengajuan ini sudah pernah diproses."
    elsif @donation.persisted?
      redirect_to donation_management_path,
                  notice: "Pengajuan berhasil diverifikasi dan donasi resmi berhasil disimpan."
    else
      load_orphanages
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    redirect_to donation_verifications_path,
                alert: "Pengajuan ini sudah memiliki donasi resmi."
  end

  def create_manual_donation
    attributes = donation_params

    @donation = Donation.new(
      attributes.except(:orphanage_id)
    )

    if current_user.admin?
      @donation.orphanage = Orphanage.find_by(
        id: attributes[:orphanage_id]
      )
    else
      @donation.orphanage = current_user.orphanage
    end

    if @donation.orphanage.nil?
      @donation.errors.add(
        :orphanage,
        "harus dipilih dengan benar."
      )

      load_orphanages
      return render :new, status: :unprocessable_content
    end

    if @donation.orphanage.deleted_at.present?
      @donation.errors.add(
        :orphanage,
        "sedang diarsipkan dan tidak dapat menerima donasi baru."
      )

      load_orphanages
      return render :new, status: :unprocessable_content
    end

    if @donation.save
      redirect_to donation_management_path,
                  notice: "Donasi berhasil disimpan."
    else
      load_orphanages
      render :new, status: :unprocessable_content
    end
  end

  def authenticate_page_user!
    redirect_to login_path unless current_user
  end

  def donation_params
    params.require(:donation).permit(
      :donation_code,
      :donor_name,
      :donor_email,
      :amount,
      :donation_date,
      :payment_method,
      :description,
      :orphanage_id
    )
  end

  def generated_donation_code
    "DON-#{Time.current.strftime('%Y%m%d%H%M%S')}-#{SecureRandom.hex(3).upcase}"
  end

  def load_orphanages
    @orphanages =
      if current_user.admin?
        Orphanage.where(deleted_at: nil).order(:name)
      else
        [current_user.orphanage].compact.select { |orphanage| orphanage.deleted_at.nil? }
      end
  end
end
